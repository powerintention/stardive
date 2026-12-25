import XCTest
import StardiveProtocol
@testable import AgentLoop

final class PIFindTests: XCTestCase {
    func page(_ text:String) -> Observation {
        Observation(jpeg:nil,width:900,height:550,elements:[
            ScreenElement(index:1,kind:"StaticText",label:text,x:20,y:90,width:200,height:45)
        ],appBundleID:"com.apple.mobilenotes")
    }
    func testDeltaAndWords() throws {
        var search = try XCTUnwrap(PIFind("cherche plus haut été"))
        XCTAssertFalse(search.down)
        let a = page("déterminé")
        XCTAssertEqual(search.inspect(a,initial:a),.scroll)
        XCTAssertEqual(search.inspect(page("Bilan"),initial:a),.scroll)
        XCTAssertEqual(search.inspect(a,initial:a),.repeated)
        XCTAssertEqual(search.inspect(page("cet ETE !"),initial:a),.found)
        XCTAssertNil(PIFind("ne cherche plus haut été"))
    }
    func testStopOnContextChange() throws {
        var search = try XCTUnwrap(PIFind("cherche plus bas budget"))
        let a = page("Budget")
        var b = a
        b.keyboardVisible = true
        XCTAssertEqual(search.inspect(b,initial:a),.blocked)
        b = a
        b.appBundleID = "com.apple.mobilesafari"
        XCTAssertEqual(search.inspect(b,initial:a),.blocked)
        b = a
        b.elements[0].y = 1200
        XCTAssertEqual(search.inspect(b,initial:a),.blocked)
    }
    func testStopAfterFinding() async {
        let h = Harness(screen:page("Intro")) { $0.videoMode = true; $0.piSearchLimit = 4 }
        let end = page("ACT TIME Live")
        h.phone.react { _ in end }
        await h.say("cherche plus bas ACT TIME")
        await h.backToListening()
        XCTAssertEqual(h.phone.performed.values,[.swipe(.up)])
        XCTAssertEqual(h.model.requests.count,0)
    }
    func testStagnation() async {
        let h = Harness(screen:page("Intro")) { $0.videoMode = true; $0.piSearchLimit = 4 }
        await h.say("cherche plus haut budget")
        await h.backToListening()
        XCTAssertEqual(h.phone.performed.values,[.swipe(.down)])
        XCTAssertEqual(h.model.requests.count,0)
    }
}
