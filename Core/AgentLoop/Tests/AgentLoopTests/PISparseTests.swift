import XCTest
import StardiveProtocol
@testable import AgentLoop

final class PISparseTests: XCTestCase {
    func fixture(_ n: Int) -> Observation {
        var items = (1...n).map { i in ScreenElement(index:i, kind:i % 3 == 0 ? "Button" : "StaticText", label:"Titre vidéo numéro " + String(i), x:5,y:5,width:50,height:25) }
        items.append(ScreenElement(index:n+1,kind:"Button",label:"Plein écran (f)",x:820,y:470,width:44,height:44))
        return Observation(jpeg:nil,width:900,height:550,elements:items,appBundleID:"com.apple.mobilesafari")
    }

    func testBytesAndIdentity() throws {
        for n in [10,100,500] {
            let a = fixture(n)
            let b = VideoSpeech.projection("plein écran",a)
            let target = try XCTUnwrap(VideoSpeech.button("plein écran",on:a))
            XCTAssertEqual(target,VideoSpeech.button("plein écran",on:b))
            XCTAssertEqual(b.elements.count,1)
            print("PI TEST n=\(n+1)",try VideoSpeech.trial(a).replacingOccurrences(of:"\n",with:" "))
        }
    }

    func testLossyTopOneCreatesFalseHit() {
        var a = fixture(100)
        a.elements.append(ScreenElement(index:102,kind:"Button",label:"Fullscreen",x:20,y:90,width:44,height:44))
        var b = VideoSpeech.projection("plein écran",a)
        XCTAssertNil(VideoSpeech.button("plein écran",on:a))
        XCTAssertNil(VideoSpeech.button("plein écran",on:b))
        b.elements.removeLast()
        XCTAssertNotNil(VideoSpeech.button("plein écran",on:b))
    }

    func testRefusals() {
        for i in 0...3 {
            var a = fixture(10)
            switch i {
            case 0: a.keyboardVisible = true
            case 1: a.appBundleID = "unknown"
            case 2: a.elements[10].x = 9999
            default: a.elements.removeLast()
            }
            XCTAssertNil(VideoSpeech.button("plein écran",on:a))
            XCTAssertNil(VideoSpeech.button("plein écran",on:VideoSpeech.projection("plein écran",a)))
        }
    }
}
