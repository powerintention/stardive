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