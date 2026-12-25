import Foundation
import XCTest
@testable import RunnerClient

final class ReadDiagnosticsTests: XCTestCase {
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
