import Foundation
import StardiveProtocol

/// Only a stable, unambiguous navigation control in the expected app.
public enum PIStableSearch59 {
    public static func action(_ first:Observation, _ fresh:Observation, now:Date=Date()) -> Action? {
        guard first.appBundleID=="notion.id",fresh.appBundleID==first.appBundleID,
              abs(fresh.capturedAt.timeIntervalSince(now))<3 else{return nil}
        func matches(_ s:Observation)->[ScreenElement] {
            s.elements.filter { e in
                let role=String(describing:e.kind).lowercased()
                return (role.contains("button") || role.contains("tab") || role.contains("search")) &&
                 ["rechercher","recherche","search"].contains(e.label.lowercased()) &&
                 !e.isKey && !e.isToggle && e.width>0 && e.height>0
            }
        }
        let a=matches(first),b=matches(fresh)
        guard a.count==1,b.count==1,let x=a.first,let y=b.first,x.label==y.label,x.index==y.index,
              x.x==y.x,x.y==y.y,x.width==y.width,x.height==y.height else{return nil}
        let action=Action.tap(element:y.index)
        guard RiskGate.risk(of:action,in:fresh)==nil else{return nil}
        return action
    }
    public static func field(_ s:Observation)->Bool {
        s.appBundleID=="notion.id" && s.elements.contains { e in
            let name=e.label.lowercased()
            return e.isTextInput && (name.contains("recherch") || name.contains("search") || String(describing:e.kind).lowercased().contains("search"))
        }
    }
}
