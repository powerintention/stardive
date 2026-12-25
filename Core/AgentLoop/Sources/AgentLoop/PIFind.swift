import Foundation
import StardiveProtocol

public struct PIFind: Sendable {
    let down: Bool
    let query: String
    static func words(_ input:String) -> String {
        input.lowercased().folding(options:.diacriticInsensitive,locale:nil)
            .split(whereSeparator:{ !$0.isLetter && !$0.isNumber }).joined(separator:" ")
    }
    public init?(_ raw:String) {
        let line = Self.words(raw)
        guard let prefix = ["cherche plus bas ","cherche plus haut "].first(where:{ line.hasPrefix($0) }) else { return nil }
        query = String(line.dropFirst(prefix.count))
        guard (2...100).contains(query.count) else { return nil }
        down = prefix == "cherche plus bas "
    }
    struct Mark: Hashable {
        let kind,label:String
        let x,y:Double
    }
    enum Choice: Equatable { case found, scroll, blocked, repeated }
    private var history = Set<Set<Mark>>()
    mutating func inspect(_ s:Observation, initial:Observation) -> Choice {
        let app = s.appBundleID.lowercased()
        guard app == initial.appBundleID.lowercased(), VideoBook.apps.contains(app),
              s.width == initial.width, s.height == initial.height, !s.keyboardVisible,
              s.width > 0, s.height > 0, s.elements.count <= 2000 else { return .blocked }
        var state = Set<Mark>()
        for e in s.elements where ["StaticText","Button","Link","Cell","Heading"].contains(e.kind) &&
            e.width > 0 && e.height > 0 && e.centerX >= 0 && e.centerX < s.width && e.centerY >= 0 && e.centerY < s.height {
            let text = Self.words(String(e.label.prefix(512)))
            guard !text.isEmpty else { continue }
            if (" "+text+" ").contains(" "+query+" ") { return .found }
            state.insert(Mark(kind:e.kind,label:text,x:(e.centerX/8).rounded(),y:(e.centerY/8).rounded()))
        }
        guard !state.isEmpty else { return .blocked }
        guard history.insert(state).inserted else { return .repeated }
        return .scroll
    }
}
