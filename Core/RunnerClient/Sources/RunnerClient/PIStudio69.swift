// Read-only demonstration. The only possible output is an editable list of allowlisted app names.
import Foundation
import StardiveProtocol

public enum PIStudio69 {
    // A conservative veto for contradictory hints, independent of the fuzzy score.
    public static func constraints(_ q:String)->[String] {
        let keys=Set("non ne pas jamais sans refuse interdit annuler stop plus seulement uniquement aucun aucune avant apres sauf maximum minimum demain hier lundi mardi mercredi jeudi vendredi samedi dimanche aujourd hui prive privee public publique famille partenaires envoyer transmettre partager transferer publier poster supprimer effacer deplacer lire enregistrer conserver ouvrir fermer copier payer acheter appeler exporter importer synchroniser modifier remplacer valider annuler personnel professionnel local distant hors ligne demi tiers quart minuit midi zero deux trois quatre cinq six sept huit neuf dix onze douze treize quatorze quinze seize vingt trente quarante cinquante cent".split(separator:" ").map(String.init))
        let apps=Set("notes safari fichiers notion calculatrice chatgpt raccourcis stardive master youtube".split(separator:" ").map(String.init))
        let folded=q.folding(options:[.caseInsensitive,.diacriticInsensitive],locale:Locale(identifier:"fr_FR"))
        let tokens=folded.replacingOccurrences(of:"(\\d)\\s*h\\b",with:"$1 h",options:.regularExpression).split{!$0.isNumber && !$0.isLetter}.map(String.init)
        let directional:Set<String>=["vers","depuis","puis","ensuite","avant","apres","remplace","remplacer","transferer","echanger","classer","comparer","rembourse","rembourser","payer","paie","autorise","via","heberge","donne","confie","envoie","vend","prete","invite","livre","soutient","doit","verse","aide","finance","donner"]
        let order=tokens.filter{apps.contains($0)}
        if !directional.isDisjoint(with:tokens) || q.contains("→") || q.contains("->") {
            let filler:Set<String>=["mon","ma","mes","le","la","les","un","une","du","de","des","peux","tu","retrouve","comment","maintenant","montre","merci"]
            return ["ordre"]+tokens.filter{!filler.contains($0)}
        }
        let base=tokens.filter{keys.contains($0) || $0.contains(where:{$0.isNumber})}
        return base+["/"]+order
    }

    public static func accepts(_ q:String,max:Int=260)->Bool {
        !q.utf8.contains(0) && q.utf16.count<=max && !PIFlow67.words(q).isEmpty
    }
    public struct Lens:Codable,Identifiable,Equatable {
        public var id=UUID()
        public let user:String
        public let question:String
        public let terms:String
        public let version:String
        public let date:Date
        public init(user:String,question:String,terms:String,version:String,date:Date=Date()){
            self.user=user;self.question=question;self.terms=terms;self.version=version;self.date=date
        }
        public var usable:Bool {
            !user.isEmpty && user.utf16.count<=40 && !version.isEmpty &&
            PIStudio69.accepts(question) && PIStudio69.accepts(terms,max:120) &&
            PIFlow67.words(question) != PIFlow67.words(terms)
        }
    }
    // Veto an exchange of two terms across a stable pivot even for a verb never seen before.
    static func crossed76(_ a:String,_ b:String)->Bool {
        func tokens(_ text:String)->[String] {
            let filler:Set<String>=["le","la","les","de","du","un","une","des","pour","au","aux","en","sur","et","merci"]
            var seen=Set<String>()
            return text.lowercased().precomposedStringWithCanonicalMapping.split{!$0.isLetter && !$0.isNumber}.map(String.init).filter{$0.count>=2 && !filler.contains($0) && seen.insert($0).inserted}
        }
        let left=tokens(a),right=tokens(b)
        let l=left.filter{right.contains($0)},r=right.filter{left.contains($0)}
        guard l.count==r.count else{return true}
        let diff=l.indices.filter{l[$0] != r[$0]}
        return diff.count==2 && (diff[1]-diff[0])>1
    }
    // Retrieve only a vocabulary hint. Nothing from this path can grant or extend a permission.
    public static func suggestion(_ all:[Lens],user:String,q:String,version:String)->Lens? {
        guard accepts(q) else{return nil}
        let neutral:Set<String>=["retrouve","retrouver","montre","comment","peux","pourquoi","quel","quelles","quelle"]
        let tokens=PIFlow67.words(q).subtracting(neutral)
        let boundary=constraints(q)
        var best:Lens?
        var bestScore=0.0,second=0.0
        for item in all.prefix(48) where item.usable && item.user==user && item.version==version {
            let ref=PIFlow67.words(item.question).subtracting(neutral)
            guard boundary==constraints(item.question),tokens.isSubset(of:ref) || ref.isSubset(of:tokens) else{continue}
            let common=ref.intersection(tokens).count
            guard common>=2,!crossed76(item.question,q) else{continue}
            let score=Double(2*common)/Double(ref.count+tokens.count)
            guard score>=0.60 else{continue}
            if score>bestScore {second=bestScore;bestScore=score;best=item}
            else if best?.terms != item.terms {second=max(second,score)}
        }
        return bestScore-second>=0.10 ? best:nil
    }
    public static func combine(_ first:String,_ other:String?)->String {
        guard let other,other != "NONE",!other.isEmpty,other != first else{return first}
        return (first=="NONE" ? "":first+"\n\n")+"Autre piste · source à vérifier\n"+other
    }
    public static func digest(_ evidence:String)->String {
        let chunks=evidence.components(separatedBy:"\n\n")
        let n=max(1,1200/max(1,chunks.count))
        return chunks.prefix(8).map{$0.count>n ? String($0.prefix(n))+" […]":$0}.joined(separator:"\n")
    }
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
