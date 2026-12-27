import Foundation

/// Parse a normalized voice command. Learning never launches an app.
public enum PIKey62 {
    public static func lesson(_ q:String) -> (name:String, apps:[String])? {
        let prefixes=["apprends la touche ","apprend la touche ","apprendre la touche ","cree la touche ","memorise la touche ","enregistre la touche "]
        guard let prefix=prefixes.first(where:{q.hasPrefix($0)}) else{return nil}
        let parts=String(q.dropFirst(prefix.count)).components(separatedBy:" pour ")
        guard parts.count==2 else{return ("",[])}
        let aliases=["fichier":"fichiers","raccourci":"raccourcis","chatgpt":"chat gpt","chat g p t":"chat gpt","la calculatrice":"calculatrice","les fichiers":"fichiers"]
        let route=parts[1].components(separatedBy:" puis ").map{aliases[$0] ?? $0}
        return (parts[0],route)
    }
}
