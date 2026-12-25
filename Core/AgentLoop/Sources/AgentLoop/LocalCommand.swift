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

    public static func delay(_ raw: String, normal: TimeInterval, active: Set<String> = []) -> TimeInterval {
        guard let text = command(raw) else { return normal }
        if LocalCommand(utterance: text) == .stop { return min(normal, 0.32) }
        let key = LocalCommand.normalised(text)
        guard !key.isEmpty, !active.contains(where: { $0.hasPrefix(key + " ") }) else { return normal }
        if LocalCommand(utterance: text) != nil || playback(text) != nil || active.contains(key) {
            return min(normal, 0.65)
        }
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

    // Resolve only after consulting the book. Existing personal aliases keep priority.
    static func playback(_ text: String) -> Media? {
        if let original = media(text) { return original }
        switch LocalCommand.normalised(text) {
        case "agrandi la video", "agrandit la video", "agrandis lecran", "agrandi lecran",
             "agrandit lecran", "agrandir lecran", "agrandis l ecran", "agrandit l ecran",
             "agrandi l ecran", "agrandis ecran", "agrandi ecran", "agrandit ecran",
             "mets moi le clip en grand", "mets le clip en grand", "mets la video en grand",
             "agrandis le clip", "passe en plein ecran", "plein ecran video", "grand ecran",
             "pantalla completa", "full screen", "fullscreen": return .expand
        case "pause video", "mets le clip en pause", "pause la video", "pausa", "pause video playback": return .pause
        case "saute la pub", "zappe la pub", "passe lannonce", "ignore lannonce",
             "skip ad", "skip ads", "saltar anuncio": return .skip
        default: return nil
        }
    }

    static func matches(_ intent: Media, label: String) -> Bool {
        let name = label.lowercased().folding(options: .diacriticInsensitive, locale: nil)
            .replacingOccurrences(of: "’", with: "'")
            .replacingOccurrences(of: "-", with: " ")
            .split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
        switch intent {
        case .expand: return ["plein ecran", "plein ecran (f)", "full screen", "fullscreen", "full screen (f)", "fullscreen (f)", "pantalla completa", "pantalla completa (f)"].contains(name)
        case .pause: return ["pause", "pause (k)", "mettre en pause", "mettre en pause (k)", "suspendre la lecture", "pausa", "pausa (k)"].contains(name)
        case .skip: return ["ignorer la publicite", "ignorer les annonces", "passer l'annonce", "ignorer l'annonce", "passer la publicite", "passer les annonces", "saltar anuncio", "saltar anuncios", "skip ad", "skip ads"].contains(name)
        }
    }

    static func targetIssue(_ text: String, on screen: Observation) -> String? {
        let app = screen.appBundleID.lowercased()
        guard VideoBook.apps.prefix(2).contains(app) else {
            return "Touchez Safari ou YouTube pour placer le lecteur au premier plan."
        }
        let webVideo = app == VideoBook.apps[0] && screen.elements.contains { element in
            let address = element.label.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
            guard !address.contains(" "), !address.contains("@") else { return false }
            let host = URL(string: address.contains("://") ? address : "https://" + address)?.host
            return host == "youtube.com" || host?.hasSuffix(".youtube.com") == true || host == "youtu.be"
        }
        let title = webVideo ? "YouTube dans Safari" : VideoBook.title(app)
        if screen.keyboardVisible { return "\(title) · fermez le clavier." }
        guard let intent = playback(text) else { return "Commande vidéo inconnue." }
        let hits = screen.elements.filter { $0.kind == "Button" && matches(intent, label: $0.label) }
        guard !hits.isEmpty else { return "\(title) · bouton absent. Touchez la vidéo pour afficher les commandes." }
        guard hits.count == 1, let hit = hits.first, hit.editorKind == nil else {
            return "\(title) · cible ambiguë. Gardez un seul lecteur visible."
        }
        guard hit.width > 0, hit.height > 0, hit.x >= 0, hit.y >= 0,
              Double(hit.x) + Double(hit.width) / 2 < Double(screen.width),
              Double(hit.y) + Double(hit.height) / 2 < Double(screen.height) else {
            return "\(title) · cible hors écran. Agrandissez la fenêtre."
        }
        return nil
    }

    static func button(_ text: String, on screen: Observation) -> ScreenElement? {
        guard targetIssue(text, on: screen) == nil,
              ["com.apple.mobilesafari", "com.google.ios.youtube"].contains(screen.appBundleID.lowercased()),
              let intent = playback(text) else { return nil }
        let hits = screen.elements.filter { $0.kind == "Button" && matches(intent, label: $0.label) }
        guard hits.count == 1, let hit = hits.first, hit.editorKind == nil else { return nil }
        return hit
    }
}

/// nil refuses recognition before the request can start.
public enum PISpeechPolicy {
    public static func onDevice(strict: Bool, supported: Bool) -> Bool? {
        if strict && !supported { return nil }
        return supported
    }

    public static func hints(active: Set<String>, vocabulary: [String]) -> [String] {
        let phrases = active.sorted().filter { !$0.isEmpty && $0.count <= 40 }
        let base = ["Pilote", "plein écran", "ignorer la publicité"]
        return Array((base + Array(phrases.prefix(24)) + vocabulary).prefix(100))
    }
}
