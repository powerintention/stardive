import Foundation
import StardiveProtocol

public struct PILesson: Codable, Equatable, Sendable {
    public let phrase:String
    public let label:String
    public static let actions = ["play":"play","pause":"pause","expand":"plein écran","down":"descends","up":"remonte","cinema":"mode cinéma","path":"parcours master","unknown":"aucune action"]
    public static func key(_ t:String) -> String {
        t.lowercased().folding(options:.diacriticInsensitive,locale:nil)
            .split(whereSeparator:{ !$0.isLetter && !$0.isNumber }).joined(separator:" ")
    }
    public init?(_ text:String,_ label:String) {
        let q = Self.key(text)
        guard Self.actions[label] != nil, (3...140).contains(q.count),
              q.split(separator:" ").count <= 20, VideoSpeech.command(text) == nil,
              !["pilote","veille","arrete","stop"].contains(q),
              label == "unknown" || PIIntent.eligible(text) else { return nil }
        self.phrase=q
        self.label=label
    }
    public static func load(_ raw:String) -> [Self] {
        guard raw.utf8.count <= 100000, let list = try? JSONDecoder().decode([Self].self,from:Data(raw.utf8)),
              list.count <= 100, Set(list.map(\.phrase)).count == list.count,
              list.allSatisfy({ Self($0.phrase,$0.label) == $0 }) else { return [] }
        return list
    }
    public static func nearby(_ text:String,_ rows:[Self]) -> [Self] {
        func tokens(_ s:String) -> Set<Substring> {
            Set(key(s).split(separator:" ").filter{$0.count > 2}).subtracting(["les","des","une","pour","veux","moi","est","dans","sur","cette","avec","que","peux","aimerais"])
        }
        let query = tokens(text)
        var ranked = [(Int,Self)]()
        for row in rows where PIIntent.commands[row.label] != nil || row.label == "unknown" {
            let other = tokens(row.phrase)
            let overlap = query.intersection(other).count
            if overlap >= 2 { ranked.append((200*overlap/(query.count+other.count),row)) }
        }
        ranked.sort { $0.0 == $1.0 ? $0.1.phrase < $1.1.phrase : $0.0 > $1.0 }
        return ranked.prefix(3).map{$0.1}
    }
}

struct PIPathMark:Equatable {
    let code:String
    let step:Int
    let total:Int
    static func read(_ s:Observation) -> (Self,ScreenElement)? {
        guard s.appBundleID.lowercased() == "com.apple.mobilesafari", !s.keyboardVisible else { return nil }
        let candidates=s.elements.filter{ $0.kind=="Button" && $0.label.hasPrefix("Parcours PI ") }
        guard candidates.count==1,let e=candidates.first,PICinema.valid(e,in:s) else { return nil }
        let w=e.label.split(separator:" ")
        guard w.count==6,w[4]=="sur",w[2].count==8,w[2].allSatisfy({$0.isHexDigit}),
              let i=Int(w[3]),let n=Int(w[5]),(1...6).contains(n),(1...n+1).contains(i) else { return nil }
        return (Self(code:String(w[2]),step:i,total:n),e)
    }
}
