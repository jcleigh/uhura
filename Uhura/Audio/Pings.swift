import AppKit

enum Pings {
    static func playStart() {
        NSSound(named: NSSound.Name("Tink"))?.play()
    }

    static func playStop() {
        NSSound(named: NSSound.Name("Pop"))?.play()
    }

    static func playError() {
        NSSound(named: NSSound.Name("Basso"))?.play()
    }
}
