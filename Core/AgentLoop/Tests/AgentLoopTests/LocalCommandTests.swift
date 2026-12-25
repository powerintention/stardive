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

extension VideoSpeechTests {
    func testPersonalEndpointAndPrefix() {
        let phrases: Set<String> = ["agrandis", "agrandis moi ca", "cinema"]
        XCTAssertEqual(VideoSpeech.delay("Pilote, agrandis-moi ça !", normal: 2.5, active: phrases), 0.65)
        XCTAssertEqual(VideoSpeech.delay("Pilote, cinéma", normal: 2.5, active: phrases), 0.65)
        for text in ["Pilote agrandis", "Pilote agrandis moi", "cinéma", "Pilote cinéma puis cherche"] {
            XCTAssertEqual(VideoSpeech.delay(text, normal: 2.5, active: phrases), 2.5, text)
        }
        XCTAssertEqual(VideoSpeech.delay("Pilote cinéma", normal: 2.5), 2.5)
        XCTAssertEqual(VideoSpeech.delay("Stop", normal: 2.5, active: ["stop ici"]), 0.32)
    }

    func testShortPlaybackVariants() {
        for text in ["Mets-moi le clip en grand", "Agrandis le clip", "Passe en plein écran", "Pantalla completa", "Full screen"] {
            XCTAssertEqual(VideoSpeech.playback(text), .expand, text)
        }
        XCTAssertEqual(VideoSpeech.playback("Zappe la pub"), .skip)
        XCTAssertEqual(VideoSpeech.playback("Mets le clip en pause"), .pause)
        for text in ["Ne passe pas la pub", "Quitte le plein écran", "Pause puis envoie", "Ignorer", "Tout met des chaussures"] {
            XCTAssertNil(VideoSpeech.playback(text), text)
        }
    }

    func testButtonTypographyAndWrongTargets() {
        for label in ["Passer l'annonce", "Passer l’annonce", "Ignorer   l’annonce", "Saltar anuncio"] {
            XCTAssertTrue(VideoSpeech.matches(.skip, label: label), label)
        }
        XCTAssertTrue(VideoSpeech.matches(.expand, label: "Plein-écran (F)"))
        for label in ["Ignorer", "Skip payment", "Skip ad in 5", "Quitter le plein écran", "Pause et acheter"] {
            for intent in [VideoSpeech.Media.expand, .pause, .skip] {
                XCTAssertFalse(VideoSpeech.matches(intent, label: label), label)
            }
        }
    }

    func testNewAliasesRemainAvailableForPersonalRules() throws {
        var b = VideoBook()
        try b.add("grand écran", app: VideoBook.apps[0], steps: ["pause"])
        b.rules[0].enabled = true
        XCTAssertEqual(b.match("grand écran", app: VideoBook.apps[0])?.steps, ["pause"])
        XCTAssertNil(b.match("grand écran", app: VideoBook.apps[1]))
    }
}

final class PISpeechPolicyTests: XCTestCase {
    func testNeverFallBackWhenStrict() {
        XCTAssertNil(PISpeechPolicy.onDevice(strict: true, supported: false))
        XCTAssertEqual(PISpeechPolicy.onDevice(strict: true, supported: true), true)
        XCTAssertEqual(PISpeechPolicy.onDevice(strict: false, supported: false), false)
        XCTAssertEqual(PISpeechPolicy.onDevice(strict: false, supported: true), true)
    }

    func testBoundedLocalHints() {
        let terms = (0..<120).map { "mot " + String($0) }
        let hints = PISpeechPolicy.hints(active: ["cinema", String(repeating: "a", count: 41)], vocabulary: terms)
        XCTAssertEqual(hints.first, "Pilote")
        XCTAssertEqual(hints.count, 100)
        XCTAssertEqual(hints[3], "cinema")
        XCTAssertEqual(hints[4], "mot 0")
    }
}

