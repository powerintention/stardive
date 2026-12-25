import XCTest
import AgentLoop

final class ACTTests: XCTestCase {
    func moment(_ iso:String) -> ACTMoment { ACTMoment(ISO8601DateFormatter().date(from:iso)!) }
    func testParis() {
        let t=moment("2026-12-25T15:58:43Z")
        XCTAssertEqual(t.ms,8); XCTAssertEqual(t.bh,6); XCTAssertEqual(t.weekday,5)
        XCTAssertEqual(t.available,61); XCTAssertEqual(t.cycle,6)
    }
    func testFree() {
        XCTAssertNil(moment("2026-12-28T10:00:00Z").ms)
        XCTAssertNil(moment("2026-12-25T21:00:00Z").bh)
        XCTAssertEqual(moment("2026-12-25T06:59:59Z").available,0)
        XCTAssertEqual(moment("2026-07-06T04:00:00Z").bh,1)
    }
    func testBorrow() {
        let t=moment("2026-03-01T10:00:00Z")
        XCTAssertEqual(t.ms,8); XCTAssertEqual(t.cycle,1)
        XCTAssertEqual(moment("2026-03-02T10:00:00Z").ms,1)
    }
    func testSpeech() {
        var w=PilotWindow(seconds:30)
        XCTAssertTrue(ACTMoment.matches("ACT TIME Live"))
        XCTAssertFalse(ACTMoment.matches("annule ACT TIME Live"))
        XCTAssertEqual(w.receive("act time live",now:10),.ignored)
        _=w.receive("Pilote, act time live",now:12)
        XCTAssertEqual(w.receive("act time live",now:15),.command("act time live"))
    }
}