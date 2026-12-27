import Foundation

public enum PIMap66 {
    public static let notes="com.apple.mobilenotes"
    public static let chat="com.openai.chat"
    public static func route(_ key:String)->[String] {
        switch key {
        case "releve 12","releve douze","releve note actuelle 12":return [notes,chat]
        case "notes 12","notes douze","note actuelle 12":return [notes]
        case "chatgpt 12","chat gpt 12","chat gpt douze":return [chat]
        default:return []
        }
    }
    public static func title(_ text:String,chat:Bool)->Bool {
        let q=PILesson.key(text)
        return q=="note actuelle 12" || (chat && q=="noe actuelle 12")
    }
    public static func unique(_ ids:[String])->String? {
        let set=Set(ids.filter{!$0.isEmpty})
        return set.count==1 ? set.first:nil
    }
    public static func map(_ kinds:[String])->String {
        let groups=Dictionary(grouping:kinds,by:{$0})
        return groups.keys.sorted().prefix(12).map{String($0.prefix(32))+" × "+String(groups[$0]?.count ?? 0)}.joined(separator:" · ")
    }
}
