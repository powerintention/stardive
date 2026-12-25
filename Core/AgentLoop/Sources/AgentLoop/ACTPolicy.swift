import Foundation

public struct ACTRule: Codable, Equatable, Sendable {
    public var title = ""
    public var node = ""
    public var minutes = 5
    public var floor = 20
    public var link = ""
    public var permission = 0
    public init() {}
    public var destination:URL? {
        guard link.count <= 2048, let c = URLComponents(string:link),
              c.scheme?.lowercased() == "https", c.user == nil, c.password == nil,
              let host = c.host, !host.isEmpty else { return nil }
        return c.url
    }
    public func blocked(at t:ACTMoment,battery:Int,used:Bool) -> String? {
        guard t.concordant else { return "Écart entre les deux calculs ACT" }
        guard t.ms != nil else { return "Jour libre" }
        guard t.bh != nil else { return "Hors des huit BH" }
        guard !title.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty else { return "Aucune intention configurée" }
        guard (1...120).contains(minutes), t.available >= minutes else { return "Temps insuffisant · replanifier" }
        guard (0...100).contains(floor), floor == 0 || battery >= floor else { return "Batterie insuffisante ou inconnue" }
        guard !used else { return "Déjà lancé dans cette BH" }
        guard link.isEmpty || destination != nil else { return "Lien HTTPS invalide" }
        guard (1...2).contains(permission) else { return "Aperçu uniquement" }
        return nil
    }
}
public struct ACTPlan: Codable, Sendable {
    public let schema:String
    public let bh:Int
    public let rule:ACTRule
    public init(bh:Int,rule:ACTRule) {
        schema="piloes.act.v1"
        self.bh=bh
        var copy=rule
        copy.permission=0
        self.rule=copy
    }
    public func data() throws -> Data {
        let encoder=JSONEncoder()
        encoder.outputFormatting=[.prettyPrinted,.sortedKeys,.withoutEscapingSlashes]
        return try encoder.encode(self)
    }
    public static func preview(_ data:Data) throws -> ACTPlan {
        guard data.count <= 16384 else { throw Issue.invalid }
        let p=try JSONDecoder().decode(ACTPlan.self,from:data)
        let r=p.rule
        guard p.schema == "piloes.act.v1", (1...8).contains(p.bh),
              (1...120).contains(r.minutes), (0...100).contains(r.floor),
              !r.title.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty,
              r.title.count <= 160, r.node.count <= 512,
              r.link.isEmpty || r.destination != nil else { throw Issue.invalid }
        return ACTPlan(bh:p.bh,rule:r)
    }
    enum Issue:Error { case invalid }
}

public struct ACTAttempt:Codable,Sendable {
    public let slot:Int
    public let rule:ACTRule
    public let key:String
    public init(slot:Int,rule:ACTRule,key:String) {
        self.slot=slot; self.rule=rule; self.key=key
    }
    public func revised(_ current:ACTRule,success:Bool) -> ACTRule {
        guard !success, current == rule else { return current }
        var copy=current
        copy.permission=0
        return copy
    }
}

public struct ACTGates:Sendable {
    public let paused:Bool
    public let timer:Bool
    public let links:Bool
    public init(paused:Bool,timer:Bool,links:Bool) {
        self.paused=paused; self.timer=timer; self.links=links
    }
    public var count:Int { paused ? 0 : (timer ? 1 : 0)+(links ? 1 : 0) }
    public func restriction(_ rule:ACTRule) -> String? {
        if paused { return "Missions ACT suspendues" }
        if rule.link.isEmpty { return timer ? nil : "Minuteurs désactivés" }
        return links ? nil : "Ouverture des liens désactivée"
    }
    public static func pauseCommand(_ text:String) -> Bool {
        ["suspends act","suspend act","pause act","pause des missions","suspends les missions"].contains(LocalCommand.normalised(text))
    }
}