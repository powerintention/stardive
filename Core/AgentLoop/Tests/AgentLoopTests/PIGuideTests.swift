import XCTest
import StardiveProtocol
@testable import AgentLoop

final class PIGuideTests:XCTestCase {
    func screen(_ name:String,_ size:String = "Plein écran") -> Observation {
        Observation(jpeg:nil,width:900,height:500,elements:[
            ScreenElement(index:1,kind:"Button",label:name,x:50,y:350,width:40,height:40),
            ScreenElement(index:2,kind:"Button",label:size,x:700,y:350,width:40,height:40)
        ],appBundleID:"com.apple.mobilesafari")
    }
    func testClosedPlans() {
        XCTAssertEqual(PIGuide.plan("Affiche les commandes puis passe la pub ensuite lecture et plein écran"),[.reveal,.skip,.start,.expand])
        XCTAssertEqual(PIGuide.plan("descends 6 fois"),Array(repeating:.down,count:6))
        for bad in ["pause puis lecture","ne lance pas la vidéo","lecture puis acheter","descends 7 fois","play puis play"] {
            XCTAssertNil(PIGuide.plan(bad))
        }
    }
    func testStableTarget() {
        let s = screen("Lecture")
        XCTAssertEqual(PIGuide.start.decide(s),.tap(1))
        XCTAssertEqual(PIGuide.pause.decide(s),.satisfied)
        XCTAssertEqual(PIGuide.reveal.decide(screen("Show controls")),.tap(1))
        XCTAssertEqual(PIGuide.reveal.decide(screen("Vidéo")),.missing)
        XCTAssertEqual(PIGuide.start.decide(screen("Lecture","Pause")),.blocked)
        XCTAssertEqual(PIGuide.skip.decide(screen("Ignorer")),.missing)
        XCTAssertEqual(PIGuide.skip.decide(screen("Skip ad")),.tap(1))
        var changed = s
        changed.elements[0] = ScreenElement(index:1,kind:"Button",label:"Lecture",x:60,y:350,width:40,height:40)
        XCTAssertFalse(PIGuide.sameTarget(s.elements[0],changed.elements[0]))
    }
    func testPointer() {
        let p = PIPointer("Appui long sur le lien Documentation")
        var s = screen("Documentation")
        XCTAssertNil(p?.target(s))
        s.elements[0] = ScreenElement(index:1,kind:"Link",label:"Documentation",x:50,y:350,width:70,height:40)
        XCTAssertEqual(p?.target(s)?.index,1)
        s.keyboardVisible = true
        XCTAssertNil(p?.target(s))
        XCTAssertNil(PIPointer("ne clique pas sur le lien Documentation"))
    }
    func testGuidedCinema() async {
        let h = Harness(screen:screen("Lecture")) { $0.videoMode = true; $0.piGuide = true }
        let middle = screen("Pause")
        let goal = screen("Pause","Quitter le plein écran")
        h.phone.react { $0 == .tap(element:1) ? middle : goal }
        await h.say("mode cinéma")
        await h.backToListening()
        XCTAssertEqual(h.phone.performed.values,[.tap(element:1),.tap(element:2)])
        XCTAssertEqual(h.model.requests.count,0)
    }
    func testTwelveTurnsInOneSession() async {
        let start = screen("Lecture"), stop = screen("Pause")
        let h = Harness(screen:start) { $0.videoMode = true; $0.piGuide = true }
        for i in 1...12 {
            let after = i % 2 == 1 ? stop : start
            h.phone.react { _ in after }
            await h.say(i % 2 == 1 ? "play" : "pause")
            await h.backToListening(i)
            XCTAssertEqual(h.phone.performed.values.count,i)
        }
        XCTAssertEqual(h.model.requests.count,0)
    }
    func testRevealThenPlay() async {
        let h = Harness(screen:screen("Show controls")) { $0.videoMode = true; $0.piGuide = true }
        let start = screen("Lecture"), stop = screen("Pause")
        let tally = Log<Action>()
        h.phone.react { action in
            tally.append(action)
            return tally.count == 1 ? start : stop
        }
        await h.say("play")
        await h.backToListening()
        XCTAssertEqual(h.phone.performed.values.count,2)
    }
    func testSixPagesWithProgress() async {
        let h = Harness(screen:screen("Page initiale")) { $0.videoMode = true; $0.piGuide = true }
        let frames = (1...6).map { screen("Page " + String($0)) }
        let tally = Log<Action>()
        h.phone.react { action in
            tally.append(action)
            return frames[min(5,tally.count-1)]
        }
        await h.say("descends six fois")
        await h.backToListening()
        XCTAssertEqual(h.phone.performed.values,Array(repeating:Action.swipe(.up),count:6))
    }
    func testStopOnUnchangedPage() async {
        let h = Harness(screen:screen("Page finale")) { $0.videoMode = true; $0.piGuide = true }
        await h.say("descends six fois")
        await h.backToListening()
        XCTAssertEqual(h.phone.performed.values.count,1)
    }
    func testNoControlDoesNotTapVideo() async {
        let h = Harness(screen:screen("Film")) { $0.videoMode = true; $0.piGuide = true }
        await h.say("play")
        await h.backToListening()
        XCTAssertEqual(h.phone.performed.values.count,0)
    }
    func testNoRepeatedGesture() async {
        let h = Harness(screen:screen("Lecture")) { $0.videoMode = true; $0.piGuide = true }
        await h.say("mode cinéma")
        await h.backToListening()
        XCTAssertEqual(h.phone.performed.values,[.tap(element:1)])
    }

