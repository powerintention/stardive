import XCTest
import StardiveProtocol
@testable import AgentLoop

final class PIAdVoiceTests: XCTestCase {
    func testWakeAndNativeRouting() {
        for phrase in ["ignore les publicités", "passe la pub", "ignore la publicité", "ignore les pubs", "passe les annonces", "ignore les publicités sur YouTube"] {
            var window = PilotWindow(seconds: 15)
            XCTAssertEqual(window.receive("Pilote, " + phrase, now: 1), .command(phrase))
            XCTAssertEqual(VideoSpeech.playback(phrase), .skip)
            XCTAssertFalse(window.needsModel(phrase))
        }
        for phrase in ["ne passe pas la pub", "ignore", "passe la pub puis achète"] {
            XCTAssertNil(VideoSpeech.playback(phrase))
        }
    }

    func testExplicitSingleAdControlOnly() {
        func frame(_ names: [String], _ app: String = "com.google.ios.youtube") -> Observation {
            let controls = names.enumerated().map { i, label in
                ScreenElement(index: i+1, kind:"Button", label:label, x:30, y:50, width:100, height:50)
            }
            return Observation(jpeg:nil, width:900, height:550, elements:controls, appBundleID:app)
        }
        for label in ["Ignorer les publicités", "Passer la pub", "Ignorer l’annonce", "Skip ads"] {
            let screen = frame([label])
            XCTAssertEqual(VideoSpeech.button("ignore les pubs", on:screen)?.index, 1)
            XCTAssertTrue(VideoSpeech.adReport(screen).contains("unique"))
        }
        for labels in [[String](), ["Ignorer"], ["Ignorer dans 5 s"], ["Skip ad", "Skip ads"], ["En savoir plus"]] {
            XCTAssertNil(VideoSpeech.button("passe la pub", on:frame(labels)))
        }
        XCTAssertNil(VideoSpeech.button("passe la pub", on:frame(["Skip ad"], "com.apple.mobilenotes")))
    }
}
