import XCTest
import RunnerClient

final class Launch64Tests:XCTestCase {
    func testObservationAfterAmbiguousResult() {
        for error in [RunnerError.timeout(method:"launch_app",seconds:30), .rpc(code:55,message:"missing"), .unreachable("connection")] {
            XCTAssertTrue(error.mayObserve64)
        }
        XCTAssertEqual(RunnerError.rpc(code:55,message:"app\n missing").summary64,"RPC 55 · app missing")
    }
    func testStopOnRefusal(){
        for error in [RunnerError.phoneLocked,.unauthorized(code:"x",message:"private"),.notPaired,.invalidResponse("private"),.rejected(status:403,code:"x",message:"private")] {
            XCTAssertFalse(error.mayObserve64)
            XCTAssertFalse(error.summary64.contains("private"))
        }
    }
}
