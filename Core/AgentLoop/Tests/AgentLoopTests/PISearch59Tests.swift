import XCTest
import StardiveProtocol
@testable import AgentLoop

final class PISearch59Tests:XCTestCase {
    let a=Screens.screen(app:"notion.id",Screens.column([("Button","Rechercher","")]))
    func testStable(){XCTAssertEqual(PIStableSearch59.action(a,a,now:a.capturedAt),.tap(element:1))}
    func testExpired(){XCTAssertNil(PIStableSearch59.action(a,a,now:a.capturedAt.addingTimeInterval(4)))}
    func testUnrelated(){
        let b=Screens.screen(app:"other",Screens.column([("Button","Rechercher","")]))
        XCTAssertNil(PIStableSearch59.action(b,b,now:b.capturedAt))
    }
    func testDuplicate(){
        let b=Screens.screen(app:"notion.id",Screens.column([("Button","Rechercher",""),("Button","Rechercher","")]))
        XCTAssertNil(PIStableSearch59.action(b,b,now:b.capturedAt))
    }
    func testMoved(){
        let b=Screens.screen(app:"notion.id",Screens.column([("Button","Back",""),("Button","Rechercher","")]))
        XCTAssertNil(PIStableSearch59.action(a,b,now:b.capturedAt))
    }
    func testBlockedControl(){
        let b=Screens.screen(app:"notion.id",Screens.column([("Button","Rechercher","sendButton")]))
        XCTAssertNil(PIStableSearch59.action(b,b,now:b.capturedAt))
    }
}
