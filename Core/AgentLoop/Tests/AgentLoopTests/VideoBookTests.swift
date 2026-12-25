import XCTest
@testable import AgentLoop

final class VideoBookTests: XCTestCase {
    let safari = VideoBook.apps[0]
    func testInitialIdentityAndRestart() throws {
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = VideoStore(defaults: defaults)
        let first = try store.update { _ in }
        let id = first.rules[0].id
        try store.update { b in
            let i = try XCTUnwrap(b.rules.firstIndex { $0.id == id })
            b.rules[i].enabled = true
        }
        let after = try VideoStore(defaults: defaults).update { _ in }
        XCTAssertEqual(after.match("agrandis", app: safari)?.id, id)
    }
    func testNavigationAndDataset() throws {
        var b = VideoBook()
        let app = VideoBook.apps[2]
        try b.teach("Quand je dis suite je veux descendre", app: app)
        XCTAssertThrowsError(try b.add("cinéma", app: app, steps: ["pause"]))
        XCTAssertThrowsError(try b.add("payer", app: safari, steps: ["envoyer"]))
        XCTAssertThrowsError(try b.add("double", app: safari, steps: ["pause","remonter"]))
        b.rules[0].enabled = true
        XCTAssertNil(b.match("suite", app: safari))
        XCTAssertTrue(try b.dataset().isEmpty)
        for _ in 0..<2 {
            b.record(b.rules[0].id, sent: true)
            b.rate(b.events[0].id, success: true)
        }
        let data = try b.dataset()
        XCTAssertEqual(String(decoding: data, as: UTF8.self).split(separator: "\n").count, 1)
        let pair = try JSONDecoder().decode([String:[[String:String]]].self, from: data)
        XCTAssertEqual(pair["messages"]?.last?["content"], #"{"steps":["descendre"]}"#)
        var other = VideoBook()
        try other.merge(JSONEncoder().encode(b))
        XCTAssertTrue(try other.dataset().isEmpty)
        b.record(b.rules[0].id, sent: true)
        b.rate(b.events[0].id, success: false)
        b.rules[0].enabled = true
        XCTAssertTrue(try b.dataset().isEmpty)
    }
    func testLesson() throws {
        var b = VideoBook()
        try b.teach("Quand je dis cinéma, je veux pause puis plein écran", app: safari)
        XCTAssertNil(b.match("cinéma", app: safari))
        b.rules[0].enabled = true
        XCTAssertEqual(b.match("Cinéma !", app: safari)?.steps, ["pause", "plein écran"])
        XCTAssertNil(b.match("cinéma", app: VideoBook.apps[1]))
        XCTAssertNil(b.match("cinéma puis payer", app: safari))
        XCTAssertThrowsError(try b.teach("quand je dis vite je veux acheter", app: safari))
        XCTAssertThrowsError(try b.add("arrête", app: safari, steps: ["pause"]))
    }
    func testFeedback() throws {
        var b = VideoBook.seeds()
        b.rules[0].enabled = true
        b.record(b.rules[0].id, sent: true)
        XCTAssertNil(b.rules[0].score)
        b.rate(b.events[0].id, success: true)
        b.rate(b.events[0].id, success: false)
        XCTAssertEqual(b.rules[0].score, 100)
        b.record(b.rules[0].id, sent: true)
        b.rate(b.events[0].id, success: false)
        XCTAssertFalse(b.rules[0].enabled)
        XCTAssertEqual(b.rules[0].score, 50)
        for _ in 0...105 { b.record(b.rules[0].id, sent: false) }
        XCTAssertEqual(b.events.count, 100)
        b.remove(b.rules[0].id)
        XCTAssertTrue(b.events.isEmpty)
    }
    func testImport() throws {
        var b = VideoBook.seeds()
        b.rules[0].enabled = true
        b.rules[0].wins = 77
        var c = VideoBook()
        let data = try JSONEncoder().encode(b)
        try c.merge(data)
        try c.merge(data)
        XCTAssertEqual(c.rules.count, 8)
        XCTAssertFalse(c.rules[0].enabled)
        XCTAssertNil(c.rules[0].score)
        b.rules[7].steps = ["envoyer"]
        var d = VideoBook()
        XCTAssertThrowsError(try d.merge(JSONEncoder().encode(b)))
        XCTAssertTrue(d.rules.isEmpty)
    }
}

extension VideoBookTests {
    func testScopedFrenchVariants() throws {
        var book = VideoBook.seeds()
        let index = try XCTUnwrap(book.rules.firstIndex { $0.app == safari && $0.phrase == "agrandis" })
        for word in ["agrandi", "agrandit"] {
            XCTAssertNil(book.match(word, app: safari))
        }
        book.rules[index].enabled = true
        for word in ["agrandi", "agrandit", "agrandis"] {
            XCTAssertEqual(book.match(word, app: safari)?.id, book.rules[index].id)
            XCTAssertNil(book.match(word, app: VideoBook.apps[1]))
        }
        for phrase in ["agrandi la vidéo", "agrandit l’écran", "agrandis l'écran"] {
            XCTAssertEqual(VideoSpeech.playback(phrase), .expand)
        }
        XCTAssertNil(VideoSpeech.playback("ne pas agrandir l'écran"))
        XCTAssertNil(VideoSpeech.playback("agrandi la vidéo puis envoie"))
        XCTAssertTrue(VideoSpeech.matches(.pause, label: "Pause (k)"))
    }
}
