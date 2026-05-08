import AppKit
import Observation

@MainActor
@Observable
final class AppCoordinator {
    let engine = DictationEngine()
    let hotkey = HotkeyController()
    let accessibility = AccessibilityPermission()
    let microphone = MicrophonePermission()
    let settings = Settings.shared

    @ObservationIgnored
    private lazy var hud = HUDWindowController(engine: engine)

    func bootstrap() {
        microphone.refresh()
        accessibility.refresh()

        hotkey.onKeyDown = { [weak self] in self?.handleKeyDown() }
        hotkey.onKeyUp = { [weak self] in self?.handleKeyUp() }
        hotkey.install()

        Task { await engine.loadModelIfNeeded() }
    }

    private func handleKeyDown() {
        guard accessibility.isGranted else {
            Pings.playError()
            accessibility.promptAndPoll()
            return
        }
        guard microphone.status == .granted || microphone.status == .unknown else {
            Pings.playError()
            return
        }

        switch engine.state {
        case .ready, .failed:
            break
        case .uninitialized, .loadingModel:
            return
        case .recording, .finalizing:
            return
        }

        if settings.playStartStopSounds { Pings.playStart() }
        hud.show()

        Task {
            if microphone.status == .unknown {
                await microphone.request()
                guard microphone.status == .granted else {
                    hud.hide()
                    return
                }
            }
            await engine.startRecording()
        }
    }

    private func handleKeyUp() {
        guard case .recording = engine.state else {
            hud.hide()
            return
        }

        Task {
            let text = await engine.stopAndFinalize()
            if settings.playStartStopSounds { Pings.playStop() }
            hud.hide()
            if let text {
                PasteInjector.paste(text, useUnicodeKeystrokes: settings.pasteUsingUnicodeKeystrokes)
            }
        }
    }
}
