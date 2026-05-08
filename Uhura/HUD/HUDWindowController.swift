import AppKit
import SwiftUI

@MainActor
final class HUDWindowController {

    private var window: NSPanel?
    private let engine: DictationEngine
    private var hostingController: NSHostingController<HUDView>?
    private var energyTimer: Timer?
    private var samples: [Float] = []

    init(engine: DictationEngine) {
        self.engine = engine
    }

    func show() {
        ensureWindow()
        guard let window else { return }
        positionAboveMenuBar(window)
        window.orderFrontRegardless()
        startEnergyPolling()
    }

    func hide() {
        stopEnergyPolling()
        window?.orderOut(nil)
    }

    private func ensureWindow() {
        guard window == nil else { return }
        let view = HUDView(engine: engine, energySamples: samples)
        let host = NSHostingController(rootView: view)
        self.hostingController = host

        let panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 380, height: 110),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.level = .floating
        panel.isMovableByWindowBackground = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        panel.ignoresMouseEvents = true
        panel.hidesOnDeactivate = false
        panel.contentView = host.view
        host.view.translatesAutoresizingMaskIntoConstraints = false
        if let cv = panel.contentView, let hv = host.view.superview {
            NSLayoutConstraint.activate([
                host.view.leadingAnchor.constraint(equalTo: cv.leadingAnchor),
                host.view.trailingAnchor.constraint(equalTo: cv.trailingAnchor),
                host.view.topAnchor.constraint(equalTo: cv.topAnchor),
                host.view.bottomAnchor.constraint(equalTo: cv.bottomAnchor),
            ])
            _ = hv
        }
        self.window = panel
    }

    private func positionAboveMenuBar(_ window: NSWindow) {
        guard let screen = NSScreen.main else { return }
        let frame = window.frame
        let x = screen.visibleFrame.midX - frame.width / 2
        let y = screen.visibleFrame.maxY - frame.height - 24
        window.setFrameOrigin(NSPoint(x: x, y: y))
    }

    private func startEnergyPolling() {
        stopEnergyPolling()
        energyTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.samples = self.engine.energySamples
                if let host = self.hostingController {
                    host.rootView = HUDView(engine: self.engine, energySamples: self.samples)
                }
            }
        }
        if let energyTimer { RunLoop.main.add(energyTimer, forMode: .common) }
    }

    private func stopEnergyPolling() {
        energyTimer?.invalidate()
        energyTimer = nil
    }
}
