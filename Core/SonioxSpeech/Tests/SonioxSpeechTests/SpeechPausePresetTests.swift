import Foundation
import XCTest
@testable import SonioxSpeech

final class SpeechPausePresetTests: XCTestCase {
    private func freshDefaults() throws -> UserDefaults {
        let name = "SpeechPausePresetTests-" + UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    func testDefaultIsComfortAtTwoAndAHalfSeconds() throws {
        XCTAssertEqual(SpeechPausePreset.defaultPreset, .comfort)
        XCTAssertEqual(SpeechPausePreset.saved(in: try freshDefaults()), .comfort)
        XCTAssertEqual(SpeechPausePreset.saved(in: try freshDefaults()).seconds, 2.5)
    }

    func testPresetValues() {
        XCTAssertEqual(SpeechPausePreset.allCases, [.normal, .comfort, .long])
        XCTAssertEqual(SpeechPausePreset.normal.seconds, 1.2)
        XCTAssertEqual(SpeechPausePreset.comfort.seconds, 2.5)
        XCTAssertEqual(SpeechPausePreset.long.seconds, 4.0)
        XCTAssertEqual(SpeechPausePreset.normal.quietFrames, 60)
        XCTAssertEqual(SpeechPausePreset.comfort.quietFrames, 125)
        XCTAssertEqual(SpeechPausePreset.long.quietFrames, 200)
        XCTAssertEqual(SpeechPausePreset.defaultsKey, "endOfSpeechPause")
    }

    func testChoiceIsPersistedAndInvalidValueFallsBackToComfort() throws {
        let defaults = try freshDefaults()
        SpeechPausePreset.long.save(in: defaults)
        XCTAssertEqual(defaults.string(forKey: "endOfSpeechPause"), "long")
        XCTAssertEqual(SpeechPausePreset.saved(in: defaults), .long)
        SpeechPausePreset.normal.save(in: defaults)
        XCTAssertEqual(SpeechPausePreset.saved(in: defaults), .normal)
        defaults.set("unknown", forKey: "endOfSpeechPause")
        XCTAssertEqual(SpeechPausePreset.saved(in: defaults), .comfort)
    }

    func testLongerPauseWidensTheCorrectionWindow() {
        XCTAssertEqual(SpeechPausePreset.normal.correctionWindow, 5.2)
        XCTAssertEqual(SpeechPausePreset.comfort.correctionWindow, 6.5)
        XCTAssertEqual(SpeechPausePreset.long.correctionWindow, 8.0)
        for preset in SpeechPausePreset.allCases {
            XCTAssertGreaterThan(preset.correctionWindow, preset.seconds)
        }
    }

    func testSonioxEndpointingWaitsLongerForLongerPauses() {
        XCTAssertEqual(SpeechPausePreset.comfort.sonioxEndpoint.maxDelay, .milliseconds(2500))
        XCTAssertEqual(SpeechPausePreset.long.sonioxEndpoint.maxDelay, .milliseconds(3000))
        XCTAssertLessThan(SpeechPausePreset.comfort.sonioxEndpoint.sensitivity, 0)
        for preset in SpeechPausePreset.allCases {
            guard let fallback = preset.sonioxEndpoint.fallbackDelay else { return XCTFail("fallback off") }
            XCTAssertGreaterThan(fallback, preset.sonioxEndpoint.maxDelay)
        }
    }

    func testRecordedCommandsSurviveAPauseShorterThanThePreset() throws {
        let silence = Data(repeating: 0, count: 32_000)  // 1 s
        let speech = audio(6_400)
        // One second of silence inside a sentence: the old 0.5 s threshold split it, 2.5 s does not.
        var old = CommandAudio()
        XCTAssertEqual(try old.append(speech + silence + speech + silence + silence).count, 2)
        var comfort = CommandAudio(endAfterSilence: SpeechPausePreset.comfort.seconds)
        XCTAssertEqual(try comfort.append(speech + silence + speech + silence + silence + silence).count, 1)
        var normal = CommandAudio(endAfterSilence: SpeechPausePreset.normal.seconds)
        XCTAssertEqual(try normal.append(speech + silence + speech + silence + silence).count, 1)
        // The command was already delivered once; trailing silence adds nothing.
        XCTAssertEqual(try normal.append(silence).count, 0)
    }

    func testPILOESVocabularyIsComplete() {
        let required = [
            "PILOES", "PCC", "FMW", "RING", "BROCH", "INTER", "Malt", "FarMa", "FloWork", "FolloWork",
            "FaM", "GrokBot", "OpenRouter", "Notion", "Shazam", "WhatsApp", "YouTube", "Safari", "Réglages",
        ]
        for word in required {
            XCTAssertTrue(SpeechVocabulary.contextualStrings.contains(word), "missing \(word)")
        }
        XCTAssertEqual(Set(SpeechVocabulary.contextualStrings).count, SpeechVocabulary.contextualStrings.count)
    }
}
