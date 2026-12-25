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

    enum Media { case expand, pause, resume, skip }
    static func media(_ text: String) -> Media? {
        switch LocalCommand.normalised(text) {
        case "plein ecran", "en plein ecran", "mets en plein ecran", "met en plein ecran",
             "mets la video en plein ecran", "agrandis la video", "agrandir la video",
             "mets la video du clip en plein ecran": return .expand
        case "play", "lecture", "reprends", "reprend", "reprends la lecture", "reprend la lecture", "lance la lecture", "continue la lecture": return .resume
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
             "ignore la publicite", "ignorer la pub", "ignorer les pubs", "ignore les pubs",
             "ignore les publicites", "ignorer les publicites", "passe les publicites", "passe les pubs",
             "passe les annonces", "ignore les annonces", "ignorer les annonces", "saute la publicite",
             "zappe les pubs", "passe la pub sur youtube", "ignore les publicites sur youtube",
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
        case .resume: return ["play", "play (k)", "lecture", "lecture (k)", "lire", "lire (k)", "reprendre la lecture", "reproducir", "reproducir (k)"].contains(name)
        case .pause: return ["pause", "pause (k)", "mettre en pause", "mettre en pause (k)", "suspendre la lecture", "pausa", "pausa (k)"].contains(name)
        case .skip: return ["ignorer la pub", "passer la pub", "ignorer les publicites", "passer les publicites", "ignorer la publicite", "ignorer les annonces", "passer l'annonce", "ignorer l'annonce", "passer la publicite", "passer les annonces", "saltar anuncio", "saltar anuncios", "skip ad", "skip ads"].contains(name)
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
        if hits.isEmpty, intent == .skip {
            return "\(title) · aucun bouton explicite pour passer la publicité. Réessayez quand il apparaît."
        }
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

/// A local command window. Only completed utterances can extend it.
public struct PilotWindow: Sendable {
    public enum Result: Equatable, Sendable {
        case wake, sleep, ignored, command(String)
    }

    public static let durations = [0, 5, 10, 15, 30, 45, 60, 90, 120, 300]
    public let seconds: Int
    public private(set) var deadline: TimeInterval = 0
    private let aliases: Set<String>
    private let flexible: Bool

    private func interpret(_ text: String) -> String {
        let key = LocalCommand.normalised(text)
        guard flexible, !aliases.contains(key) else { return text }
        switch key {
        case "plus grand", "en grand", "mets en plein", "agrandis moi la video", "mets moi ca en grand", "passe en grand", "je veux le plein ecran", "mets ca en plein ecran", "plein ecran stp": return "plein écran"
        case "fais pause", "mets sur pause", "pause le clip", "coupe la lecture", "mets moi ca en pause", "mets la en pause", "mets ca en pause", "stoppe la video": return "pause"
        case "relance", "relance la video", "remets la video", "continue", "vas y reprends", "c est reparti", "cest reparti", "reprends la video": return "play"
        case "plus bas", "vers le bas", "va plus bas", "un peu plus bas", "descends un peu", "descend un peu", "fais defiler vers le bas": return "descends"
        case "plus haut", "vers le haut", "va plus haut", "un peu plus haut", "remonte un peu", "remontes", "fais defiler vers le haut": return "remonte"
        default: return text
        }
    }

    public init(seconds: Int = 0, aliases: Set<String> = [], flexible: Bool = false) {
        self.flexible = flexible
        self.seconds = Self.durations.contains(seconds) ? seconds : 0
        self.aliases = aliases
    }

    public func needsModel(_ text: String) -> Bool {
        PILesson.key(text) != "parcours master" && PIPointer(text) == nil && PIGuide.plan(text) == nil &&
        LocalCommand(utterance: text) == nil && VideoSpeech.playback(text) == nil &&
            !aliases.contains(LocalCommand.normalised(text)) && PIIntent.eligible(text)
    }
    public mutating func reset() { deadline = 0 }

    public mutating func receive(_ raw: String, now: TimeInterval) -> Result {
        let explicit = VideoSpeech.command(raw)
        guard seconds > 0 else { return explicit.map { .command(interpret($0)) } ?? .ignored }
        if explicit == nil && VideoSpeech.interruptsCountdown(raw) {
            deadline = now + Double(seconds)
            return .wake
        }
        let text = interpret(explicit ?? raw)
        let local = LocalCommand(utterance: text)
        if local == .stop {
            reset()
            return .command(text)
        }
        guard explicit != nil || now < deadline else { return .ignored }
        let key = LocalCommand.normalised(text)
        if ["veille", "en veille", "mise en veille"].contains(key) {
            reset()
            return .sleep
        }
        if PILesson.key(text) == "parcours master" || PIGuide.plan(text) != nil || PIPointer(text) != nil || ACTGates.pauseCommand(text) || ACTMoment.matches(text) || local != nil || VideoSpeech.playback(text) != nil || aliases.contains(key) {
            deadline = now + Double(seconds)
            return .command(text)
        }
        // Preserve the prefixed path for teaching and unknown-command diagnostics.
        return explicit.map(Result.command) ?? .ignored
    }
}

public enum PIIntent {
    public static let commands = ["expand":"plein écran", "pause":"pause", "play":"play",
                                  "down":"descends", "up":"remonte"]
    public static let examples = """
    expand=affiche en grand
    expand=je veux voir le clip en grand
    expand=agrandis le lecteur
    pause=fige la vidéo
    pause=arrête la lecture
    pause=fais une pause
    play=reprenons la vidéo
    play=remets le clip
    play=reprends la lecture
    down=descends la page
    down=montre la suite
    down=fais défiler plus bas
    up=remonte la page
    up=reviens plus haut
    up=montre le début
    """
    public static func eligible(_ text: String) -> Bool {
        let words = LocalCommand.normalised(text, keepDis: true).split(separator: " ").map(String.init)
        let excluded: Set<String> = ["ne","pas","jamais","sans","aucun","annule","non","ni","puis","ensuite","et","ou","not","dont","never","send","envoie","supprime","achete","valide","confirme","paie"]
        return !words.isEmpty && words.count <= 20 && excluded.isDisjoint(with: words)
            && !words.starts(with: ["quand","je","dis"])
    }
    public static func valid(_ examples: String) -> Bool {
        let lines = examples.split(separator: "\n")
        return (1...500).contains(lines.count) && lines.allSatisfy { line in
            let parts = line.split(separator: "=", maxSplits: 1, omittingEmptySubsequences: false)
            return parts.count == 2 && commands[String(parts[0])] != nil && eligible(String(parts[1]))
        }
    }
    public static func scores(_ text: String, examples: String) -> [String: Double] {
        func tokens(_ phrase: String) -> Set<Substring> {
            Set(LocalCommand.normalised(phrase).split(separator: " "))
                .subtracting(["le","la","les","de","un","une","du","moi","je","veux","tu","peux"])
        }
        let query = tokens(text)
        var scores: [String: Double] = [:]
        guard !query.isEmpty && eligible(text) else { return scores }
        for line in examples.split(separator: "\n").prefix(500) {
            let pair = line.split(separator: "=", maxSplits: 1)
            guard pair.count == 2, commands[String(pair[0])] != nil else { continue }
            let candidate = tokens(String(pair[1]))
            let common = query.intersection(candidate).count
            guard common >= 2 || query == candidate else { continue }
            let score = Double(2 * common) / Double(query.count + candidate.count)
            let label = String(pair[0])
            scores[label] = max(score, scores[label] ?? 0)
        }
        return scores
    }

    public static func resolve(_ scores: [String: Double], threshold: Int) -> String? {
        guard (10...100).contains(threshold),
              scores.values.allSatisfy({ $0.isFinite && (0...1).contains($0) }) else { return nil }
        let order = scores.sorted { $0.value > $1.value }
        guard let best = order.first, best.value >= Double(threshold) / 100,
              order.count == 1 || best.value - order[1].value >= 0.1 else { return nil }
        return commands[best.key]
    }
}

extension PIIntent {
    // nil means defer to the user's selected model. Preserve collisions for resolve().
    public static func priority(_ text:String, examples:String, enabled:Bool) -> [String:Double]? {
        guard enabled, eligible(text) else { return nil }
        let query = LocalCommand.normalised(text, keepDis:true)
        var matches = [String:Double]()
        for line in examples.split(separator:"\n").prefix(500) {
            let pair = line.split(separator:"=",maxSplits:1)
            guard pair.count == 2, commands[String(pair[0])] != nil,
                  LocalCommand.normalised(String(pair[1]),keepDis:true) == query else { continue }
            matches[String(pair[0])] = 1
        }
        return matches.isEmpty ? nil : matches
    }
}


extension VideoSpeech {
    // Diagnostic only. Preserve every candidate, including ambiguous matches.
    static func projection(_ command: String, _ screen: Observation) -> Observation {
        var copy = screen
        copy.jpeg = nil
        if let intent = playback(command) {
            copy.elements = screen.elements.filter { $0.kind == "Button" && matches(intent, label: $0.label) }
        }
        return copy
    }

    public static func adReport(_ screen: Observation) -> String {
        if button("passe la pub", on: screen) != nil {
            return "Pub · bouton unique repéré · aucun geste."
        }
        return "Pub · " + (targetIssue("passe la pub", on: screen) ?? "aucune cible")
    }

    public static func trial(_ screen: Observation) throws -> String {
        let compact = projection("plein écran", screen)
        let a = button("plein écran", on: screen)
        let b = button("plein écran", on: compact)
        let full = try JSONEncoder().encode(screen.elements).count
        let small = try JSONEncoder().encode(compact.elements).count
        let verdict = a != b ? "Divergence" : a != nil ? "Même cible · effet non testé" :
            targetIssue("plein écran", on: screen) ?? "Aucune cible"
        return "\(verdict)\nÉléments JSON · \(full) → \(small) octets. JPEG séparé · \(screen.jpeg?.count ?? 0) octets. \(compact.elements.count) candidat(s).\n" + adReport(screen)
    }
}

public struct PIAffordances: Equatable, Sendable {
    public let expand: Bool
    public let play: Bool
    public let pause: Bool
    public init(_ screen: Observation) {
        expand = VideoSpeech.button("plein écran",on:screen) != nil
        play = VideoSpeech.button("play",on:screen) != nil
        pause = VideoSpeech.button("pause",on:screen) != nil
    }
    public var hint: String {
        "expand=\(expand ? 1 : 0) play=\(play ? 1 : 0) pause=\(pause ? 1 : 0)"
    }
}
