import StardiveProtocol
import Foundation

public struct PIBrief: Codable, Sendable, Equatable {
    public let schema:String
    public let id:UUID
    public let path:[String]
    public let target:String
    public init(path:[String],target:String) {
        schema = "piloes.find.v1"
        id = UUID()
        self.path = path
        self.target = target
    }
    public var valid:Bool {
        schema == "piloes.find.v1" && (1...24).contains(path.count) &&
        (path+[target]).allSatisfy { field in
            (1...100).contains(field.count) && !field.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty &&
            field.rangeOfCharacter(from:.controlCharacters) == nil
        } && PINavigator.goal("mission trouve "+target) != nil
    }
    public static func parse(_ data:Data) -> Self? {
        guard data.count <= 16384, let object = try? JSONSerialization.jsonObject(with:data) as? [String:Any],
            Set(object.keys) == Set(["schema","id","path","target"]),
            let brief = try? JSONDecoder().decode(Self.self,from:data), brief.valid else { return nil }
        return brief
    }
}

public struct PIReceipt: Codable, Sendable {
    public let schema:String
    public let mission:PIBrief
    public let attempt:UUID
    public let host:String
    public let slot:Int
    public let started:String
    public let act:String
    public let seen:Bool
    public let gestures,calls:Int
    public let engine:String
    public init(_ brief:PIBrief,date:Date,seen:Bool,gestures:Int,calls:Int,engine:String,host:String = "",attemptID:UUID = UUID()) {
        schema = "piloes.find.result.v1"
        mission = brief
        attempt = attemptID
        self.host = host
        let moment = ACTMoment(date)
        slot = moment.ms != nil && moment.concordant ? (moment.bh ?? 0) : 0
        started = ISO8601DateFormatter().string(from:date)
        act = ACTMoment(date).label
        self.seen = seen
        self.gestures = gestures
        self.calls = calls
        self.engine = engine
    }
}

public struct PIVote: Codable, Sendable {
    public let receipt:PIReceipt
    public let yes:Bool
    public init(_ r:PIReceipt,_ vote:Bool) { receipt = r; yes = vote }
}
public struct PIScore: Sendable {
    public let count,positive:Int
    public let lastYes:Bool
    public var value:Double { Double(positive+1)/Double(count+2) }
    public var ready:Bool { eligible(60) }
    public func eligible(_ threshold:Int) -> Bool {
        count >= 3 && (positive+1)*100 >= max(60,min(95,threshold))*(count+2) && lastYes
    }
    public init(_ votes:[PIVote],brief:PIBrief,slot:Int,host:String) {
        var seen = Set<UUID>()
        let list = votes.reversed().filter { v in
            let r = v.receipt
            return slot > 0 && !host.isEmpty && r.host == host && r.slot == slot &&
                r.mission.path == brief.path && r.mission.target == brief.target &&
                seen.insert(r.attempt).inserted
        }.prefix(30)
        count = list.count
        positive = list.filter { $0.yes }.count
        lastYes = list.first?.yes == true
    }
}
extension PINavigator {
    public static func see(_ screen:Observation,brief:PIBrief) -> Bool? {
        guard let view = ViewState(screen,navigate:false), let goal = goal("mission trouve "+brief.target) else { return nil }
        return view.found(goal)
    }
}
