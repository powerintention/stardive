import Foundation
import Speech

/// The language Apple Speech listens for. Saved in UserDefaults under `appleSpeechLanguage`.
enum AppleSpeechLanguage: String, CaseIterable, Identifiable {
    case french = "fr-FR"
    case spanish = "es-ES"
    case english = "en-US"
    /// Follows the iPhone's language (`Locale.current`).
    case auto

    static let defaultsKey = "appleSpeechLanguage"
    /// French by default: the iPhone's interface may be in English while the user speaks French.
    static let defaultLanguage = AppleSpeechLanguage.french

    var id: String { rawValue }

    var title: String {
        switch self {
        case .french: "Français (France)"
        case .spanish: "Español (España)"
        case .english: "English (US)"
        case .auto: "Auto (System)"
        }
    }

    /// The saved choice, or French when nothing valid is saved yet.
    static var saved: AppleSpeechLanguage {
        UserDefaults.standard.string(forKey: defaultsKey).flatMap(AppleSpeechLanguage.init(rawValue:)) ?? defaultLanguage
    }

    var locale: Locale {
        self == .auto ? .current : Locale(identifier: rawValue)
    }

    /// A recogniser for the saved language, falling back to English (US), then the default
    /// recogniser, when Apple Speech does not support the chosen locale.
    static func makeRecognizer() -> SFSpeechRecognizer? {
        let chosen = saved
        if let recognizer = SFSpeechRecognizer(locale: chosen.locale) { return recognizer }
        return SFSpeechRecognizer(locale: Locale(identifier: "en-US")) ?? SFSpeechRecognizer()
    }
}
