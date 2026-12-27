import XCTest
import AgentLoop

final class PISteer65Tests:XCTestCase {
    let apps=["calculatrice":"C","fichiers":"F"]
    func testPauseInvalidatesEvenAfterResume(){
        var s=PISteer65(["S","M"])
        XCTAssertNotNil(s.control("pause",apps:apps))
        XCTAssertNil(s.take(s.revision))
        XCTAssertNotNil(s.control("reprends",apps:apps))
        XCTAssertNil(s.take(0))
        XCTAssertEqual(s.take(2),"S")
        XCTAssertFalse(s.edited)
    }
    func testInsertWhilePaused(){
        var s=PISteer65(["S","F","M"])
        XCTAssertEqual(s.take(0),"S")
        _=s.control("attends",apps:apps)
        _=s.control("avant ca ouvre calculatrice",apps:apps)
        XCTAssertEqual(s.remaining,["C","F","M"])
        XCTAssertTrue(s.paused)
        XCTAssertTrue(s.edited)
    }
    func testChangeDuringObservation(){
        var s=PISteer65(["F","M"])
        _=s.control("finalement calculatrice",apps:apps)
        XCTAssertNil(s.take(0))
        XCTAssertEqual(s.remaining,["C","M"])
    }
    func testCancelIsTerminal(){
        var s=PISteer65(["F","M"])
        _=s.control("annule le parcours",apps:apps)
        XCTAssertNil(s.control("reprends",apps:apps))
        XCTAssertNil(s.take(1))
        XCTAssertTrue(s.cancelled)
    }
    func testBoundsAndAmbiguity(){
        var s=PISteer65(["A","B","C","D","F","M"])
        _=s.take(0)
        _=s.control("ouvre calculatrice",apps:apps)
        XCTAssertNil(s.control("ouvre fichiers ou calculatrice",apps:apps))
        XCTAssertNil(s.control("ne continue pas",apps:apps))
        XCTAssertEqual(s.revision,0)
        XCTAssertEqual(s.remaining,["B","C","D","F","M"])
    }
    func testReturnAlreadyDispatched(){
        var s=PISteer65(["M"])
        _=s.take(0)
        XCTAssertNil(s.control("ouvre fichiers",apps:apps))
    }
}
