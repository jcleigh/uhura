import Foundation
import Observation

@Observable
final class Settings {
    static let shared = Settings()

    var modelName: String = UserDefaults.standard.string(forKey: "modelName") ?? "openai_whisper-small.en" {
        didSet { UserDefaults.standard.set(modelName, forKey: "modelName") }
    }

    var playStartStopSounds: Bool = (UserDefaults.standard.object(forKey: "playStartStopSounds") as? Bool) ?? true {
        didSet { UserDefaults.standard.set(playStartStopSounds, forKey: "playStartStopSounds") }
    }

    var pasteUsingUnicodeKeystrokes: Bool = UserDefaults.standard.bool(forKey: "pasteUsingUnicodeKeystrokes") {
        didSet { UserDefaults.standard.set(pasteUsingUnicodeKeystrokes, forKey: "pasteUsingUnicodeKeystrokes") }
    }

    var hasCompletedOnboarding: Bool = UserDefaults.standard.bool(forKey: "hasCompletedOnboarding") {
        didSet { UserDefaults.standard.set(hasCompletedOnboarding, forKey: "hasCompletedOnboarding") }
    }

    /// nil = system default input device
    var inputDeviceName: String? = UserDefaults.standard.string(forKey: "inputDeviceName") {
        didSet { UserDefaults.standard.set(inputDeviceName, forKey: "inputDeviceName") }
    }

    static let availableModels: [(id: String, label: String, sizeMB: Int)] = [
        ("openai_whisper-tiny.en",   "tiny.en (~75 MB, fastest)",        75),
        ("openai_whisper-base.en",   "base.en (~140 MB)",               140),
        ("openai_whisper-small.en",  "small.en (~460 MB, default)",     460),
        ("openai_whisper-medium.en", "medium.en (~1.5 GB, most accurate)", 1500),
    ]
}
