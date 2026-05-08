import SwiftUI

@main
struct UhuraApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        MenuBarExtra {
            MenuBarMenuContent(appDelegate: appDelegate)
        } label: {
            MenuBarIcon(engine: appDelegate.coordinator.engine)
        }
        .menuBarExtraStyle(.menu)

        SwiftUI.Settings {
            SettingsView(
                settings: appDelegate.coordinator.settings,
                engine: appDelegate.coordinator.engine,
                accessibility: appDelegate.coordinator.accessibility
            )
        }
    }
}

/// Separate view so @Environment(\.openSettings) resolves correctly inside a MenuBarExtra.
private struct MenuBarMenuContent: View {
    let appDelegate: AppDelegate
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        Text(statusText).disabled(true)

        Divider()

        Button("Show Onboarding…") {
            appDelegate.showOnboarding()
        }

        Button("Settings…") {
            openSettings()
        }
        .keyboardShortcut(",", modifiers: [.command])

        Divider()

        Button("Quit") {
            NSApp.terminate(nil)
        }
        .keyboardShortcut("q", modifiers: [.command])
    }

    private var statusText: String {
        switch appDelegate.coordinator.engine.state {
        case .uninitialized: "Initializing…"
        case .loadingModel(let p): p > 0 ? "Loading model… \(Int(p * 100))%" : "Loading model…"
        case .ready: "Ready"
        case .recording: "Recording"
        case .finalizing: "Transcribing…"
        case .failed(let m): "Error: \(m)"
        }
    }
}
