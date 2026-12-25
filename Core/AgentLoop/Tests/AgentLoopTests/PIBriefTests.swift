import XCTest
@testable import AgentLoop

final class PIBriefTests:XCTestCase {
    func testRoundTrip() throws {
        let b = PIBrief(path:["PILOES","HOME","Budget"],target:"sorties")
        let data = try JSONEncoder().encode(b)
        XCTAssertEqual(PIBrief.parse(data),b)
        let r = PIReceipt(b,date:Date(),seen:true,gestures:2,calls:2,engine:"GGUF")
        let result = try JSONEncoder().encode(r)
        XCTAssertEqual(try JSONDecoder().decode(PIReceipt.self,from:result).mission,b)
        XCTAssertNil(PIBrief.parse(result))
    }
    func testRefusePermissions() throws {
        let b = PIBrief(path:["PILOES"],target:"Budget")
        var data = try XCTUnwrap(JSONSerialization.jsonObject(with:JSONEncoder().encode(b)) as? [String:Any])
        data["permissions"] = true
        XCTAssertNil(PIBrief.parse(try JSONSerialization.data(withJSONObject:data)))
        XCTAssertFalse(PIBrief(path:[],target:"budget").valid)
        XCTAssertNil(PIBrief.parse(Data(repeating:32,count:16385)))
    }
}
