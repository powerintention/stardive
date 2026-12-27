// Read-only demonstration. The only possible output is an editable list of allowlisted app names.
import Foundation
import StardiveProtocol

public enum PIStudio69 {
    public static let roles=["0 · Ikigai","1 · FarMa","2 · FlaM","3 · FraM","4 · FloW","4p5 · ForMa","5 · FloWork","6 · FarM","7 · FolloWork","8 · FaM","9 · Universe"]
    public static let aims=["Retrouve le sens et les contraintes.","Repère les aspirations ou tensions.","Distingue les faits des hypothèses.","Vérifie contexte et moyens.","Indique le prochain geste et son contrôle.","Décris une procédure transmissible.","Décompose le projet en tâches.","Évalue les résultats et le coût.","Cherche un échec et son test.","Vérifie la cohérence collective.","Relie les points de vue utiles."]
    public static func focus(_ payload:[String:JSONValue])->String? {
        guard let system=payload["system"],system["screen_locked"]?.boolValue==false,
              let id=system["foreground_app"]?.stringValue,!id.isEmpty else{return nil}
        return id
    }
    public struct Trace {
        public private(set) var steps=[String]()
        public private(set) var complete=false
        public private(set) var blocked=false
        public private(set) var samples=0
        private let me:String
        private let apps:[String:String]
        private let start:Date
        private var last:Date
        private var previous=""
        public init(me:String,apps:[String:String],at:Date){
            self.me=me;self.apps=apps;start=at;last=at
        }
        public var draft:[String]? {complete && !blocked && !steps.isEmpty ? steps:nil}
        public mutating func receive(_ id:String?,at:Date) {
            guard !complete,!blocked else{return}
            samples+=1
            guard let id,!id.isEmpty,!me.isEmpty,at>=last,at.timeIntervalSince(last)<=6,at.timeIntervalSince(start)<90 else {blocked=true;return}
            last=at
            if id=="com.apple.springboard" {previous="";return}
            let names=apps.filter{$0.value==id}.map{$0.key}
            guard id==me || names.count==1 else{blocked=true;return}
            let stable=previous==id
            previous=id
            guard stable else{return}
            if id==me {if !steps.isEmpty {complete=true};return}
            guard let name=names.first,steps.last != name else{return}
            guard steps.count<5 else{blocked=true;return}
            steps.append(name)
        }
    }
    public static func passages(_ frame:Observation,query:Set<String>)->[String] {
        guard !query.isEmpty else{return []}
        var ranked=[(String,Int,Int)]()
        for (i,e) in frame.elements.prefix(400).enumerated() where ["StaticText","Text","TextView","Header","Link"].contains(e.kind) {
            let item=String(e.label.prefix(420))
            let score=PIFlow67.words(item).intersection(query).count
            if score>=min(2,query.count) {ranked.append((item,score,i))}
        }
        return ranked.sorted{p,q in p.1==q.1 ? p.2<q.2:p.1>q.1}.map{$0.0}
    }
    public static func safePair(_ a:Observation,_ b:Observation,app:String)->Bool {
        PIFlow67.safe(a,app:app) && PIFlow67.safe(b,app:app) &&
        a.width==b.width && a.height==b.height && a.width.isFinite && a.height.isFinite
    }
}
