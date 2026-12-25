import XCTest
import AgentLoop
final class ACTCrossTests:XCTestCase {
    func testNotionBoundaries() throws {
        func t(_ iso:String) throws -> ACTMoment {
            ACTMoment(try XCTUnwrap(ISO8601DateFormatter().date(from:iso+"T11:00:00Z")))
        }
        let sunday=try t("2026-08-30")
        XCTAssertEqual(sunday.weekday,7)
        XCTAssertEqual(sunday.range,"24/08 – 30/08")
        XCTAssertEqual(sunday.ms,8)
        XCTAssertNil(try t("2026-08-31").ms)
        XCTAssertNil(try t("2026-09-06").ms)
        XCTAssertEqual(try t("2026-09-07").ms,1)
        XCTAssertEqual(try t("2026-03-01").range,"23/02 – 01/03")
    }
    func testIndependentCalculations() throws {
        var c=Calendar(identifier:.gregorian)
        c.timeZone=try XCTUnwrap(TimeZone(identifier:"Europe/Paris"))
        let start=try XCTUnwrap(c.date(from:DateComponents(year:2000,month:1,day:1,hour:12)))
        for i in 0..<14610 {
            let t=ACTMoment(try XCTUnwrap(c.date(byAdding:.day,value:i,to:start)))
            if !t.concordant { XCTFail(t.label); return }
        }
    }
}