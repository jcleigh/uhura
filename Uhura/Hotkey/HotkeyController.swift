import Foundation
import KeyboardShortcuts

extension KeyboardShortcuts.Name {
    static let pushToTalk = Self("pushToTalk")
}

@MainActor
final class HotkeyController {

    var onKeyDown: (() -> Void)?
    var onKeyUp: (() -> Void)?

    func install() {
        KeyboardShortcuts.onKeyDown(for: .pushToTalk) { [weak self] in
            self?.onKeyDown?()
        }
        KeyboardShortcuts.onKeyUp(for: .pushToTalk) { [weak self] in
            self?.onKeyUp?()
        }
    }

    func uninstall() {
        KeyboardShortcuts.disable(.pushToTalk)
    }

    var isShortcutSet: Bool {
        KeyboardShortcuts.getShortcut(for: .pushToTalk) != nil
    }
}
