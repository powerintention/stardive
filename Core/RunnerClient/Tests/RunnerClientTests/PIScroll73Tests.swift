import XCTest
import StardiveProtocol
@testable import RunnerClient

final class PIScroll73Tests:XCTestCase {
    typealias U=PIFusion72
    typealias M=PIScroll73
    func raw(_ query:String="preuve document",intent:String="Recherche",who:String="A")throws->String {
        var row:[String:Any]=["uid":"123","rev":1,"revision":0,"version":"test","goal":intent,"must":"Aucun envoi","context":"ici","node":"r4b1","role":"lecture","query":query,"at":"now","step":1,"total":1,"user":who,"trail":["r4b1"],"sim":true,"refs":["première preuve"]]
        if intent=="draft" {row["payer"]="Nina";row["payee"]="Hugo"}
        return String(decoding:try JSONSerialization.data(withJSONObject:row),as:UTF8.self)
    }
    func page(_ y:Double,_ by:Double=0,duplicate:Bool=false)->Observation {
        let labels=["preuve document local","analyse de la situation"]
        var e=labels.enumerated().map{i,s in
            ScreenElement(index:1+i,kind:"StaticText",label:s,x:30,y:y+Double(i)*(90+by),width:300,height:40)
        }
        if duplicate {e.append(e[0])}
        return Observation(jpeg:nil,width:400,height:800,elements:e,appBundleID:PIFlow67.safari)
    }
    func testScroll()throws{
        let s=try U.read(raw()),a=page(420),b=page(250)
        let r=try XCTUnwrap(M.learn(a,a,b,b,source:"Safari",step:s))
        XCTAssertTrue(r.upward)
        for n in 0..<65{
            let c=page(400+Double(n)),d=page(280+Double(n))
            XCTAssertTrue(M.verified(r,c,c,d,d,source:"Safari",step:s))
            XCTAssertFalse(M.verified(r,c,c,c,c,source:"Safari",step:s))
            XCTAssertFalse(M.verified(r,d,d,c,c,source:"Safari",step:s))
        }
        let clone=page(400,duplicate:true)
        XCTAssertFalse(M.matches(r,clone,clone,source:"Safari",step:s))
        XCTAssertFalse(M.matches(r,a,a,source:"Notes",step:s))
        let other=try U.read(raw(who:"B"))
        XCTAssertFalse(M.matches(r,a,a,source:"Safari",step:other))
        XCTAssertNil(M.learn(a,a,b,page(420),source:"Safari",step:s))
        XCTAssertNil(M.learn(a,a,page(250,60),page(250,60),source:"Safari",step:s))
    }
    @MainActor func testDraft() async throws {
        let message="Nina rembourse Hugo"
        let frame=try raw(message,intent:"draft")
        let s=try U.read(frame)
        XCTAssertTrue(s.matches("\"Nina rembourse Hugo\"."))
        XCTAssertTrue(s.matches(" « Nina rembourse Hugo. » "))
        XCTAssertFalse(s.matches("Nina rembourse Hugo ou Leo."))
        XCTAssertFalse(s.matches("Hugo rembourse Nina"))
        for fault in ["none","ocr","vision","readback","ambiguous","role","echo","wrongEcho","extra"]{
            var writes=0,stored=0,data=""
            let reversed="Hugo rembourse Nina"
            do{
                _=try await U.run(first:s,count:1,model:"fixture",note:"",generate:true,guardRun:{},pace:{_ in},page:{op,_,text in
                    switch op {
                    case "start":return frame
                    case "search":return "[]"
                    case "commit":writes+=1;data=text;return "OK"
                    case "read":return fault=="readback" ? reversed:data
                    case "confirm":return "OK"
                    default:XCTFail();return ""
                    }
                },sample:{_ in
                    var sensor=U.Sensor("",image:Data([1]))
                    sensor.reading=fault=="ocr" ? reversed:message
                    return sensor
                },memory:{_ in ""},infer:{q,image,_ in
                    if image == nil {XCTAssertTrue(q.hasSuffix(message+" =>"));switch fault {
                        case "role":return "Nina"
                        case "echo":return message+"."
                        case "wrongEcho":return reversed+"."
                        case "extra":return "Nina rembourse Hugo ou Hugo"
                        default:return "Hugo."
                    }}
                    return fault=="vision" ? reversed:(fault=="ambiguous" ? message+" ou Leo":message)
                },saved:{x in stored+=1;XCTAssertTrue(x.text.contains("Débiteur · Nina\nBénéficiaire · Hugo"))})
                XCTAssertTrue(["none","echo"].contains(fault))
            }catch{XCTAssertFalse(["none","echo"].contains(fault))}
            XCTAssertEqual(stored,["none","echo"].contains(fault) ? 1:0)
            XCTAssertEqual(writes,["none","echo","readback"].contains(fault) ? 1:0)
        }
    }
}
