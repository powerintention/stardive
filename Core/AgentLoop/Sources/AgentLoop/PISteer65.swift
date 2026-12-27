/// Single-writer queue. A ticket is valid only until the next instruction.
public struct PISteer65: Sendable {
    public private(set) var remaining:[String]
    public private(set) var revision=0
    public private(set) var paused=false
    public private(set) var cancelled=false
    public private(set) var edited=false
    private var dispatched=0
    public init(_ targets:[String]=[]) { remaining=targets }
    public mutating func take(_ ticket:Int)->String? {
        guard ticket==revision,!paused,!cancelled,!remaining.isEmpty else{return nil}
        dispatched+=1
        return remaining.removeFirst()
    }
    public mutating func control(_ q:String,apps:[String:String])->String? {
        guard !cancelled,let home=remaining.last else{return nil}
        let message:String
        switch q {
        case "pause","pause parcours","attends","mets en pause","pause le parcours":
            paused=true
            message="Pause au point de contrôle. Dis Pilote, reprends."
        case "reprends","reprend","continue","reprends le parcours","reprendre":
            paused=false
            message="Reprise après vérification de l’écran."
        case "annule","annule le parcours","annule la suite","arrete le parcours":
            cancelled=true
            remaining=[]
            message="Suite annulée. La session reste ouverte."
        default:
            let insert=["avant ca ouvre ","avant ca ","insere ","ajoute ","ouvre "]
            let replace=["finalement ouvre ","finalement ","plutot ","remplace la suite par "]
            guard let p=(insert+replace).first(where:{q.hasPrefix($0)}) else{return nil}
            let name=String(q.dropFirst(p.count))
            guard let id=apps[name],id != home else{return nil}
            let next=insert.contains(p) ? [id]+remaining : [id,home]
            guard next.count+dispatched<=6 else{return "Limite de cinq apps. Parcours inchangé."}
            remaining=next
            edited=true
            message=(insert.contains(p) ? "Étape ajoutée · " : "Nouvelle destination avant retour · ")+name+(paused ? " · en pause" : "")
        }
        revision+=1
        return message
    }
}
