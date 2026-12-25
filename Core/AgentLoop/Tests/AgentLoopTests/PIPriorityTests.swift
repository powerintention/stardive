import XCTest
import AgentLoop
final class PIPriorityTests: XCTestCase {
    let rules = "expand=mon cinéma\nplay=vas y"
    func testPriority() {
        let match = PIIntent.priority("Mon cinéma",examples:rules,enabled:true)
        XCTAssertEqual(PIIntent.resolve(match ?? [:],threshold:100),"plein écran")
    }
    func testNoGuess() {
        XCTAssertNil(PIIntent.priority("mon cinéma",examples:rules,enabled:false))
        XCTAssertNil(PIIntent.priority("cinéma",examples:rules,enabled:true))
        XCTAssertNil(PIIntent.priority("pas maintenant",examples:"play=pas maintenant",enabled:true))
    }
    func testCollision() throws {
        let matches = try XCTUnwrap(PIIntent.priority("mon cinéma",examples:rules+"\npause=mon cinéma",enabled:true))
        XCTAssertNil(PIIntent.resolve(matches,threshold:60))
    }
}
