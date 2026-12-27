import XCTest
import StardiveProtocol
@testable import RunnerClient

final class PIStudio69Tests:XCTestCase {
    typealias S=PIStudio69
    typealias F=PIFlow67
    let t=Date(timeIntervalSince1970:100)
    let apps=["alpha":"a","beta":"b","gamma":"c"]
    func page(_ items:[String],width:Double=400)->Observation {
        let elements=items.enumerated().map { i,label in
            ScreenElement(index:i+1,kind:"StaticText",label:label,x:10,y:30+Double(i)*60,width:280,height:45)
        }
        return Observation(jpeg:nil,width:width,height:800,elements:elements,appBundleID:F.safari)
    }
    func testPersistentHeadingDoesNotStarveNewItems() throws {
        var b=F.Book()
        let q="memoire locale"
        b.begin(source:"Safari",goal:q,hours:2,now:t)
        var legacy=Set<String>()
        for i in 0..<480 {
            let frame=page(["Mémoire locale","Mémoire locale · réponse \(i/12)"])
            legacy.insert(try XCTUnwrap(F.candidate(frame,source:"Safari",goal:q)))
            _=b.tick(frame,frame,at:t.addingTimeInterval(Double(i*15)))
            if i==200 {b=try JSONDecoder().decode(F.Book.self,from:JSONEncoder().encode(b))}
        }
        XCTAssertEqual(legacy.count,1)
        XCTAssertEqual(b.scans,480)
        XCTAssertEqual(b.found,41)
        XCTAssertEqual(b.entries.filter{$0.body.contains("réponse")}.count,40)
        XCTAssertEqual(b.repeats,439)
        XCTAssertEqual(b.gaps,0)
    }
    func testUnstableContext() {
        var b=F.Book()
        b.begin(source:"Safari",goal:"memoire locale",hours:2,now:t)
        let a=page(["Mémoire locale"])
        var k=a;k.keyboardVisible=true
        for other in [k,page(["Mémoire locale"],width:420),page(["Mémoire locale volatile"])] {
            XCTAssertFalse(b.tick(a,other,at:t))
        }
        let p=page(["Mémoire locale volatile","Mémoire locale"])
        XCTAssertTrue(b.tick(p,a,at:t))
        XCTAssertEqual(b.entries.first?.body,"Mémoire locale")
    }
    func testFocusRequiresExplicitUnlock(){
        for flag in [JSONValue.bool(true),.string("false"),.bool(false)] {
            let state:[String:JSONValue]=["system":.object(["screen_locked":flag,"foreground_app":.string("a")])]
            XCTAssertEqual(S.focus(state),flag.boolValue==false ? "a":nil)
        }
        XCTAssertNil(S.focus([:]))
        XCTAssertNil(S.focus(["system":.object(["foreground_app":.string("a")])]))
        XCTAssertEqual(S.roles.count,11)
        XCTAssertEqual(S.aims.count,S.roles.count)
    }
    func testEveryRouteOfFiveOrFewer(){
        var inputs=[[String]()]
        var count=0
        for _ in 1...5 {
            var next=[[String]]()
            for path in inputs {
                for app in apps.keys where app != path.last {
                    let route=path+[app]
                    var trace=S.Trace(me:"me",apps:apps,at:t)
                    var i=0
                    for name in route {
                        for _ in 0..<3 {
                            i+=1;trace.receive(apps[name],at:t.addingTimeInterval(Double(i)))
                            XCTAssertNil(trace.draft)
                        }
                    }
                    for _ in 0..<2 {i+=1;trace.receive("me",at:t.addingTimeInterval(Double(i)))}
                    trace.receive(nil,at:t.addingTimeInterval(99))
                    XCTAssertEqual(trace.draft,route)
                    count+=1;next.append(route)
                }
            }
            inputs=next
        }
        XCTAssertEqual(count,93)
    }
    func testTraceRevocationAndExpiry(){
        for id:String? in [nil,"outside",""] {
            var x=S.Trace(me:"me",apps:apps,at:t)
            for value in ["a","a",id,"me","me"] {x.receive(value,at:t)}
            XCTAssertTrue(x.blocked);XCTAssertNil(x.draft)
        }
        for delay:Double in [-1,7] {
            var x=S.Trace(me:"me",apps:apps,at:t)
            x.receive("a",at:t.addingTimeInterval(delay))
            XCTAssertTrue(x.blocked)
        }
        var x=S.Trace(me:"me",apps:apps,at:t)
        for i in 0...90 {x.receive("a",at:t.addingTimeInterval(Double(i)))}
        XCTAssertTrue(x.blocked)
        var y=S.Trace(me:"me",apps:apps,at:t)
        for id in ["a","b","a","b","a","c"] {y.receive(id,at:t);y.receive(id,at:t)}
        XCTAssertTrue(y.blocked)
        var z=S.Trace(me:"me",apps:apps,at:t)
        for id in ["a","com.apple.springboard","a","me","me"] {z.receive(id,at:t)}
        XCTAssertNil(z.draft)
    }
    func testIntentFidelityAndIndexBoundary(){
        let q=String(repeating:"ab ",count:49)+"ne rien envoyer"
        XCTAssertTrue(S.accepts(q))
        let reading=F.Reading(q,version:"1",hours:2,at:t)
        XCTAssertEqual(reading.goal,q)
        var book=F.Book()
        book.begin(source:"Safari",goal:q,hours:2,now:t)
        XCTAssertEqual(book.goal,q)
        XCTAssertFalse(S.accepts(String(repeating:"📱",count:130)+"X"))
        XCTAssertFalse(S.accepts("objectif\u{0}secret"))
        XCTAssertTrue(S.accepts(String(repeating:"ab",count:130)))
        let text=S.combine("aaa\n\nbbb\n\nccc","ddd\n\neee\n\nfff")
        XCTAssertTrue(S.digest(text).contains("fff"))
        XCTAssertEqual(S.combine("NONE","NONE"),"NONE")
    }
    func testTeachRecallRevoke() throws {
        let q="retrouver passage chronometre video"
        let one=S.Lens(user:"A",question:q,terms:"repere horodate",version:"1")
        let two=S.Lens(user:"A",question:q,terms:"memoire lecture",version:"1")
        var book=F.Book()
        func pick(_ user:String="A",_ version:String="1",_ query:String="retrouver passage video precis")->S.Lens?{
            S.suggestion(book.lenses70 ?? [],user:user,q:query,version:version)
        }
        XCTAssertNil(pick())
        book.lenses70=[one]
        book=try JSONDecoder().decode(F.Book.self,from:JSONEncoder().encode(book))
        XCTAssertEqual(pick(),one)
        XCTAssertNil(pick("B"))
        XCTAssertNil(pick("A","2"))
        XCTAssertNil(pick("A","1","recette video"))
        book.lenses70=[one,two]
        XCTAssertNil(pick())
        book.lenses70=[]
        XCTAssertNil(pick())
    }
}
