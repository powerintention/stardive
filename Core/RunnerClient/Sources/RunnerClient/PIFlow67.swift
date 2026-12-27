// Local observation, ranking and receipts. No network or tool dispatch.
import Foundation
import StardiveProtocol

public enum PIFlow67 {
    public static let safari = "com.apple.mobilesafari"
    public static let sources = ["Safari": safari, "Notes":"com.apple.mobilenotes", "ChatGPT":"com.openai.chat", "X":"com.atebits.Tweetie2"]
    public static func safe(_ o:Observation, app:String) -> Bool {
        !app.isEmpty && o.appBundleID == app && !o.keyboardVisible && o.width > 0 && o.height > 0 &&
        !o.elements.contains { ["SecureTextField","Alert","Sheet","Dialog","Keyboard"].contains($0.kind) }
    }
    public struct Ticket: Equatable {
        public let video:String
        public let action:String
        public let stamp:Int
        public let element:ScreenElement
        public var link:String { "https://www.youtube.com/watch?v=\(video)&t=\(stamp/1000)s" }
    }
    public static func ticket(_ o:Observation, code:String, action:String, done:Bool = false) -> Ticket? {
        guard safe(o,app:safari), ["mark","study"].contains(action),
              code.utf8.count == 6, code.utf8.allSatisfy({ (48...57).contains($0) }) else {return nil}
        let hits=o.elements.filter { $0.kind=="Button" && $0.label.hasPrefix("PI67 ") }
        guard hits.count==1,let e=hits.first,e.index>0,e.x>=0,e.y>=0,e.width>=40,e.height>=30,
              e.width<=min(450,o.width),e.height<=110,e.x+e.width<=o.width,e.y+e.height<=o.height else{return nil}
        let p=e.label.components(separatedBy:" ")
        guard p.count==6,p[1]==code,p[2].utf8.count==11,
              p[2].utf8.allSatisfy({ (48...57).contains($0) || (65...90).contains($0) || (97...122).contains($0) || $0==45 || $0==95 }),
              p[3]==action, p[4]==(done ? "done":"ready"),let stamp=Int(p[5]),
              String(stamp)==p[5],(0...604800000).contains(stamp),action != "study" || stamp>=5000 else{return nil}
        return Ticket(video:p[2],action:action,stamp:stamp,element:e)
    }
    public static func confirmed(_ planned:Ticket, _ result:Ticket) -> Bool {
        planned.video==result.video && planned.action==result.action && abs(planned.stamp-result.stamp)<=150 &&
        planned.element.label.split(separator:" ")[1]==result.element.label.split(separator:" ")[1] &&
        planned.element.label.contains(" ready ") && result.element.label.contains(" done ")
    }
    public static func words(_ input:String)->Set<String>{
        let skip:Set<String>=["les","des","une","pour","avec","dans","sur","qui","que","aux","par","est","the","and","for","plus","mon","mes","cette","ces","ton","son","tes"]
        let s=input.folding(options:[.caseInsensitive,.diacriticInsensitive],locale:Locale(identifier:"fr_FR"))
        return Set(s.split { !$0.isLetter && !$0.isNumber }.map(String.init).filter{$0.count>=2 && !skip.contains($0)})
    }
    public static func best(_ passages:[String], goal:String)->String? {
        let q=words(goal)
        guard !q.isEmpty else{return nil}
        var n=0, pick:String?
        for text in passages.prefix(400) {
            let short=String(text.prefix(420))
            let score=words(short).intersection(q).count
            if score>n && score >= min(q.count,2) {pick=short;n=score}
        }
        return pick
    }
    public static func candidate(_ o:Observation, source:String, goal:String)->String? {
        guard let app=sources[source],safe(o,app:app) else{return nil}
        return best(o.elements.filter{["StaticText","Text","TextView","Header","Link"].contains($0.kind)}.map(\.label),goal:goal)
    }
    public struct Entry:Codable,Identifiable,Equatable {
        public var id=UUID()
        public var date:Date
        public var source:String
        public var body:String
        public var accepted:Bool?
        public init(_ source:String,_ body:String,at now:Date=Date()) {
            self.source=source;self.body=String(body.prefix(700));date=now
        }
    }
    // Persist only the cursor, references and selected extracts. Never persist an authorization.
    public struct Reading:Codable,Identifiable,Equatable {
        public var id=UUID()
        public var alias70:String?
        public var owner70:String?
        public var added70:Bool?
        public let goal:String
        public let version:String
        public let start:Date
        public let end:Date
        public var pending=Array((2...12).reversed())
        public var found=0
        public var skipped=0
        public var history=[String]()
        public init(_ goal:String, version:String, hours:Int, at date:Date) {
            self.goal=goal;self.version=version
            start=date;end=date.addingTimeInterval(Double(min(6,max(2,hours)))*3600)
        }
        public func allows(_ doc:Int, version:String, at date:Date)->Bool {
            date>=start && date<end && !self.version.isEmpty && version==self.version && pending.first==doc && (2...12).contains(doc)
        }
        public mutating func record(_ doc:Int, version:String, extract:String, at date:Date)->Bool {
            guard allows(doc,version:version,at:date),!extract.isEmpty else{return false}
            if extract=="NONE" {skipped+=1;history.append("Note \(doc) · aucun passage")}
            else {found+=1;history.append(extract.count>6500 ? String(extract.prefix(6490))+" […]":extract)}
            pending.removeFirst();return true
        }
        public var report:String {
            ([goal+(alias70.map{"\nPiste complémentaire · "+$0} ?? ""),"\(11-pending.count)/11 notes · \(found) avec extrait · \(skipped) sans résultat"]+history).joined(separator:"\n\n")
        }
    }
    public struct Book:Codable {
        public var checkpoint72:String?
        public var gesture73:PIScroll73.Rule?
        public var fusion72:[PIFusion72.Receipt]?
        public var lenses70:[PIStudio69.Lens]?
        public var jobs:[Reading]?
        public var alert68:Bool?
        public var entries:[Entry]=[]
        public var goal=""
        public var source="Safari"
        public var cutoff:Date?
        public var scans=0, outside=0, repeats=0, gaps=0, found=0
        public var last:Date?
        public init(){}
        public mutating func begin(source:String,goal:String,hours:Int,now:Date) {
            self.source=source;self.goal=goal
            cutoff=now.addingTimeInterval(Double(min(6,max(2,hours)))*3600)
            scans=0;outside=0;repeats=0;found=0;gaps=0;last=now
        }
        public func valid(at now:Date)->Bool {
            guard let t=cutoff,let last else{return false}
            return now>=last && now<t && t.timeIntervalSince(now)<=21600 && sources[source] != nil && !words(goal).isEmpty
        }
        public mutating func add(_ entry:Entry) {
            entries.insert(entry,at:0)
            if entries.count>256 { entries.removeLast(entries.count-256) }
        }
        public mutating func tick(_ a:Observation,_ b:Observation,at now:Date)->Bool {
            guard valid(at:now),let app=sources[source] else{return false}
            if let last, now.timeIntervalSince(last)>45 { gaps+=1 }
            scans+=1; last=now
            guard PIStudio69.safePair(a,b,app:app) else{outside+=1;return false}
            let terms=words(goal)
            let first=Set(PIStudio69.passages(a,query:terms))
            let stable=PIStudio69.passages(b,query:terms).filter{first.contains($0)}
            guard !stable.isEmpty else{return false}
            let known=Set(entries.filter{$0.source==source}.map{$0.body})
            guard let pick=stable.first(where:{!known.contains($0)}) else{repeats+=1;return false}
            add(Entry(source,pick,at:now));found+=1;return true
        }
        public func search(_ query:String,after date:Date = .distantPast)->[Entry] {
            let q=words(query)
            return entries.filter{$0.date>=date && (q.isEmpty || words($0.source+" "+$0.body).isSuperset(of:q))}
        }
    }
}
