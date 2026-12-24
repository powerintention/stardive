import XCTest
@testable import AgentLoop

final class LocalCommandTests: XCTestCase {
    func testStopCommands() {
        for utterance in ["stop", "Stop.", "STOP!", "cancel", "Cancel that", "never mind", "Nevermind.", "stop it", "Okay, stop please", "stop stop stop"] {
            XCTAssertEqual(LocalCommand(utterance: utterance), .stop, utterance)
        }
    }

    func testNavigationCommands() {
        XCTAssertEqual(LocalCommand(utterance: "Go home."), .home)
        XCTAssertEqual(LocalCommand(utterance: "home"), .home)
        XCTAssertEqual(LocalCommand(utterance: "Please go home now"), .home)
        XCTAssertEqual(LocalCommand(utterance: "Scroll down."), .scrollDown)
        XCTAssertEqual(LocalCommand(utterance: "scroll up, please"), .scrollUp)
    }

    func testACommandInsideALongerInstructionIsNotLocal() {
        for utterance in ["stop the timer", "cancel my alarm for tomorrow", "scroll down and tap Save", "go home and open Maps",
                          "open the Home app", "don't stop", "go back", "back", "please", ""] {
            XCTAssertNil(LocalCommand(utterance: utterance), utterance)
        }
    }
}

extension LocalCommandTests {
    func testFrenchAndSpanishCommands() {
        for utterance in ["Arrête", "arrête-toi !", "Arrêtez", "Annule", "euh, annule stp", "S’il te plaît, arrête"] {
            XCTAssertEqual(LocalCommand(utterance: utterance), .stop, utterance)
        }
        for utterance in ["Para", "¡Para!", "Detente", "Cancela", "Por favor, cancela"] {
            XCTAssertEqual(LocalCommand(utterance: utterance), .stop, utterance)
        }
        XCTAssertEqual(LocalCommand(utterance: "Accueil"), .home)
        XCTAssertEqual(LocalCommand(utterance: "Écran d’accueil"), .home)
        XCTAssertEqual(LocalCommand(utterance: "Inicio"), .home)
        XCTAssertEqual(LocalCommand(utterance: "Descends"), .scrollDown)
        XCTAssertEqual(LocalCommand(utterance: "Baja"), .scrollDown)
        XCTAssertEqual(LocalCommand(utterance: "Monte"), .scrollUp)
        XCTAssertEqual(LocalCommand(utterance: "Sube, por favor"), .scrollUp)
    }

    func testAFrenchOrSpanishCommandInsideALongerInstructionIsNotLocal() {
        for utterance in ["arrête le minuteur", "annule mon alarme de demain", "descends et appuie sur Envoyer", "para el temporizador"] {
            XCTAssertNil(LocalCommand(utterance: utterance), utterance)
        }
    }
}

final class VideoSpeechTests: XCTestCase {
    func testInterruptions() {
        for s in ["Quand", "Tout met des chaussures", "On dit pilote", "Piloter", "Pilote2"] {
            XCTAssertFalse(VideoSpeech.interruptsCountdown(s))
        }
        for s in ["Pilote", "Stop", "Piloto, pausa", "Pilotte", "Pilotes !", "annule"] {
            XCTAssertTrue(VideoSpeech.interruptsCountdown(s))
        }
        XCTAssertEqual(VideoSpeech.command("Piloto, pausa"), "pausa")
    }
    func testFilter() {
        for s in ["Pilote", "Pilote…", "Piloter la vidéo", "On dit pilote pause", "Abonnez-vous", "Quand", "PILOTE2"] {
            XCTAssertNil(VideoSpeech.command(s))
        }
        XCTAssertEqual(VideoSpeech.command("Pilote, tape la lettre K"), "tape la lettre K")
        XCTAssertEqual(VideoSpeech.command("Arrête"), "Arrête")
        XCTAssertEqual(VideoSpeech.command("Pilot : plein écran"), "plein écran")
    }
    func testDelay() {
        XCTAssertEqual(VideoSpeech.delay("Pilote mets en plein écran", normal: 2.5), 0.65)
        XCTAssertEqual(VideoSpeech.delay("Pilote ouvre Safari et recherche", normal: 2.5), 2.5)
        XCTAssertEqual(VideoSpeech.delay("Pilote pause puis envoie", normal: 2.5), 2.5)
        XCTAssertEqual(VideoSpeech.delay("Stop", normal: 2.5), 0.32)
    }
    func testLabels() {
        XCTAssertTrue(VideoSpeech.matches(.expand, label: "Plein écran (f)"))
        XCTAssertFalse(VideoSpeech.matches(.expand, label: "Quitter le plein écran"))
        XCTAssertFalse(VideoSpeech.matches(.skip, label: "Ignorer"))
        XCTAssertFalse(VideoSpeech.matches(.skip, label: "Ignorer et payer"))
        XCTAssertTrue(VideoSpeech.matches(.skip, label: "Skip ad"))
    }
}
