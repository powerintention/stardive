import Foundation
import StardiveProtocol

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
    static func normalised(_ utterance: String, keepDis: Bool = false) -> String {
        var words: [String] = []
        let spoken = utterance.lowercased()
            .folding(options: .diacriticInsensitive, locale: nil)
            .replacingOccurrences(of: "'", with: "")
            .replacingOccurrences(of: "\u{2019}", with: "")
            .split(whereSeparator: { !$0.isLetter && !$0.isNumber })
        for word in spoken.map(String.init) where (!filler.contains(word) || (keepDis && word == "dis")) && word != words.last {
            words.append(word)
        }
        return words.joined(separator: " ")
    }
}

public enum VideoSpeech {
    private static let wakeWords = ["pilote", "pilot", "piloto", "pilotte", "pilotes"]

    public static func interruptsCountdown(_ raw: String) -> Bool {
        // French typography often separates the final punctuation with a space (“Pilotes !”).
        let boundaries = CharacterSet.whitespacesAndNewlines.union(.punctuationCharacters)
        let word = raw.trimmingCharacters(in: boundaries).lowercased()
        return wakeWords.contains(word) || command(raw) != nil
    }

    // Drop background transcripts before they can trigger a model call.
    public static func command(_ raw: String) -> String? {
        if LocalCommand(utterance: raw) == .stop { return raw }
        let words = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let prefix = words.prefix(while: { $0.isLetter })
        guard wakeWords.contains(prefix.lowercased()) else { return nil }
        let tail = words.dropFirst(prefix.count)
        guard let first = tail.first, first.isWhitespace || first.isPunctuation else { return nil }
        let text = String(tail.drop(while: { $0.isWhitespace || ",.:;!?…".contains($0) }))
        return text.isEmpty ? nil : text
    }

    public static func delay(_ raw: String, normal: TimeInterval) -> TimeInterval {
        guard let text = command(raw) else { return normal }
        if LocalCommand(utterance: text) == .stop { return min(normal, 0.32) }
        if LocalCommand(utterance: text) != nil || media(text) != nil { return min(normal, 0.65) }
        return normal
    }

    enum Media { case expand, pause, skip }
    static func media(_ text: String) -> Media? {
        switch LocalCommand.normalised(text) {
        case "plein ecran", "en plein ecran", "mets en plein ecran", "met en plein ecran",
             "mets la video en plein ecran", "agrandis la video", "agrandir la video",
             "mets la video du clip en plein ecran": return .expand
        case "pause", "mets en pause", "mets la video en pause": return .pause
        case "passe la pub", "passe la publicite", "ignore la pub", "ignorer la publicite",
             "appuie sur ignorer a lecran", "appuie sur le bouton ignorer sur lecran": return .skip
        default: return nil
        }
    }

    static func matches(_ intent: Media, label: String) -> Bool {
        let name = label.lowercased().folding(options: .diacriticInsensitive, locale: nil)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        switch intent {
        case .expand: return ["plein ecran", "plein ecran (f)", "full screen", "fullscreen", "full screen (f)"].contains(name)
        case .pause: return ["pause", "pause (k)", "mettre en pause"].contains(name)
        case .skip: return ["ignorer la publicite", "ignorer les annonces", "passer l’annonce", "skip ad", "skip ads"].contains(name)
        }
    }

    static func button(_ text: String, on screen: Observation) -> ScreenElement? {
        guard !screen.keyboardVisible,
              ["com.apple.mobilesafari", "com.google.ios.youtube"].contains(screen.appBundleID.lowercased()),
              let intent = media(text) else { return nil }
        let hits = screen.elements.filter { $0.kind == "Button" && matches(intent, label: $0.label) }
        guard hits.count == 1, let hit = hits.first, hit.editorKind == nil else { return nil }
        return hit
    }
}
