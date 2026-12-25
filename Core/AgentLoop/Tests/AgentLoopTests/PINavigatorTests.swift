import XCTest
import StardiveProtocol
@testable import AgentLoop

final class PINavigatorTests: XCTestCase {
    func page(_ text:String) -> Observation {
        Observation(jpeg:nil,width:900,height:550,elements:[
            ScreenElement(index:1,kind:"StaticText",label:text,x:20,y:90,width:200,height:45),
            ScreenElement(index:2,kind:"Button",label:"Bibliothèque",x:20,y:200,width:120,height:44),
            ScreenElement(index:3,kind:"Button",label:"Supprimer",x:20,y:300,width:120,height:44)
        ],appBundleID:"com.apple.mobilenotes")
    }
    func testMenu() throws {
        let a = page("Accueil")
        let view = try XCTUnwrap(PINavigator.ViewState(a,navigate:true))
        XCTAssertEqual(view.buttons.map { $0.index },[2])
        XCTAssertNil(view.choice("1 0.99",minimum:60))
        XCTAssertNil(view.choice("0 0.59",minimum:60))
        XCTAssertEqual(view.choice("0 0.60",minimum:60),"0")
        XCTAssertNil(PINavigator.ViewState(a,navigate:false)?.choice("0 1.00",minimum:60))
        XCTAssertNil(PINavigator.goal("ne fais pas mission trouve budget"))
    }
    func testTwoSteps() async {
        let h = Harness(screen:page("Intro")) {
            $0.videoMode = true
            $0.piNavigate = true
            $0.piPlan = { prompt in prompt.contains("Sommaire".lowercased()) ? "down 0.88" : "0 0.82" }
        }
        let middle = page("Sommaire"), end = page("Budget vacances")
        h.phone.react { $0 == .tap(element:2) ? middle : end }
        await h.say("mission trouve budget")
        await h.backToListening()
        XCTAssertEqual(h.phone.performed.values,[.tap(element:2),.swipe(.up)])
        XCTAssertEqual(h.model.requests.count,0)
    }
    func testRepeats() async {
        let h = Harness(screen:page("Intro")) {
            $0.videoMode = true; $0.piPlan = { _ in "down 0.95" }
        }
        await h.say("mission trouve budget")
        await h.backToListening()
        XCTAssertEqual(h.phone.performed.values,[.swipe(.up)])
    }
    func testLate() async {
        let clock = TestClock()
        let h = Harness(screen:page("Intro"),loopClock:clock) {
            $0.videoMode = true; $0.piPlan = { _ in clock.advance(by:100); return "down 0.95" }
        }
        await h.say("mission trouve budget")
        await h.backToListening()
        XCTAssertEqual(h.phone.performed.values,[])
    }
}