final class PilotWindowTests: XCTestCase {
    func testDefaultAndInvalidSettings() {
        for delay in [0, -1, 9999] {
            var w = PilotWindow(seconds: delay)
            XCTAssertEqual(w.receive("Pilote", now: 1), .ignored)
            XCTAssertEqual(w.receive("Pilote, pause", now: 2), .command("pause"))
            XCTAssertEqual(w.receive("remonte", now: 3), .ignored)
        }
    }

    func testWakeRenewAndExpire() {
        var w = PilotWindow(seconds: 15, aliases: ["cinema"])
        XCTAssertEqual(w.receive("pause", now: 1), .ignored)
        XCTAssertEqual(w.receive("Pilote !", now: 2), .wake)
        XCTAssertEqual(w.receive("descends", now: 16), .command("descends"))
        XCTAssertEqual(w.receive("cinéma", now: 30), .command("cinéma"))
        XCTAssertEqual(w.receive("abonnez-vous", now: 44), .ignored)
        XCTAssertEqual(w.receive("remonte", now: 45), .ignored)
        XCTAssertEqual(w.receive("Pilote, plein écran", now: 46), .command("plein écran"))
        XCTAssertEqual(w.receive("Play", now: 47), .command("Play"))
        XCTAssertEqual(w.receive("en veille", now: 48), .sleep)
        XCTAssertEqual(w.receive("pause", now: 49), .ignored)
    }

    func testStopResetAndNoise() {
        var w = PilotWindow(seconds: 30)
        XCTAssertEqual(w.receive("Pilote", now: 1), .wake)
        XCTAssertEqual(w.receive("Pilote fais autre chose", now: 10), .command("fais autre chose"))
        XCTAssertEqual(w.receive("pause puis envoie", now: 20), .ignored)
        XCTAssertEqual(w.deadline, 31)
        XCTAssertEqual(w.receive("Stop", now: 24), .command("Stop"))
        XCTAssertEqual(w.receive("pause", now: 25), .ignored)
        _ = w.receive("Pilote", now: 26)
        w.reset()
        XCTAssertEqual(w.receive("descends", now: 27), .ignored)
    }

    func testResumeOnlyOnPlayButton() {
        XCTAssertEqual(VideoSpeech.playback("reprends la lecture"), .resume)
        XCTAssertTrue(VideoSpeech.matches(.resume, label: "Lecture (k)"))
        XCTAssertFalse(VideoSpeech.matches(.resume, label: "Play next"))
        XCTAssertFalse(VideoSpeech.matches(.resume, label: "Pause"))
    }
}

extension PilotWindowTests {
    func testFlexibleOnlyWhenRequested() {
        var strict = PilotWindow(seconds: 15)
        var flexible = PilotWindow(seconds: 15, flexible: true)
        XCTAssertEqual(strict.receive("Pilote, un peu plus bas", now: 1), .command("un peu plus bas"))
        XCTAssertEqual(flexible.receive("Pilote, un peu plus bas", now: 1), .command("descends"))
        XCTAssertEqual(flexible.receive("mets ça en pause", now: 3), .command("pause"))
        XCTAssertEqual(flexible.receive("ne relance pas la vidéo", now: 4), .ignored)
        XCTAssertEqual(flexible.receive("continue", now: 20), .ignored)
    }
}

extension LocalCommandTests {
    func testPersonalInterpreter() {
        XCTAssertTrue(PIIntent.valid(PIIntent.examples))
        XCTAssertFalse(PIIntent.valid("delete=efface"))
        XCTAssertFalse(PIIntent.eligible("ne lance pas"))
        XCTAssertFalse(PilotWindow().needsModel("pause"))
        XCTAssertFalse(PilotWindow(aliases: ["cinema"]).needsModel("cinema"))
        XCTAssertEqual(PIIntent.resolve(PIIntent.scores("montre la suite", examples: PIIntent.examples), threshold: 60), "descends")
        XCTAssertEqual(PIIntent.resolve(["up":0.60],threshold:60),"remonte")
        XCTAssertNil(PIIntent.resolve(["up":0.59],threshold:60))
        XCTAssertNil(PIIntent.resolve(["up":0.7,"down":0.7],threshold:60))
        XCTAssertNil(PIIntent.resolve(["unknown":0.9],threshold:60))
    }
}
