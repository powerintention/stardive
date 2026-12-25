import XCTest
import AgentLoop
final class ACTPolicyTests:XCTestCase {
    let now = ACTMoment(ISO8601DateFormatter().date(from:"2026-12-25T16:55:00Z")!)
    func testLimits() {
        var rule = ACTRule()
        rule.title="Lecture"
        XCTAssertNotNil(rule.blocked(at:now,battery:80,used:false))
        rule.permission=2
        XCTAssertNil(rule.blocked(at:now,battery:20,used:false))
        XCTAssertNotNil(rule.blocked(at:now,battery:19,used:false))
        XCTAssertNotNil(rule.blocked(at:now,battery:90,used:true))
        rule.minutes=6
        XCTAssertNotNil(rule.blocked(at:now,battery:90,used:false))
    }
    func testLinks() {
        var r=ACTRule()
        for v in ["file:///etc", "javascript:test", "https://a@b.test", "http://example.org"] {
            r.link=v; XCTAssertNil(r.destination)
        }
        r.link="https://example.org/#home"; XCTAssertNotNil(r.destination)
    }
}