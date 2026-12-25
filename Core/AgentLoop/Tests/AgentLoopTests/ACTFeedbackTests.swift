import XCTest
import AgentLoop
final class ACTFeedbackTests:XCTestCase {
    func testFeedbackIsBoundToRule() {
        var rule=ACTRule(); rule.permission=2; rule.title="FMW"
        let attempt=ACTAttempt(slot:4,rule:rule,key:"x")
        XCTAssertEqual(attempt.revised(rule,success:true),rule)
        XCTAssertEqual(attempt.revised(rule,success:false).permission,0)
        rule.title="HOME"
        XCTAssertEqual(attempt.revised(rule,success:false),rule)
    }
    func testEightWeeks2026() throws {
        var c=Calendar(identifier:.gregorian)
        c.timeZone=try XCTUnwrap(TimeZone(identifier:"Europe/Paris"))
        let jan=try XCTUnwrap(c.date(from:DateComponents(year:2026,month:1,day:1,hour:12)))
        var counts=[String:Int]()
        for i in 0..<365 {
            let t=ACTMoment(try XCTUnwrap(c.date(byAdding:.day,value:i,to:jan)))
            if let ms=t.ms { counts["\(t.cycle)-\(ms)",default:0]+=1 }
        }
        XCTAssertEqual(counts.count,48)
        XCTAssertTrue(counts.values.allSatisfy{$0==7})
    }
}