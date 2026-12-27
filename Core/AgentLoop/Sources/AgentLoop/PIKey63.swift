import Foundation

/// Local speech adaptation. Inputs are already folded by PILesson.key.
public enum PIKey63 {
    public static func clean(_ raw:String)->String {
        var q=raw
        for p in ["est ce que tu peux ","peux tu ","tu peux ","je voudrais que tu ","je veux que tu ","s il te plait "] where q.hasPrefix(p){q=String(q.dropFirst(p.count))}
        for p in [" s il te plait"," merci"," stp"] where q.hasSuffix(p){q=String(q.dropLast(p.count))}
        return q
    }
    public static func negative(_ q:String)->Bool {
        !Set(q.split(separator:" ").map(String.init)).isDisjoint(with:["ne","pas","jamais","sans","annule","non","aucun","ni","sauf","ou"])
    }
    public static func teaching(_ q:String)->Bool {
        let v=q.split(separator:" ").first.map(String.init) ?? ""
        return ["apprends","apprend","apprendre","cree","creer","memorise","enregistre","retiens","retient","garde","ajoute","fabrique","sauvegarde","faire","fais","faisons","appelle","nomme"].contains(v)
            && (["touche","douche","macro","parcours","sequence","routine","bouton"].contains{q.split(separator:" ").contains(Substring($0))} || q.contains(" pour ") && !apps(q).isEmpty)
    }
    public static func apps(_ raw:String)->[String] {
        let q=raw.replacingOccurrences(of:"chat g p t",with:"chatgpt").replacingOccurrences(of:"chat gpt",with:"chatgpt")
        let aliases=["safari":"safari","fichiers":"fichiers","fichier":"fichiers","notion":"notion","calculatrice":"calculatrice","raccourci":"raccourcis","raccourcis":"raccourcis","chatgpt":"chat gpt"]
        return q.split(separator:" ").compactMap{aliases[String($0)]}
    }
    public static func reuse(_ q:String)->String? {
        for p in ["garde ce parcours sous le nom ","memorise ce parcours sous le nom ","enregistre ce parcours sous le nom ","appelle ce parcours ","nomme ce parcours ","garde ce parcours comme touche ","memorise ce parcours comme "] where q.hasPrefix(p){
            return String(q.dropFirst(p.count))
        }
        return nil
    }
    public static func lesson(_ q:String)->(name:String,apps:[String])? {
        guard teaching(q),!negative(q) else{return nil}
        var body=q.split(separator:" ").dropFirst().joined(separator:" ")
        for p in ["moi ","la ","le ","une ","un ","ma ","mon ","nouvelle ","nouveau ","touche ","douche ","macro ","parcours ","sequence ","routine ","bouton ","appelee ","appele ","nommee ","nomme "] where body.hasPrefix(p){body=String(body.dropFirst(p.count))}
        for divider in [" pour "," avec "," qui ouvre "," qui lance "," en ouvrant "] {
            let parts=body.components(separatedBy:divider)
            guard parts.count==2 else{continue}
            let tail=parts[1].replacingOccurrences(of:"chat g p t",with:"chatgpt").replacingOccurrences(of:"chat gpt",with:"chatgpt")
            let tokens=tail.split(separator:" ").map(String.init)
            let skip:Set<String>=["puis","et","ensuite","apres","ouvre","ouvrir","lance","lancer","les","le","la","dans","sur","va","vers","enfin","retour","a","master","reviens","l","app","application"]
            let path=tokens.filter{!skip.contains($0)}.map{apps($0).first ?? $0}
            return (parts[0],path)
        }
        return nil
    }
    public static func replay(_ q:String,keys:Set<String>)->String? {
        guard !negative(q) else{return nil}
        for p in ["lance la touche ","relance la touche ","joue la touche ","appuie sur la touche ","active la touche ","lance le parcours ","relance ","lance ","rejoue ","active ","execute "] where q.hasPrefix(p){
            let name=String(q.dropFirst(p.count))
            if keys.contains(name){return name}
        }
        return nil
    }
    public static func modelName(_ candidate:String, in q:String)->String? {
        let name=candidate.trimmingCharacters(in:.whitespacesAndNewlines)
        guard teaching(q),!negative(q),name.count>=2,name.count<=28,(" "+q+" ").contains(" "+name+" "),apps(name).isEmpty else{return nil}
        return name
    }
}
