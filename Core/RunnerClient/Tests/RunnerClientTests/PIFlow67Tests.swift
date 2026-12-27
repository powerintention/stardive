import XCTest
import StardiveProtocol
@testable import RunnerClient

final class PIFlow67Tests:XCTestCase {
    typealias F=PIFlow67
    let t=Date(timeIntervalSince1970:100)
    func frame(_ label:String="PI67 123456 abcdefghi_0 study ready 17000",_ kind:String="Button")->Observation{
        Observation(jpeg:nil,width:400,height:800,elements:[ScreenElement(index:1,kind:kind,label:label,x:10,y:30,width:280,height:45)],appBundleID:F.safari)
    }
    func testSingleUseReceipt() throws {
        let start=try XCTUnwrap(F.ticket(frame(),code:"123456",action:"study"))
        XCTAssertEqual(start.link,"https://www.youtube.com/watch?v=abcdefghi_0&t=17s")
        XCTAssertFalse(F.confirmed(start,start))
        for (code,video,stamp,expected) in [("123456","abcdefghi_0",17150,true),("123456","abcdefghi_0",17151,false),("123457","abcdefghi_0",17000,false),("123456","abcdefghij0",17000,false)] {
            let b=frame("PI67 \(code) \(video) study done \(stamp)")
            let r=try XCTUnwrap(F.ticket(b,code:code,action:"study",done:true))
            XCTAssertEqual(F.confirmed(start,r),expected)
            XCTAssertNil(F.ticket(b,code:code,action:"study"))
        }
    }
    func testPermissionMatrix(){
        for n in 0..<512 {
            var a=frame()
            if n&1 != 0 {a.appBundleID="other"}
            if n&2 != 0 {a.keyboardVisible=true}
            if n&4 != 0 {a.elements[0].kind="Link"}
            if n&8 != 0 {a.elements[0].width=15}
            if n&16 != 0 {a.elements.append(a.elements[0])}
            if n&32 != 0 {a.elements.append(frame("","Alert").elements[0])}
            if n&64 != 0 {a.elements[0].x=240}
            let hit=F.ticket(a,code:n&128==0 ? "123456":"999999",action:n&256==0 ? "study":"mark")
            XCTAssertEqual(hit != nil,n==0)
        }
    }
    func testSpoofs(){
        for msg in ["PI67 123456 ABCDEFGHI!0 study ready 5200","PI67 123456 abcdefghi_0 study ready 4999","PI67 123456 abcdefghi_0 study ready 5000 tap","PI67 123456 abcdefghi_0 study ready -9999","PI67 123456 abcdefghi_0 pay ready 5000"] {
            XCTAssertNil(F.ticket(frame(msg),code:"123456",action:"study"))
        }
    }
    func testWatchTwoHoursWithRestart() throws {
        var b=F.Book()
        b.begin(source:"Safari",goal:"memoire locale",hours:2,now:t)
        for i in 0..<480 {
            let page=frame("Mémoire locale · passage \(i/12)","StaticText")
            let now=t.addingTimeInterval(Double(i*15))
            XCTAssertEqual(b.tick(page,page,at:now),i%12==0)
            if i==200 {b=try JSONDecoder().decode(F.Book.self,from:JSONEncoder().encode(b))}
        }
        XCTAssertEqual(b.scans,480)
        XCTAssertEqual(b.found,40)
        XCTAssertEqual(b.repeats,440)
        XCTAssertEqual(b.gaps,0)
        XCTAssertFalse(b.valid(at:t.addingTimeInterval(7200)))
        XCTAssertEqual(b.search("memoire",after:t.addingTimeInterval(7020)).count,1)
    }
    func testBackgroundChangesAndGaps(){
        var b=F.Book()
        b.begin(source:"Safari",goal:"memoire locale",hours:9,now:t)
        let a=frame("Mémoire locale","StaticText")
        var other=a;other.appBundleID="other"
        XCTAssertFalse(b.tick(a,other,at:t))
        XCTAssertFalse(b.tick(other,other,at:t))
        XCTAssertFalse(b.tick(a,frame("Mémoire locale autre","StaticText"),at:t))
        XCTAssertFalse(b.tick(frame("Mémoire","StaticText"),frame("Mémoire","StaticText"),at:t))
        XCTAssertTrue(b.tick(a,a,at:t.addingTimeInterval(100)))
        XCTAssertEqual(b.gaps,1)
        XCTAssertEqual(b.outside,2)
        XCTAssertFalse(b.valid(at:t))
        XCTAssertFalse(b.valid(at:t.addingTimeInterval(21600)))
    }
    func testBoundedRecall(){
        var b=F.Book()
        for i in 0..<300 {b.add(.init("Moi","Mémoire numéro \(i)"))}
        XCTAssertEqual(b.entries.count,256)
        XCTAssertTrue(b.search("03").isEmpty)
        XCTAssertEqual(b.search("memoire 299").count,1)
    }

    func testReadOrderAndExpiry() throws {
        var b=F.Book()
        b.jobs=[F.Reading("objectif",version:"v1",hours:2,at:t)]
        var a=try XCTUnwrap(b.jobs?.first)
        XCTAssertFalse(a.record(11,version:"v1",extract:"ok",at:t))
        XCTAssertFalse(a.record(12,version:"v2",extract:"ok",at:t))
        XCTAssertFalse(a.record(12,version:"v1",extract:"ok",at:t.addingTimeInterval(7200)))
        XCTAssertTrue(a.record(12,version:"v1",extract:"ok",at:t))
        XCTAssertFalse(a.record(12,version:"v1",extract:"again",at:t))
        a=try JSONDecoder().decode(F.Reading.self,from:JSONEncoder().encode(a))
        for i in (2...11).reversed() {XCTAssertTrue(a.record(i,version:"v1",extract:"NONE",at:t))}
        XCTAssertEqual(a.found,1)
        XCTAssertEqual(a.skipped,10)
        XCTAssertTrue(a.pending.isEmpty)
    }
}
