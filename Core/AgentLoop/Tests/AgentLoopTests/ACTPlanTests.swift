import XCTest
import AgentLoop
final class ACTPlanTests:XCTestCase {
    func testImportNeverGrantsAuthority() throws {
        var r=ACTRule(); r.title="HOME"; r.permission=2
        let plan=ACTPlan(bh:4,rule:r)
        XCTAssertEqual(plan.rule.permission,0)
        let data=try plan.data()
        let input=String(decoding:data,as:UTF8.self).replacingOccurrences(of:"\"permission\" : 0",with:"\"permission\" : 2")
        let p=try ACTPlan.preview(Data(input.utf8))
        XCTAssertEqual(p.rule.permission,0)
        XCTAssertEqual(p.rule.title,"HOME")
    }
    func testInvalidPlans() throws {
        var r=ACTRule(); r.title="test"
        XCTAssertThrowsError(try ACTPlan.preview(ACTPlan(bh:9,rule:r).data()))
        r.link="file:///Documents"
        XCTAssertThrowsError(try ACTPlan.preview(ACTPlan(bh:2,rule:r).data()))
        XCTAssertThrowsError(try ACTPlan.preview(Data(repeating:0,count:16385)))
    }
}