import Foundation
import Observation
import WhisperKit

@MainActor
@Observable
final class DictationEngine {

    enum State: Equatable {
        case uninitialized
        case loadingModel(progress: Double)
        case ready
        case recording
        case finalizing
        case failed(String)
    }

    private(set) var state: State = .uninitialized
    private(set) var partialText: String = ""
    private(set) var lastFinalText: String = ""

    private var whisperKit: WhisperKit?
    private var captureStartedAt: CFAbsoluteTime = 0

    @ObservationIgnored
    private var streamingTask: Task<Void, Never>?

    static let minCaptureSeconds: Double = 0.25

    func loadModelIfNeeded() async {
        guard whisperKit == nil else { return }
        state = .loadingModel(progress: 0)
        do {
            let config = WhisperKitConfig(
                model: Settings.shared.modelName,
                verbose: false,
                prewarm: true,
                load: true,
                download: true,
                useBackgroundDownloadSession: false
            )
            whisperKit = try await WhisperKit(config)
            state = .ready
        } catch {
            state = .failed("Model load failed: \(error.localizedDescription)")
        }
    }

    func startRecording() async {
        guard case .ready = state, let kit = whisperKit else {
            if case .uninitialized = state { await loadModelIfNeeded() }
            return
        }

        partialText = ""
        captureStartedAt = CFAbsoluteTimeGetCurrent()

        // Use the AVAudioApplication API (macOS 14+) to ensure the coreaudiod XPC session is
        // properly initialized before starting the engine. AVCaptureDevice.requestAccess alone
        // grants TCC but doesn't prime the HAL, causing -10877 on AVAudioEngine.start().
        guard await AudioProcessor.requestRecordPermission() else {
            state = .failed("Microphone access denied")
            return
        }

        // Purge any leftover samples from a previous session
        kit.audioProcessor.purgeAudioSamples(keepingLast: 0)

        // Resolve stored device name → hardware ID. nil falls back to the system default.
        let deviceID = resolveInputDeviceID()

        // startRecordingLive must be called on the main thread (which we are — @MainActor).
        // Calling it from a Swift actor executor (background thread, no run loop) causes
        // AVAudioEngine.start() to throw -10877 (kAudioHardwareBadStreamError).
        do {
            try kit.audioProcessor.startRecordingLive(inputDeviceID: deviceID, callback: nil)
        } catch {
            state = .failed("Mic: \(error.localizedDescription)")
            return
        }

        state = .recording

        // Detached inference loop — transcribes accumulated audio every ~800ms
        // to drive the HUD live partial text. Runs off the main actor so it
        // doesn't block UI, but updates DictationEngine state via MainActor.run.
        streamingTask = Task.detached(priority: .userInitiated) { [weak self, kit] in
            await self?.streamingLoop(kit: kit)
        }
    }

    private func streamingLoop(kit: WhisperKit) async {
        let opts = DecodingOptions(
            verbose: false,
            task: .transcribe,
            language: "en",
            temperature: 0.0,
            temperatureFallbackCount: 1,
            skipSpecialTokens: true,
            withoutTimestamps: true,
            wordTimestamps: false
        )
        var lastSampleCount = 0
        let minNewSamples = WhisperKit.sampleRate // require ≥1s of new audio before re-transcribing

        while !Task.isCancelled {
            try? await Task.sleep(for: .milliseconds(800))
            guard !Task.isCancelled else { break }

            let samples = Array(kit.audioProcessor.audioSamples)
            guard samples.count >= lastSampleCount + minNewSamples else { continue }

            if let result = try? await kit.transcribe(audioArray: samples, decodeOptions: opts).first {
                let cleaned = DictationEngine.cleanWhisperText(result.text)
                await MainActor.run { [weak self] in
                    guard let self, case .recording = self.state else { return }
                    self.partialText = cleaned
                }
            }
            lastSampleCount = samples.count
        }
    }

    func stopAndFinalize() async -> String? {
        guard case .recording = state, let kit = whisperKit else { return nil }

        let elapsed = CFAbsoluteTimeGetCurrent() - captureStartedAt
        state = .finalizing

        // Cancel streaming loop and stop recording on MainActor (main thread, has run loop)
        // — required for AVAudioEngine.stop() to work correctly on macOS.
        streamingTask?.cancel()
        streamingTask = nil
        kit.audioProcessor.stopRecording()

        if elapsed < Self.minCaptureSeconds {
            partialText = ""
            state = .ready
            return nil
        }

        let samples = Array(kit.audioProcessor.audioSamples)
        kit.audioProcessor.purgeAudioSamples(keepingLast: 0)

        guard !samples.isEmpty else {
            state = .ready
            return nil
        }

        do {
            let opts = DecodingOptions(
                verbose: false,
                task: .transcribe,
                language: "en",
                temperature: 0.0,
                temperatureFallbackCount: 3,
                skipSpecialTokens: true,
                withoutTimestamps: true,
                wordTimestamps: false
            )
            let results = try await kit.transcribe(audioArray: samples, decodeOptions: opts)
            let text = Self.cleanWhisperText(results.map(\.text).joined(separator: " "))
            lastFinalText = text
            partialText = ""
            state = .ready
            return text.isEmpty ? nil : text
        } catch {
            state = .failed("Transcribe: \(error.localizedDescription)")
            return nil
        }
    }

    static func availableInputDevices() -> [AudioDevice] {
        AudioProcessor.getAudioDevices()
    }

    private func resolveInputDeviceID() -> AudioDevice.ID? {
        guard let name = Settings.shared.inputDeviceName else { return nil }
        return AudioProcessor.getAudioDevices().first(where: { $0.name == name })?.id
    }

    var energySamples: [Float] {
        guard let kit = whisperKit else { return [] }
        return Array(kit.audioProcessor.relativeEnergy.suffix(64))
    }

    nonisolated private static let artifactPattern: NSRegularExpression = {
        let pattern = "\\[(BLANK_AUDIO|Music|Applause|Laughter|silence|noise|inaudible|MUSIC PLAYING)\\]"
        return try! NSRegularExpression(pattern: pattern, options: [.caseInsensitive])
    }()

    nonisolated static func cleanWhisperText(_ raw: String) -> String {
        let range = NSRange(raw.startIndex..., in: raw)
        let stripped = artifactPattern.stringByReplacingMatches(
            in: raw, options: [], range: range, withTemplate: ""
        )
        // Collapse runs of whitespace that artifact removal can leave mid-string.
        return stripped
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }
}
