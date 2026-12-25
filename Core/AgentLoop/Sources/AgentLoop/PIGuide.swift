import Foundation
import StardiveProtocol

/// A closed vocabulary. A failed parse never executes a prefix of a mission.
enum PIGuide: Equatable {
    case start, pause, expand, skip, reveal, down, up
    enum Decision: Equatable { case satisfied, tap(Int), missing, blocked }

    static func plan(_ raw: String) -> [Self]? {
        let key = LocalCommand.normalised(raw, keepDis:true)
        switch key {
        case "affiche les commandes", "montre les commandes", "affiche les boutons": return [.reveal]
        case "passe la pub des que possible", "attends le bouton passer": return [.skip]
        case "mode cinema", "reprends en plein ecran", "lance la video en plein ecran",
             "reprends la lecture en plein ecran": return [.start,.expand]
        case "passe la pub puis mode cinema", "passe la pub puis lance la video en plein ecran":
            return [.skip,.start,.expand]
        default: break
        }
        let counts = ["deux":2,"trois":3,"quatre":4,"cinq":5,"six":6]
        for (word,n) in counts {
            for number in [word,String(n)] {
                if key == "descends " + number + " fois" { return Array(repeating:.down,count:n) }
                if key == "remonte " + number + " fois" { return Array(repeating:.up,count:n) }
            }
        }
        let parts = key.replacingOccurrences(of:" ensuite ",with:" puis ")
            .replacingOccurrences(of:" et ",with:" puis ").components(separatedBy:" puis ")
        guard (1...4).contains(parts.count) else { return nil }
        var result = [Self]()
        for part in parts {
            let item: Self
            switch part {
            case "affiche les commandes", "montre les commandes": item = .reveal
            default:
                switch VideoSpeech.playback(part) {
                case .resume: item = .start
                case .pause: item = .pause
                case .expand: item = .expand
                case .skip: item = .skip
                case nil: return nil
                }
            }
            guard !result.contains(item), !(item == .pause && result.contains(.start)),
                  !(item == .start && result.contains(.pause)),
                  item != .reveal || result.isEmpty, item != .skip || result.allSatisfy({ $0 == .reveal })
            else { return nil }
            result.append(item)
        }
        return result
    }

    static func revealButtons(_ s:Observation) -> [ScreenElement] {
        s.elements.filter { e in
            e.kind == "Button" && ["afficher les commandes","afficher les commandes du lecteur",
                "afficher les commandes de lecture","show controls","show player controls",
                "show playback controls","mostrar controles"].contains(LocalCommand.normalised(e.label,keepDis:true))
        }
    }

    func decide(_ s:Observation) -> Decision {
        guard VideoBook.apps.prefix(2).contains(s.appBundleID.lowercased()), !s.keyboardVisible else { return .blocked }
        let buttons = s.elements.filter { $0.kind == "Button" }
        func checked(_ list:[ScreenElement], satisfied:Bool = false) -> Decision {
            guard let first = list.first else { return .missing }
            guard list.count == 1, PICinema.valid(first,in:s) else { return .blocked }
            return satisfied ? .satisfied : .tap(first.index)
        }
        let play = buttons.filter { VideoSpeech.matches(.resume,label:$0.label) }
        let pause = buttons.filter { VideoSpeech.matches(.pause,label:$0.label) }
        let ads = buttons.filter { VideoSpeech.matches(.skip,label:$0.label) }
        if self == .skip { return checked(ads) }
        guard ads.isEmpty, play.count + pause.count <= 1 else { return .blocked }
        switch self {
        case .reveal:
            if !(play+pause).isEmpty { return checked(play+pause,satisfied:true) }
            return checked(Self.revealButtons(s))
        case .start,.pause:
            return checked(play+pause,satisfied:self == .start ? !pause.isEmpty : !play.isEmpty)
        case .expand:
            let enter = buttons.filter { VideoSpeech.matches(.expand,label:$0.label) }
            let exit = buttons.filter { ["quitter le plein ecran","quitter le mode plein ecran","sortir du plein ecran","exit full screen","exit fullscreen","salir de pantalla completa"].contains(LocalCommand.normalised($0.label.replacingOccurrences(of:" (f)",with:""))) }
            guard enter.count + exit.count <= 1 else { return .blocked }
            return checked(enter+exit,satisfied:!exit.isEmpty)
        default: return .blocked
        }
    }

    static func sameTarget(_ a:ScreenElement,_ b:ScreenElement) -> Bool {
        a.label == b.label && a.identifier == b.identifier && a.kind == b.kind &&
        a.x == b.x && a.y == b.y && a.width == b.width && a.height == b.height
    }
}

struct PIPointer {
    private static func canonical(_ text:String) -> String {
        text.lowercased().folding(options:.diacriticInsensitive,locale:nil)
            .split(whereSeparator:{ !$0.isLetter && !$0.isNumber }).joined(separator:" ")
    }
    let kind:String
    let label:String
    init?(_ raw:String) {
        let key = Self.canonical(raw)
        let prefixes = ["appui long sur le lien ","appuie longuement sur le lien ","double clic sur le texte ","double clique sur le texte ","clique sur le lien "]
        guard let prefix = prefixes.first(where:{ key.hasPrefix($0) }) else { return nil }
        label = String(key.dropFirst(prefix.count))
        guard (3...80).contains(label.count) else { return nil }
        kind = prefix.hasPrefix("double") ? "double" : prefix.hasPrefix("clique") ? "click" : "hold"
    }
    func target(_ s:Observation) -> ScreenElement? {
        guard s.appBundleID.lowercased() == "com.apple.mobilesafari", !s.keyboardVisible else { return nil }
        let matches = s.elements.filter { $0.kind == (kind == "double" ? "StaticText" : "Link") &&
            Self.canonical($0.label) == label }
        guard matches.count == 1, let e = matches.first, PICinema.valid(e,in:s),
              e.width >= 12, e.height >= 8,
              !s.elements.contains(where:{ other in
                  other.index != e.index && (other.kind == "Link" || other.editorKind != nil) &&
                  abs(other.centerX-e.centerX) <= other.width/2 && abs(other.centerY-e.centerY) <= other.height/2
              }) else { return nil }
        return e
    }
}
