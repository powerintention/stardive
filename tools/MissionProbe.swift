// Generic synthetic integration harness. Only the page, frame provider and clock are fixtures.
import Foundation
import CModel
@main struct MissionProbe {
    typealias U=PIFusion72
    @MainActor static func main() async throws {
        setbuf(stdout,nil)
        let path=CommandLine.arguments[1],proj=CommandLine.arguments[2]
        let epoch=pi_dialog_epoch()
        let ticket=pi_pin72(path,epoch)
        precondition(ticket != 0)
        defer {pi_unpin72(ticket)}
        var results=[Bool](),total=0
        for (index,name) in ["A","B","C","B"].enumerated() {
            let from=index==3 ? "Hugo":"Nina"
            let to=index==3 ? "Nina":"Hugo"
            let fields:[String:Any]=["uid":"synthetic\(index)","rev":1,"revision":0,"payer":from,"payee":to,"query":from+" rembourse "+to,"version":"test","goal":from+" doit rembourser "+to,"must":"Brouillon privé sans envoi","context":"test","node":"r4b4","role":"lecture","at":"now","step":2,"total":3,"user":"fixture","trail":["r4b4"],"sim":true,"refs":[]]
            let raw=String(decoding:try JSONSerialization.data(withJSONObject:fields),as:UTF8.self)
            let s=try U.read(raw)
            print("PI77 started=\(index)")
            var seen=0
            let ocr=try String(contentsOfFile:name+".txt",encoding:.utf8).trimmingCharacters(in:.whitespacesAndNewlines)
            let data=try Data(contentsOf:URL(fileURLWithPath:name+".png"))
            let file=URL(fileURLWithPath:"draft-"+String(index)+".txt")
            do {
                _=try await U.run(first:s,count:1,model:"CPU GGUF",note:"",generate:true,guardRun:{},pace:{_ in},page:{op,key,arg in
                    switch op {
                    case "start":return raw
                    case "search":return "[]"
                    case "commit":
                        precondition(seen==0)
                        try Data(arg.utf8).write(to:file,options:.withoutOverwriting)
                        seen+=1
                        return "OK"
                    case "confirm":return (try String(contentsOf:file,encoding:.utf8))==arg ? "OK":""
                    case "read":return try String(contentsOf:file,encoding:.utf8)
                    default:throw U.Fault("bad operation")
                    }
                },sample:{_ in
                    var frame=U.Sensor("",image:data)
                    frame.reading=ocr
                    return frame
                },memory:{_ in ""},infer:{prompt,picture,cap in
                    var out=[CChar](repeating:0,count:8192)
                    var warm:Int32=0
                    let rc:Int32
                    if let image=picture {
                        rc=image.withUnsafeBytes {buf in pi_vision69(path,proj,prompt,buf.bindMemory(to:UInt8.self).baseAddress,Int32(image.count),&out,8192,epoch,1,&warm)}
                    }else{rc=pi_dialog(path,prompt,&out,8192,epoch,Int32(cap))}
                    let value=String(cString:out).trimmingCharacters(in:.whitespacesAndNewlines)
                    print("PI77 case=\(index) image=\(picture != nil) rc=\(rc) warm=\(warm) result=\(value.prefix(140))")
                    guard rc==0 else{throw U.Fault("model")}
                    return value
                },saved:{row in
                    precondition(row.text.contains("Débiteur · "+from+"\nBénéficiaire · "+to+"\nAucun paiement ni envoi."))
                    print("PI77 path=",row.text.contains("Rôle extrait par la règle locale") ? "grammar":"single")
                    print("PI77 saved=\(index) data="+Data(row.text.utf8).base64EncodedString())
                    total+=1
                })
                results.append(true)
            }catch{print("PI77 stopped=\(index) reason="+error.localizedDescription);results.append(false)}
            print("PI77 case=\(index) OCR=\(ocr) writes=\(seen) loads=\(pi_loads72()) hits=\(pi_hits72())")
            if index==1 || index==2 {precondition(seen==0)}
        }
        print("PI77 outcome=",results,"saved=",total,"loads=",pi_loads72(),"hits=",pi_hits72())
        let verdict=results==[true,false,false,true] && total==2 && pi_loads72()==1 && pi_hits72()==3
        if !verdict {
            // Diagnostics do not change the result of the mission or touch a draft.
            for sentence in ["Nina rembourse Hugo","Hugo rembourse Nina","Milo rembourse Jade","Jade rembourse Milo"] {
                for q in ["What is the last word? Reply with only one word.\n"+sentence,
                          "Extract the last name after the verb. Answer with a single word.\n"+sentence,
                          "Copy the name immediately after rembourse. Only one word.\n"+sentence,
                          "Read the following and give the last word only.\n"+sentence+"."]
                {
                    var out=[CChar](repeating:0,count:8192)
                    let rc=pi_dialog(path,q,&out,8192,epoch,48)
                    print("PI77 question=",q.replacingOccurrences(of:"\n",with:" "),rc,String(cString:out).prefix(70))
                }
            }
        }
        guard verdict else{exit(1)}
    }
}
