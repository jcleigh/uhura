import AppKit
import ApplicationServices
import AVFoundation
import Observation

@MainActor
@Observable
final class AccessibilityPermission {

    private(set) var isGranted: Bool = AXIsProcessTrusted()

    @ObservationIgnored
    private var pollTimer: Timer?

    func refresh() {
        isGranted = AXIsProcessTrusted()
    }

    /// Opens System Settings → Privacy → Accessibility and starts a 1Hz poll
    /// that flips `isGranted` when the user grants the permission. macOS 13+
    /// no longer requires an app restart after the user grants Accessibility.
    func promptAndPoll() {
        let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(opts)
        startPolling()
    }

    func startPolling() {
        stopPolling()
        pollTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                let granted = AXIsProcessTrusted()
                if granted != self.isGranted {
                    self.isGranted = granted
                }
                if granted {
                    self.stopPolling()
                }
            }
        }
    }

    func stopPolling() {
        pollTimer?.invalidate()
        pollTimer = nil
    }
}

@MainActor
@Observable
final class MicrophonePermission {
    enum Status { case unknown, granted, denied }

    private(set) var status: Status = .unknown

    func refresh() {
        // AVAudioApplication is the correct API for audio recording permission on macOS 14+.
        // AVCaptureDevice.authorizationStatus covers the same TCC entry but doesn't initialize
        // the coreaudiod XPC session, which causes -10877 on AVAudioEngine.start().
        if #available(macOS 14, *) {
            switch AVAudioApplication.shared.recordPermission {
            case .granted: status = .granted
            case .denied: status = .denied
            case .undetermined: status = .unknown
            @unknown default: status = .unknown
            }
        } else {
            switch AVCaptureDevice.authorizationStatus(for: .audio) {
            case .authorized: status = .granted
            case .denied, .restricted: status = .denied
            case .notDetermined: status = .unknown
            @unknown default: status = .unknown
            }
        }
    }

    func request() async {
        if #available(macOS 14, *) {
            let granted = await AVAudioApplication.requestRecordPermission()
            status = granted ? .granted : .denied
        } else {
            let granted = await AVCaptureDevice.requestAccess(for: .audio)
            status = granted ? .granted : .denied
        }
    }
}
