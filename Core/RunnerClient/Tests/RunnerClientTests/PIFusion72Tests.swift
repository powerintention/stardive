import XCTest
import StardiveProtocol
@testable import RunnerClient

final class PIFusion72Tests:XCTestCase {
    typealias U=PIFusion72
    func raw(_ n:Int=1,goal:String="Étudier")throws->String {
        let d:[String:Any]=["version":"v","goal":goal,"must":String(repeating:"A",count:300)+" Sans envoi","context":"soir","node":"r4b1","role":"lecture","query":"preuve document","at":"now","step":n,"total":56,"user":"A","trail":["r4b1"],"sim":true,"refs":["première preuve"]]
        return String(decoding:try JSONSerialization.data(withJSONObject:d),as:UTF8.self)
    }
    func testFields()throws{
        let r=try U.read(raw())
        XCTAssertTrue(r.permanent.contains("Sans envoi"))
        XCTAssertThrowsError(try U.read(raw(57)))
        XCTAssertThrowsError(try U.read(raw(1,goal:"")))
        XCTAssertThrowsError(try U.read(raw(1,goal:String(repeating:"a",count:701))))
        XCTAssertThrowsError(try U.read(raw(1,goal:"a\u{0000}b")))
    }
    func testUnlistedAction(){
        for verb in ["présente","recommande","montre","confirme","raconte","remet","transfère","passe","rend"] {
            let x=PIStudio69.Lens(user:"u",question:"Alix "+verb+" le dossier à Sami",terms:"piste locale",version:"v")
            XCTAssertNil(PIStudio69.suggestion([x],user:"u",q:"Sami "+verb+" le dossier à Alix",version:"v"))
            XCTAssertNotNil(PIStudio69.suggestion([x],user:"u",q:x.question+" merci",version:"v"))
        }
        XCTAssertFalse(PIStudio69.crossed76("quelle option retenir","option retenir quelle"))
        XCTAssertTrue(PIStudio69.crossed76("Alix parle à Jean","Jean parle à Alix"))
    }
    func testOrdering(){
        let a=PIStudio69.Lens(user:"A",question:"trajet de Paris vers Versailles",terms:"deux villes",version:"v")
        XCTAssertNil(PIStudio69.suggestion([a],user:"A",q:"trajet de Versailles vers Paris",version:"v"))
        XCTAssertEqual(PIStudio69.suggestion([a],user:"A",q:"mon trajet de Paris vers Versailles",version:"v")?.terms,"deux villes")
    }
    @MainActor func testChain() async throws {
        var index=1,seen=Set<String>(),receipts=[U.Receipt](),captures=0,calls=0,wait=false
        let first=try U.read(raw())
        let n=try await U.run(first:first,count:56,model:"stub",note:"piste",generate:true,guardRun:{},pace:{i in if i<0{wait=true}},page:{op,id,arg in
            if op=="start"{return try self.raw()}
            if op=="next"{
                XCTAssertTrue(seen.contains(arg))
                if index==8 && !wait{return "WAIT"}
                index+=1;return try self.raw(index)
            }
            if op=="search"{XCTAssertEqual(arg,"contexte stable");return "[\"autre preuve\"]"}
            if op=="commit"{XCTAssertTrue(seen.insert(id).inserted);XCTAssertTrue(arg.contains("autre preuve"));return "OK"}
            XCTAssertTrue(seen.contains(id));return "OK"
        },sample:{_ in captures+=1;return U.Sensor("app visible",image:Data([1]))},memory:{_ in "ancienne correction"},infer:{prompt,picture,cap in
            XCTAssertTrue(prompt.contains("Sans envoi"))
            XCTAssertTrue(prompt.contains("ancienne correction"))
            XCTAssertEqual(picture != nil,index==1 && cap==156)
            calls+=1
            return cap==60 ? "contexte stable":"fait à vérifier"
        },saved:{receipts.append($0)})
        XCTAssertEqual(n,56);XCTAssertEqual(calls,112);XCTAssertEqual(captures,1);XCTAssertTrue(wait)
        var b=PIFlow67.Book()
        b.fusion72=receipts
        let pack=try JSONEncoder().encode(b)
        let restored=try JSONDecoder().decode(PIFlow67.Book.self,from:pack)
        XCTAssertEqual(restored.fusion72?.count,56)
        XCTAssertTrue(receipts.allSatisfy{$0.novel})
    }
    @MainActor func testStaleAndUnconfirmed() async throws {
        let first=try U.read(raw())
        for fault in ["start","search","commit","confirm","cancel","change"]{
            var saved=0,cancelled=false,writes=0
            do{
                _=try await U.run(first:first,count:2,model:"stub",note:"",generate:false,guardRun:{if cancelled{throw CancellationError()}},pace:{_ in},page:{op,key,value in
                    if op==fault{return ""}
                    if op=="start"{return try self.raw()}
                    if op=="next"{return try self.raw(2,goal:"different")}
                    if op=="search"{cancelled=fault=="cancel";return "[]"}
                    if op=="commit" {writes+=1}
                    return "OK"
                },sample:{_ in U.Sensor()},memory:{_ in ""},infer:{_,_,_ in XCTFail();return ""},saved:{_ in saved+=1})
                XCTFail(fault)
            }catch{}
            XCTAssertEqual(saved,fault=="change" ? 1:0)
            XCTAssertLessThanOrEqual(writes,1)
        }
    }
    func testVerifiedText(){
        let a=PIStudio69Tests.pageForFusion("preuve document stable",at:120)
        let b=PIStudio69Tests.pageForFusion("preuve document stable",at:420)
        XCTAssertNotNil(U.excerpt(a,b,source:"Safari",query:"preuve document"))
        XCTAssertNil(U.excerpt(a,b,source:"Notes",query:"preuve document"))
        let c=PIStudio69Tests.pageForFusion("preuve document instable",at:420)
        XCTAssertNil(U.excerpt(a,c,source:"Safari",query:"preuve document"))
    }
}
extension PIStudio69Tests {
    static func pageForFusion(_ label:String,at y:Double)->Observation{
        let e=ScreenElement(index:1,kind:"StaticText",label:label,x:10,y:y,width:200,height:45)
        return Observation(jpeg:nil,width:400,height:800,elements:[e],appBundleID:PIFlow67.safari)
    }
}
