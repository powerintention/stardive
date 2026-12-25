import Foundation
import StardiveProtocol

enum PICinema {
    enum Step: Equatable { case tap(Int), complete, uncertain }
    static func goal(_ phrase: String) -> Bool? {
        switch LocalCommand.normalised(phrase) {
        case "pause puis plein ecran", "pause puis en plein ecran": return false
        case "lecture puis plein ecran", "play puis plein ecran", "reprends puis plein ecran": return true
        default: return nil
        }
    }

    // Only positive, unique controls count. A missing button is not evidence.
    static func next(_ screen: Observation, playing: Bool) -> Step {
        let start = VideoSpeech.projection("play",screen).elements
        let stop = VideoSpeech.projection("pause",screen).elements
        guard start.count + stop.count == 1,
              let toggle = VideoSpeech.button(start.isEmpty ? "pause" : "play",on:screen),
              valid(toggle,in:screen) else { return .uncertain }
        let exits = screen.elements.filter { e in
            e.kind == "Button" && ["quitter le plein ecran","quitter le mode plein ecran","sortir du plein ecran","exit full screen","exit fullscreen","salir de pantalla completa"].contains(LocalCommand.normalised(e.label.replacingOccurrences(of:" (f)",with:"")))
        }
        let enter = VideoSpeech.projection("plein écran",screen).elements
        guard exits.count + enter.count == 1, let size = exits.first ?? VideoSpeech.button("plein écran",on:screen),
              size.index != toggle.index, valid(size,in:screen) else { return .uncertain }
        if playing != start.isEmpty { return .tap(toggle.index) }
        return exits.isEmpty ? .tap(size.index) : .complete
    }
    static func valid(_ e: ScreenElement,in s: Observation) -> Bool {
        e.index > 0 && e.editorKind == nil && e.x >= 0 && e.y >= 0 && e.width > 0 && e.height > 0 &&
        e.x+e.width <= s.width && e.y+e.height <= s.height &&
        s.elements.filter { $0.index == e.index }.count == 1 &&
        !s.elements.contains { $0.kind == "Button" && $0.index != e.index &&
            abs($0.centerX-e.centerX) < $0.width/2 && abs($0.centerY-e.centerY) < $0.height/2 }
    }
}
