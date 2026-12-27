import XCTest
import AgentLoop
final class PIMap66Tests:XCTestCase {
    func testTitle(){XCTAssertTrue(PIMap66.title("Note actuelle 12",chat:false))}
    func testNeighbor(){XCTAssertFalse(PIMap66.title("Note actuelle 120",chat:true))}
    func testAlias(){XCTAssertTrue(PIMap66.title("Noe Actuelle 12",chat:true));XCTAssertFalse(PIMap66.title("Noe Actuelle 12",chat:false))}
    func testAmbiguity(){XCTAssertNil(PIMap66.unique(["a","b"]));XCTAssertNil(PIMap66.unique([]));XCTAssertEqual(PIMap66.unique(["a","a"]),"a")}
    func testOrder(){XCTAssertEqual(PIMap66.route("releve 12"),[PIMap66.notes,PIMap66.chat]);XCTAssertEqual(PIMap66.route("annule releve 12"),[])}
    func testKinds(){XCTAssertEqual(PIMap66.map(["Button","Text","Button"]),"Button × 2 · Text × 1")}
}