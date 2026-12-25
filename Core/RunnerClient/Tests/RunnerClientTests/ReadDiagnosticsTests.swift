import Foundation
import XCTest
@testable import RunnerClient

final class ReadDiagnosticsTests: XCTestCase {
    func testDelayedWake() {
        for t in [5.0, 7, 9.5, 19.99] { XCTAssertNil(RunnerClient.trialBlock(elapsed:t, available:true)) }
    }

    func testExpiredOrBusy() {
        for t in [4.0, 20, 50, Double.nan] { XCTAssertNotNil(RunnerClient.trialBlock(elapsed:t, available:true)) }
        XCTAssertTrue(RunnerClient.trialBlock(elapsed:5, available:false)?.contains("Talk") == true)
    }

    func testIPadWindowMismatch() {
        let detail = RunnerClient.sizeConflict(744, 1133, 727, 1133)
        let message = RunnerClient.diagnosticError(RunnerError.invalidResponse(detail))
        XCTAssertTrue(message.contains("744.0×1133.0"))
        XCTAssertTrue(message.contains("727.0×1133.0"))
    }

    func testSizeConflictIncludesBothSizes() {
        let detail = RunnerClient.sizeConflict(1024, 768, 512, 768)
        let message = RunnerClient.diagnosticError(RunnerError.invalidResponse(detail))
        XCTAssertTrue(message.contains("1024.0×768.0"))
        XCTAssertTrue(message.contains("512.0×768.0"))
    }

    func testPrivateDetailsStayOutOfReport() {
        for error in [RunnerError.rpc(code: -1, message: "private"),
                      .invalidResponse("private"), .unreachable("private"),
                      .unauthorized(code: "private", message: "private")] {
            XCTAssertFalse(RunnerClient.diagnosticError(error).contains("private"))
        }
    }

    func testBadImageData() {
        for input in ["", "***", "YQ==", "/9g="] {
            XCTAssertThrowsError(try RunnerClient.inspectJPEG(input))
        }
    }

    func testTimeoutIncludesMethod() {
        let message = RunnerClient.diagnosticError(RunnerError.timeout(method: "page_source", seconds: 30))
        XCTAssertTrue(message.contains("page_source"))
        XCTAssertTrue(message.contains("30"))
    }
}
