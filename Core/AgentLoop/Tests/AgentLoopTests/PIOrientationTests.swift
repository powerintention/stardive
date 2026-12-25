import XCTest
import StardiveProtocol
@testable import AgentLoop

final class PIOrientationTests: XCTestCase {
    func testScrollDirections() async {
        let cases: [(Int,Action,Action)] = [(0,.swipe(.up),.swipe(.down)), (1,.swipe(.left),.swipe(.right)), (2,.swipe(.right),.swipe(.left))]
        for (rotation,down,up) in cases {
            for (phrase,action) in [("descends",down),("remonte",up)] {
                let h = Harness(screen: Screens.calculator) { $0.piRotation = rotation }
                await h.say(phrase)
                await h.backToListening()
                XCTAssertEqual(h.phone.performed.values,[action])
                XCTAssertEqual(h.model.requests.count,0)
            }
        }
    }
}
