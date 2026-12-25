import XCTest
import AgentLoop
final class ACTGatesTests:XCTestCase {
    func testAllGateStates() {
        for mask in 0..<8 {
            let g=ACTGates(paused:mask & 4 != 0,timer:mask & 1 != 0,links:mask & 2 != 0)
            var r=ACTRule()
            XCTAssertEqual(g.restriction(r)==nil,mask==1 || mask==3)
            r.link="https://example.org"
            XCTAssertEqual(g.restriction(r)==nil,mask==2 || mask==3)
        }
    }
    func testPausePhrase() {
        XCTAssertTrue(ACTGates.pauseCommand("Pause ACT !"))
        XCTAssertFalse(ACTGates.pauseCommand("pause"))
        XCTAssertFalse(ACTGates.pauseCommand("ne suspends pas ACT"))
    }
}