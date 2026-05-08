import SwiftUI
import KeyboardShortcuts
import WhisperKit

struct SettingsView: View {
    @Bindable var settings: Settings
    @Bindable var engine: DictationEngine
    @Bindable var accessibility: AccessibilityPermission

    var body: some View {
        TabView {
            generalTab
                .tabItem { Label("General", systemImage: "gearshape") }
            permissionsTab
                .tabItem { Label("Permissions", systemImage: "lock.shield") }
        }
        .frame(width: 480, height: 360)
    }

    @State private var inputDevices: [AudioDevice] = []

    private var generalTab: some View {
        Form {
            Section("Microphone Input") {
                Picker("Input device:", selection: Binding(
                    get: { settings.inputDeviceName },
                    set: { settings.inputDeviceName = $0 }
                )) {
                    Text("System default").tag(String?.none)
                    ForEach(inputDevices, id: \.id) { device in
                        Text(device.name).tag(Optional(device.name))
                    }
                }
                Text("Takes effect on the next recording. USB and Bluetooth mics appear here when connected.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Push-to-Talk Hotkey") {
                KeyboardShortcuts.Recorder("Hold to dictate:", name: .pushToTalk)
                Text("Hold the assigned key while speaking. Release to transcribe and paste.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Model") {
                Picker("Whisper model:", selection: Binding(
                    get: { settings.modelName },
                    set: { newValue in settings.modelName = newValue }
                )) {
                    ForEach(Settings.availableModels, id: \.id) { model in
                        Text(model.label).tag(model.id)
                    }
                }
                Text("Switching models requires a restart to download/load the new weights.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Feedback") {
                Toggle("Play start/stop sounds", isOn: Binding(
                    get: { settings.playStartStopSounds },
                    set: { settings.playStartStopSounds = $0 }
                ))
            }

            Section("Injection") {
                Toggle("Use Unicode keystrokes (skip clipboard)", isOn: Binding(
                    get: { settings.pasteUsingUnicodeKeystrokes },
                    set: { settings.pasteUsingUnicodeKeystrokes = $0 }
                ))
                Text("Slower for long text but does not touch the clipboard. Use as a fallback if Cmd+V paste fails in a specific app.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .padding()
        .onAppear { inputDevices = DictationEngine.availableInputDevices() }
    }

    private var permissionsTab: some View {
        Form {
            Section("Microphone") {
                Label("Required for capturing your speech", systemImage: "mic")
                Text("Granted on first PTT press. If denied, re-enable in System Settings → Privacy & Security → Microphone.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Accessibility") {
                HStack {
                    Image(systemName: accessibility.isGranted ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .foregroundStyle(accessibility.isGranted ? .green : .red)
                    Text(accessibility.isGranted ? "Granted" : "Not granted")
                    Spacer()
                    Button("Open Settings…") {
                        accessibility.promptAndPoll()
                    }
                }
                Text("Required for synthesizing Cmd+V to paste into the focused app. The app does not need to restart after granting.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .padding()
        .onAppear { accessibility.refresh() }
    }
}

struct OnboardingView: View {
    @Bindable var accessibility: AccessibilityPermission
    @Bindable var microphone: MicrophonePermission
    var onContinue: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Welcome to Uhura")
                .font(.title2).bold()

            Text("Local, push-to-talk transcription for any text field on your Mac.")
                .foregroundStyle(.secondary)

            Divider()

            permissionRow(
                title: "Microphone",
                detail: "Captures your speech while the hotkey is held. Audio never leaves your Mac.",
                granted: microphone.status == .granted,
                action: { Task { await microphone.request() } }
            )

            permissionRow(
                title: "Accessibility",
                detail: "Required to paste the transcript into the focused field via Cmd+V.",
                granted: accessibility.isGranted,
                action: { accessibility.promptAndPoll() }
            )

            Divider()

            VStack(alignment: .leading, spacing: 6) {
                Text("Push-to-Talk Hotkey")
                    .font(.headline)
                KeyboardShortcuts.Recorder("Hold to dictate:", name: .pushToTalk)
                Text("Pick any key or chord. Hold it while speaking; release to transcribe and paste.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 0)

            HStack {
                Spacer()
                Button("Continue") { onContinue() }
                    .keyboardShortcut(.defaultAction)
                    .disabled(!accessibility.isGranted || microphone.status != .granted)
            }
        }
        .padding(24)
        .frame(width: 460, height: 460)
        .onAppear {
            microphone.refresh()
            accessibility.refresh()
            accessibility.startPolling()
        }
        .onDisappear {
            accessibility.stopPolling()
        }
    }

    @ViewBuilder
    private func permissionRow(title: String, detail: String, granted: Bool, action: @escaping () -> Void) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: granted ? "checkmark.circle.fill" : "circle")
                .foregroundStyle(granted ? .green : .secondary)
                .font(.system(size: 18))
                .padding(.top, 2)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline)
                Text(detail).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if !granted {
                Button("Grant") { action() }
            }
        }
    }
}
