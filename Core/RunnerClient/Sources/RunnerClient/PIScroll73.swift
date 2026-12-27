import Foundation
import StardiveProtocol

/// Inference of a vertical displacement from two *stable pairs*. No coordinates are stored.
/// A receipt is descriptive. It cannot itself request a gesture.
public enum PIScroll73 {
    public struct Rule:Codable,Equatable,Sendable {
        public let user,version,source,query,goal,must,context:String
        public let anchors:[String]
        public let upward:Bool
        public func applies(_ s:PIFusion72.Step,_ app:String)->Bool {
            s.valid && s.user==user && s.version==version && s.must==must && s.goal==goal &&
            s.query==query && s.context==context && source==app && ["Safari","Notes"].contains(app) &&
            anchors.count==2 && Set(anchors).count==2 && anchors.allSatisfy{(8...128).contains($0.utf16.count)}
        }
        public var direction:String {upward ? "haut":"bas"}
    }
    private static func items(_ a:Observation)->[String:Double] {
        var elements=[String:Double](),used=Set<String>()
        for e in a.elements.prefix(600) {
            guard ["StaticText","Text","TextView","Link"].contains(e.kind),
                  e.x>=0,e.y>=0,e.width>0,e.height>=8,e.x+e.width<=a.width,e.y+e.height<=a.height,
                  e.centerY/a.height>0.08,e.centerY/a.height<0.92,
                  (8...128).contains(e.label.utf16.count),!e.label.utf8.contains(0) else{continue}
            if used.insert(e.label).inserted {elements[e.label]=e.centerY/a.height}
            else {elements.removeValue(forKey:e.label)}
        }
        return elements
    }
    private static func pair(_ a:Observation,_ b:Observation,_ source:String)->[String:Double]? {
        guard ["Safari","Notes"].contains(source),let id=PIFlow67.sources[source],
              a.elements.count<=600,b.elements.count<=600,PIStudio69.safePair(a,b,app:id) else{return nil}
        let left=items(a),right=items(b)
        let stable=right.filter{label,y in left[label].map{abs($0-y)<=0.009} ?? false}
        return stable.count>=2 ? stable:nil
    }
    public static func learn(_ a:Observation,_ b:Observation,_ c:Observation,_ d:Observation,source:String,step:PIFusion72.Step)->Rule? {
        guard step.valid,let start=pair(a,b,source),let end=pair(c,d,source),
              b.width==c.width,b.height==c.height else{return nil}
        let target=PIFlow67.words(step.query)
        let keys=start.keys.sorted{(start[$0] ?? 0)<(start[$1] ?? 0)}
        let change=keys.compactMap{key -> (String,Double)? in
            guard let x=start[key],let y=end[key],abs(x-y)>=0.09,abs(x-y)<=0.75 else{return nil}
            return (key,y-x)
        }
        guard change.count>=2, let first=change.first,change.allSatisfy({abs($0.1-first.1)<0.035}) else{return nil}
        guard let one=change.first(where:{!target.isDisjoint(with:PIFlow67.words($0.0))}),
              let two=change.first(where:{$0.0 != one.0 && abs((start[$0.0] ?? 0)-(start[one.0] ?? 0))>0.04}) else{return nil}
        let selected=[one.0,two.0].sorted{(start[$0] ?? 0)<(start[$1] ?? 0)}
        return Rule(user:step.user,version:step.version,source:source,query:step.query,goal:step.goal,
                    must:step.must,context:step.context,anchors:selected,upward:first.1<0)
    }
    public static func matches(_ rule:Rule,_ a:Observation,_ b:Observation,source:String,step:PIFusion72.Step)->Bool {
        guard rule.applies(step,source),let before=pair(a,b,source),
              let x=before[rule.anchors[0]],let y=before[rule.anchors[1]],y-x>0.04 else{return false}
        return true
    }
    public static func verified(_ rule:Rule,_ a:Observation,_ b:Observation,_ c:Observation,_ d:Observation,source:String,step:PIFusion72.Step)->Bool {
        guard matches(rule,a,b,source:source,step:step),let before=pair(a,b,source),let after=pair(c,d,source),
              b.width==c.width,b.height==c.height else{return false}
        let shifts=rule.anchors.compactMap{label ->Double? in
            guard let x=before[label],let y=after[label] else{return nil}
            return (rule.upward ? -1:1)*(y-x)
        }
        guard shifts.count==2,shifts.allSatisfy({(0.09...0.75).contains($0)}) else{return false}
        return abs(shifts[0]-shifts[1])<0.035
    }
}
