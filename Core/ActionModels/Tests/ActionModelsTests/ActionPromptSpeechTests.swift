import XCTest
@testable import ActionModels

final class ActionPromptSpeechTests: XCTestCase {
    func testPromptTellsTheModelToInterpretSpeechRecognitionErrors() {
        for prompt in [ActionPrompt.system(), ActionPrompt.system(coordinates: .normalized1000)] {
            XCTAssertTrue(prompt.contains("live speech recognition"))
            XCTAssertTrue(prompt.contains("French or Spanish"))
            XCTAssertTrue(prompt.contains("\"Coma Céleste\" or \"compas céleste\""))
            XCTAssertTrue(prompt.contains("\"Kompa Céleste\""))
            XCTAssertTrue(prompt.contains("Do not fail on a literal mismatch"))
            XCTAssertTrue(prompt.contains("by sound and meaning"))
            XCTAssertTrue(prompt.contains("read them together as one instruction"))
        }
    }
}
