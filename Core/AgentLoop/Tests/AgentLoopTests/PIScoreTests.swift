import XCTest
@testable import AgentLoop

final class PIScoreTests: XCTestCase {
    let b = PIBrief(path:["HOME","Budget"],target:"sorties")
    func receipt() -> PIReceipt {
        let d = ISO8601DateFormatter().date(from:"2026-12-25T10:00:00Z")!
        return PIReceipt(b,date:d,seen:true,gestures:0,calls:0,engine:"Local",host:"safari")
    }
    func testThreshold() {
        let r = receipt()
        XCTAssertGreaterThan(r.slot,0)
        var v = (0..<8).map { _ in PIVote(receipt(),true) }
        XCTAssertTrue(PIScore(v,brief:b,slot:r.slot,host:"safari").ready)
        XCTAssertFalse(PIScore(v,brief:b,slot:r.slot,host:"notes").ready)
        XCTAssertFalse(PIScore(v,brief:b,slot:0,host:"safari").ready)
        v.append(PIVote(r,false))
        XCTAssertFalse(PIScore(v,brief:b,slot:r.slot,host:"safari").ready)
    }
    func testMVP() {
        var votes = [PIVote(receipt(),false),PIVote(receipt(),true)]
        let slot = receipt().slot
        XCTAssertFalse(PIScore(votes,brief:b,slot:slot,host:"safari").ready)
        votes.append(PIVote(receipt(),true))
        let score = PIScore(votes,brief:b,slot:slot,host:"safari")
        XCTAssertTrue(score.eligible(60))
        XCTAssertFalse(score.eligible(65))
        XCTAssertFalse(score.eligible(90))
    }
    func testRepeatedReceipt() {
        let r = receipt()
        let v = Array(repeating:PIVote(r,true),count:30)
        XCTAssertEqual(PIScore(v,brief:b,slot:r.slot,host:"safari").count,1)
    }
}