    func testLessons() throws {
        let a=try XCTUnwrap(PILesson("J’aimerais poursuivre la vidéo","play"))
        XCTAssertEqual(a.phrase,PILesson.key("J'aimerais poursuivre la vidéo !"))
        XCTAssertNil(PILesson("ne lance pas","play"))
        XCTAssertNotNil(PILesson("ne lance pas","unknown"))
        XCTAssertNil(PILesson("Pilote play","pause"))
        XCTAssertNil(PILesson("ma lecture","buy"))
        XCTAssertEqual(PILesson.nearby("Peux-tu poursuivre la vidéo",[a]),[a])
        XCTAssertTrue(PILesson.nearby("ouvre le texte",[a]).isEmpty)
        let duplicate=try JSONEncoder().encode([a,a])
        XCTAssertTrue(PILesson.load(String(decoding:duplicate,as:UTF8.self)).isEmpty)
        XCTAssertEqual(PILesson.load(String(decoding:try JSONEncoder().encode([a]),as:UTF8.self)),[a])
    }
    func testActiveWindowGuided() {
        var w=PilotWindow(seconds:10)
        XCTAssertEqual(w.receive("parcours master",now:1),.ignored)
        _=w.receive("Pilote",now:2)
        XCTAssertEqual(w.receive("parcours master",now:4),.command("parcours master"))
        XCTAssertEqual(w.receive("descends six fois",now:5),.command("descends six fois"))
        XCTAssertEqual(w.receive("parcours master",now:20),.ignored)
    }
    func testMasterPath() async {
        let h=Harness(screen:screen("Parcours PI abcd1234 1 sur 2")) { $0.videoMode=true; $0.piGuide=true }
        let second=screen("Parcours PI abcd1234 2 sur 2")
        let done=screen("Parcours PI abcd1234 3 sur 2")
        let tally=Log<Action>()
        h.phone.react { a in tally.append(a);return tally.count==1 ? second : done }
        await h.say("parcours master")
        await h.backToListening()
        XCTAssertEqual(h.phone.performed.values.count,2)
    }
    func testChangedMasterPath() async {
        let h=Harness(screen:screen("Parcours PI abcd1234 1 sur 2")) { $0.videoMode=true; $0.piGuide=true }
        let changed=screen("Parcours PI abcd1235 2 sur 2")
        h.phone.react { _ in changed }
        await h.say("parcours master")
        await h.backToListening()
        XCTAssertEqual(h.phone.performed.values.count,1)
    }
}
