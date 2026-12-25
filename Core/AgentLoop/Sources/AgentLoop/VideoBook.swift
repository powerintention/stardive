import Foundation

/// Local video vocabulary. Neither transcripts outside the vocabulary nor screen contents are stored.
public struct VideoBook: Codable, Sendable, Equatable {
    public struct Rule: Codable, Identifiable, Sendable, Equatable {
        public var id = UUID()
        public var phrase: String
        public var app: String
        public var steps: [String]
        public var enabled = false
        public var wins = 0
        public var losses = 0
        public var score: Int? {
            guard wins + losses > 0 else { return nil }
            return 100 * wins / (wins + losses)
        }
    }
    public struct Event: Codable, Identifiable, Sendable, Equatable {
        public var id = UUID()
        public var rule: UUID
        public var date = Date()
        public var result: String
    }
    public static let apps = ["com.apple.mobilesafari", "com.google.ios.youtube", "com.apple.mobilenotes", "com.apple.documentsapp", "notion.id"]
    public static let names = ["Safari", "YouTube", "Notes", "Fichiers", "Notion"]
    public static func title(_ app: String) -> String { apps.firstIndex(of: app).map { names[$0] } ?? app }
    public static let navigation = ["descendre", "remonter"]
    public static func options(_ app: String) -> [String] {
        guard apps.contains(app) else { return [] }
        return apps.prefix(2).contains(app) ? choices + navigation : navigation
    }
    static func allowed(_ steps: [String], app: String) -> Bool {
        guard (1...3).contains(steps.count), Set(steps).count == steps.count,
              steps.allSatisfy(options(app).contains) else { return false }
        return steps.count == 1 || steps.allSatisfy(choices.contains)
    }

    /// One supervised pair per active, locally rated rule. Never export the event log here.
    public func dataset() throws -> Data {
        struct Message: Encodable { let role, content: String }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        var result = Data()
        for rule in rules where rule.enabled && rule.wins > 0 && rule.losses == 0 && Self.allowed(rule.steps, app: rule.app) {
            let input = try encoder.encode(["app":rule.app, "phrase":rule.phrase])
            let target = try encoder.encode(["steps":rule.steps])
            let messages = [Message(role:"user", content:String(decoding:input, as: UTF8.self)),
                            Message(role:"assistant", content:String(decoding:target, as: UTF8.self))]
            result.append(try encoder.encode(["messages":messages]))
            result.append(10)
        }
        return result
    }
    public static let choices = ["plein écran", "pause", "passe la pub"]
    public let schema: String
    public var rules: [Rule] = []
    public var events: [Event] = []
    public init() { schema = "PILOES.Stardive.1" }
    public enum Problem: Error { case invalid }
    public static func seeds() -> Self {
        var b = Self()
        for app in apps.prefix(2) {
            for phrase in ["agrandis", "mets en grand", "je veux voir en grand", "agrandis-moi ça"] {
                try? b.add(phrase, app: app, steps: [choices[0]])
            }
        }
        return b
    }
    public mutating func add(_ phrase: String, app: String, steps: [String]) throws {
        let key = LocalCommand.normalised(phrase)
        guard rules.count < 100, Self.apps.contains(app), (3...64).contains(key.count),
              phrase.utf8.count <= 160, LocalCommand(utterance: key) == nil,
              VideoSpeech.media(key) == nil, !LocalCommand.normalised(phrase, keepDis: true).hasPrefix("quand je dis"),
              !rules.contains(where: { $0.app == app && $0.phrase == key }),
              Self.allowed(steps, app: app) else { throw Problem.invalid }
        rules.append(Rule(phrase: key, app: app, steps: steps))
    }
    public mutating func merge(_ data: Data) throws {
        struct Pack: Decodable {
            struct Entry: Decodable { let phrase, app: String; let steps: [String] }
            let schema: String
            let rules: [Entry]
        }
        guard data.count <= 131072 else { throw Problem.invalid }
        let pack = try JSONDecoder().decode(Pack.self, from: data)
        guard pack.schema == schema, (1...100).contains(pack.rules.count) else { throw Problem.invalid }
        var copy = self
        for item in pack.rules {
            if copy.rules.contains(where: { $0.app == item.app && $0.phrase == LocalCommand.normalised(item.phrase) && $0.steps == item.steps }) { continue }
            try copy.add(item.phrase, app: item.app, steps: item.steps)
        }
        self = copy
    }
    public func match(_ phrase: String, app: String) -> Rule? {
        let key = LocalCommand.normalised(phrase)
        if let exact = rules.first(where: { $0.app == app && $0.phrase == key }) {
            return exact.enabled ? exact : nil
        }
        // Never reinterpret a disabled alias or redirect a shortcut across apps.
        guard Self.apps.prefix(2).contains(app), ["agrandi", "agrandit"].contains(key) else { return nil }
        return rules.first { $0.enabled && $0.app == app && $0.phrase == "agrandis" && $0.steps == ["plein écran"] }
    }
    public mutating func record(_ id: UUID, sent: Bool) {
        guard rules.contains(where: { $0.id == id }) else { return }
        events.insert(Event(rule: id, result: sent ? "à vérifier" : "interrompu"), at: 0)
        events = Array(events.prefix(100))
    }
    public mutating func rate(_ id: UUID, success: Bool) {
        guard let i = events.firstIndex(where: { $0.id == id && $0.result == "à vérifier" }),
              let j = rules.firstIndex(where: { $0.id == events[i].rule }) else { return }
        events[i].result = success ? "réussi" : "raté"
        if success { rules[j].wins += 1 }
        else { rules[j].losses += 1; rules[j].enabled = false }
    }
    public mutating func remove(_ id: UUID) {
        rules.removeAll { $0.id == id }
        events.removeAll { $0.rule == id }
    }
    mutating func teach(_ phrase: String, app: String) throws {
        let parts = LocalCommand.normalised(phrase, keepDis: true).components(separatedBy: " je veux ")
        guard parts.count == 2, parts[0].hasPrefix("quand je dis ") else { throw Problem.invalid }
        let steps = try parts[1].components(separatedBy: " puis ").map { word -> String in
            if ["descends", "descendre", "defile vers le bas"].contains(word) { return Self.navigation[0] }
            if ["remonte", "remonter", "defile vers le haut"].contains(word) { return Self.navigation[1] }
            switch VideoSpeech.media(word) {
            case .expand: return Self.choices[0]
            case .pause: return Self.choices[1]
            case .skip: return Self.choices[2]
            default: throw Problem.invalid
            }
        }
        try add(String(parts[0].dropFirst("quand je dis ".count)), app: app, steps: steps)
    }
}

public final class VideoStore: @unchecked Sendable {
    public static let shared = VideoStore()
    private let lock = NSLock()
    private let key = "pi.video.book.1"
    private let defaults: UserDefaults
    init(defaults: UserDefaults = .standard) { self.defaults = defaults }
    @discardableResult public func update(_ edit: (inout VideoBook) throws -> Void) throws -> VideoBook {
        lock.lock()
        defer { lock.unlock() }
        let stored = defaults.data(forKey: key)
        var book = try stored.map { try JSONDecoder().decode(VideoBook.self, from: $0) } ?? VideoBook.seeds()
        let previous = book
        try edit(&book)
        if stored != nil && book == previous { return book }
        defaults.set(try JSONEncoder().encode(book), forKey: key)
        return book
    }
}
