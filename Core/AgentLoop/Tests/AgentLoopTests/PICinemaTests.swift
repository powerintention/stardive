import XCTest
import StardiveProtocol
@testable import AgentLoop

final class PICinemaTests: XCTestCase {
    func screen(_ name:String,_ size:String) -> Observation {
        Observation(jpeg:nil,width:900,height:500,elements:[
            ScreenElement(index:1,kind:"Button",label:name,x:50,y:350,width:40,height:40),
            ScreenElement(index:2,kind:"Button",label:size,x:700,y:350,width:40,height:40)
        ],appBundleID:"com.apple.mobilesafari")
    }
    func testGoals() {
        XCTAssertEqual(PICinema.goal("pause puis plein écran"),false)
        XCTAssertEqual(PICinema.goal("lecture puis plein écran"),true)
        XCTAssertNil(PICinema.goal("ne fais pas pause puis plein écran"))
        XCTAssertNil(PICinema.goal("pause puis plein écran puis lecture"))
    }
    func testStates() {
        var a = screen("Lecture","Plein écran")
        XCTAssertEqual(PICinema.next(a,playing:true),.tap(1))
        XCTAssertEqual(PICinema.next(a,playing:false),.tap(2))
        a.elements[1].label = "Exit full screen (f)"
        XCTAssertEqual(PICinema.next(a,playing:false),.complete)
        a.keyboardVisible = true
        XCTAssertEqual(PICinema.next(a,playing:false),.uncertain)
        a.keyboardVisible = false
        a.elements[1].x = 50
        XCTAssertEqual(PICinema.next(a,playing:false),.uncertain)
    }
    func testChain() async {
        let h = Harness(screen:screen("Pause","Plein écran")) { $0.videoMode = true; $0.piCinema = true }
        let middle = screen("Lecture","Plein écran")
        let goal = screen("Lecture","Quitter le plein écran")
        h.phone.react { $0 == .tap(element:1) ? middle : goal }
        await h.say("pause puis plein écran")
        await h.backToListening()
        XCTAssertEqual(h.phone.performed.values,[.tap(element:1),.tap(element:2)])
        XCTAssertEqual(h.model.requests.count,0)
    }
    func testNoDoubleTap() async {
        let h = Harness(screen:screen("Pause","Plein écran")) { $0.videoMode = true; $0.piCinema = true }
        await h.say("pause puis plein écran")
        await h.backToListening()
        XCTAssertEqual(h.phone.performed.values,[.tap(element:1)])
        XCTAssertEqual(h.model.requests.count,0)
    }
}
