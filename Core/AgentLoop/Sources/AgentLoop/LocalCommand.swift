import Foundation

/// An utterance the loop acts on itself, at once, without asking the model.
///
/// A command is recognised only when it is the whole utterance after normalising: case and
/// punctuation are ignored, filler words ("please", "okay", "now", "just", "um", "uh") are
/// dropped and an immediately repeated word counts once, so "Stop!", "please stop" and
/// "stop stop stop" all stop. A longer instruction that merely contains a command, such as
/// "stop the timer" or "scroll down and tap Save", goes to the model.
///
/// "Go back" is deliberately absent: iOS has no universal back, so the model handles it.
enum LocalCommand: Equatable {
    /// Halt the current task and any countdown.
    case stop
    /// Press Home.
    case home
    /// Reveal content further down the page.
    case scrollDown
    /// Reveal content further up the page.
    case scrollUp

    init?(utterance: String) {
        switch Self.normalised(utterance) {
        case "stop", "stop it", "cancel", "cancel it", "cancel that", "never mind", "nevermind",
             // French
             "arrete", "arrete toi", "arretez", "arretez vous", "annule", "annule ca", "annule tout",
             // Spanish
             "para", "parate", "detente", "deten", "cancela", "cancela eso", "cancelar":
            self = .stop
        case "home", "go home",
             "accueil", "ecran daccueil", "va a laccueil", "retour a laccueil",
             "inicio", "pantalla de inicio", "ir a inicio", "ve a inicio":
            self = .home
        case "scroll down", "descends", "descend", "descendre", "defile vers le bas", "baja", "desplazate hacia abajo":
            self = .scrollDown
        case "scroll up", "monte", "remonte", "monter", "defile vers le haut", "sube", "desplazate hacia arriba":
            self = .scrollUp
        default:
            return nil
        }
    }

    private static let filler: Set<String> = [
        "please", "ok", "okay", "now", "just", "um", "uh",
        "euh", "stp", "svp", "sil", "te", "plait", "vous", "hey", "dis",
        "por", "favor", "oye", "eh",
    ]

    /// Lower-case words joined by single spaces, without punctuation, filler or stutters.
    static func normalised(_ utterance: String) -> String {
        var words: [String] = []
        let spoken = utterance.lowercased()
            .folding(options: .diacriticInsensitive, locale: nil)
            .replacingOccurrences(of: "'", with: "")
            .replacingOccurrences(of: "\u{2019}", with: "")
            .split(whereSeparator: { !$0.isLetter && !$0.isNumber })
        for word in spoken.map(String.init) where !filler.contains(word) && word != words.last {
            words.append(word)
        }
        return words.joined(separator: " ")
    }
}
