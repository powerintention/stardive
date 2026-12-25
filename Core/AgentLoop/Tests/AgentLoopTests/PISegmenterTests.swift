import XCTest
import AgentLoop
final class PISegmenterTests: XCTestCase {
    let quiet = [Int16](repeating:0,count:1600)
    let word = [Int16](repeating:800,count:3200)
    func testShortPauseAndNextCommand() {
        var s = PISegmenter(pauseMS:400,rms:400)
        for _ in 0..<2 {
            XCTAssertNil(s.receive(word))
            for _ in 0..<3 { XCTAssertNil(s.receive(quiet)) }
            XCTAssertEqual(s.receive(quiet)?.count,17600)
        }
    }
    func testNoiseAndClickIgnored() {
        var s = PISegmenter(pauseMS:500,rms:400)
        XCTAssertNil(s.receive([Int16](repeating:2000,count:160)))
        for _ in 0..<40 { XCTAssertNil(s.receive(quiet)) }
        XCTAssertNil(s.receive([Int16](repeating:399,count:32000)))
    }
    func testSpeechResetsPause() {
        var s = PISegmenter(pauseMS:300,rms:400)
        XCTAssertNil(s.receive(word)); XCTAssertNil(s.receive(quiet))
        XCTAssertNil(s.receive(word)); XCTAssertNil(s.receive(quiet))
        XCTAssertNil(s.receive(quiet)); XCTAssertNotNil(s.receive(quiet))
    }
    func testLongStreamBound() {
        var s = PISegmenter(pauseMS:700,rms:400)
        for _ in 0..<49 { XCTAssertNil(s.receive(word)) }
        XCTAssertEqual(s.receive(word)?.count,160000)
    }
}
