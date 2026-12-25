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
    public let started:String
    public let act:String
    public let seen:Bool
    public let gestures,calls:Int
    public let engine:String
    public init(_ brief:PIBrief,date:Date,seen:Bool,gestures:Int,calls:Int,engine:String) {
        schema = "piloes.find.result.v1"
        mission = brief
        started = ISO8601DateFormatter().string(from:date)
        act = ACTMoment(date).label
        self.seen = seen
        self.gestures = gestures
        self.calls = calls
        self.engine = engine
    }
}
