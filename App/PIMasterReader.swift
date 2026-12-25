import SwiftUI
import WebKit
import UniformTypeIdentifiers
import AgentLoop

@MainActor final class PIReader: NSObject, ObservableObject, WKNavigationDelegate {
    @Published var note="Ouvrez une Master HTML de confiance. Les modifications de cette session restent dans le lecteur."
    @Published var ready=false
    @Published var busy=false
    let web:WKWebView
    private var allowed:URL?
    fileprivate var directory:URL?
    fileprivate var originals=[String:URL]()
    fileprivate var volume=0
    private var serial=UUID()
    override init() {
        let c=WKWebViewConfiguration()
        c.websiteDataStore = .nonPersistent()
        c.userContentController.addUserScript(WKUserScript(source:PIWeb42.script,injectionTime:.atDocumentEnd,forMainFrameOnly:true))
        web=WKWebView(frame:.zero,configuration:c)
        super.init()
        web.navigationDelegate=self
    }
    func open(_ src:URL) async {
        guard !busy else {return}
        busy=true
        defer { busy=false }
        ready=false
        note="Préparation de la copie temporaire…"
        do {
            let rule:WKContentRuleList? = try await WKContentRuleListStore.default().compileContentRuleList(forIdentifier:"PI42Local",encodedContentRuleList:#"[{"trigger":{"url-filter":"^https?://"},"action":{"type":"block"}},{"trigger":{"url-filter":"^wss?://"},"action":{"type":"block"}}]"#)
            guard let rule else {note="Filtre indisponible.";return}
            web.configuration.userContentController.removeAllContentRuleLists()
            web.configuration.userContentController.add(rule)
            let url=try await Task.detached {
                let scoped=src.startAccessingSecurityScopedResource()
                defer { if scoped {src.stopAccessingSecurityScopedResource()} }
                let size=try src.resourceValues(forKeys:[.fileSizeKey]).fileSize ?? 0
                guard ["html","htm"].contains(src.pathExtension.lowercased()),size>0,size<=80000000 else {throw CocoaError(.fileReadTooLarge)}
                let dir=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
                try FileManager.default.createDirectory(at:dir,withIntermediateDirectories:true)
                let dst=dir.appendingPathComponent("Master.html")
                let data=try Data(contentsOf:src)
                try data.write(to:dst,options:[.atomic,.completeFileProtection])
                return dst
            }.value
            if Task.isCancelled { try? FileManager.default.removeItem(at:url.deletingLastPathComponent());return }
            clear()
            directory=url.deletingLastPathComponent()
            allowed=url
            web.loadFileURL(url,allowingReadAccessTo:url)
        } catch {note=error.localizedDescription}
    }
    func clear() {
        serial=UUID()
        ready=false
        web.stopLoading()
        allowed=nil
        if let directory {try? FileManager.default.removeItem(at:directory)}
        directory=nil;originals.removeAll();volume=0
    }
    func webView(_ webView:WKWebView,decidePolicyFor action:WKNavigationAction,decisionHandler:@escaping(WKNavigationActionPolicy)->Void) {
        let u=action.request.url
        let same=u?.isFileURL==true && u?.standardizedFileURL.path==allowed?.standardizedFileURL.path
        let frame=action.targetFrame?.isMainFrame==false && ["about","data","blob"].contains(u?.scheme ?? "")
        decisionHandler((same || frame) ? .allow : .cancel)
    }
    func webView(_ webView:WKWebView,didFinish navigation:WKNavigation!) {
        guard allowed != nil else {return}
        ready=true
        run("contexte")
    }
    func webView(_ webView:WKWebView,didFailProvisionalNavigation navigation:WKNavigation!,withError error:Error){ready=false;note=error.localizedDescription}
    func webViewWebContentProcessDidTerminate(_ webView:WKWebView){ready=false;note="Page interrompue. Rouvrez votre fichier."}
    func run(_ words:String) {
        guard ready, !words.isEmpty,words.count<=220 else {return}
        let token=UUID()
        serial=token
        web.callAsyncJavaScript("return window.PIPilot42.run(words)",arguments:["words":words],in:nil,in:.page) { [weak self] result in
            guard let self, self.serial==token else {return}
            switch result {
            case .success(let value): self.note=String((value as? String ?? "Résultat indisponible").prefix(330))
            case .failure: self.note="Page incompatible ou commande interrompue."
            }
        }
    }
}

private struct PIPage: UIViewRepresentable {
    let web: WKWebView
    func makeUIView(context:Context)->WKWebView {web}
    func updateUIView(_ uiView:WKWebView,context:Context){}
}

struct PIMasterReader:View {
    @EnvironmentObject var session:SessionController
    @Environment(\.dismiss) var dismiss
    @Environment(\.scenePhase) var phase
    @StateObject private var reader=PIReader()
    @State private var choosing=false
    @State private var cargo=false
    @State private var words=""
    var body: some View {
        VStack(spacing:6){
            HStack {
                Button("Fermer"){dismiss()}.disabled(session.isStarting)
                Spacer()
                Button("HTML"){choosing=true}.disabled(reader.busy || !session.canConfigure)
                Spacer()
                Button("3 🍇"){cargo=true}.disabled(!reader.ready || !session.canConfigure).accessibilityLabel("3 Resources")
                Spacer()
                Button(session.isRunning ? "Stop":"Talk PI"){
                    Task {
                        if session.isRunning {await session.stop()}
                        else if session.canConfigure {
                            await session.start(reader:reader)
                        }
                    }
                }.disabled(!session.isRunning && (!reader.ready || !session.canConfigure))
            }
            Text(session.problem.isEmpty ? reader.note : session.problem).font(.caption).lineLimit(4)
            HStack {
                TextField("Étape suivante",text:$words).textFieldStyle(.roundedBorder)
                    .onSubmit {reader.run(words);words=""}
                Button("OK"){reader.run(words);words=""}
            }.disabled(!reader.ready)
            PIPage(web:reader.web)
        }.padding(8)
        .fileImporter(isPresented:$choosing,allowedContentTypes:[.html]) { result in
            switch result {
            case .success(let url):Task{await reader.open(url)}
            case .failure(let error):reader.note=error.localizedDescription
            }
        }
        .onChange(of:phase){_,v in if v == .background { Task{await session.stop()} } }
        .sheet(isPresented:$cargo){PICargo(reader:reader)}
        .onDisappear{if !cargo {reader.clear();Task{await session.stop()}}}
    }
}

private struct PICargo:View {
    @ObservedObject var reader:PIReader
    @Environment(\.dismiss) var dismiss
    @State private var picking=false
    @State private var pending=false
    @State private var status=""
    @State private var original:URL?
    @State private var report:URL?
    @State private var message=""
    @State private var draft=""
    @State private var preview=""
    var body:some View {
        NavigationStack {
            List {
                Section("Point A · copie de session") {
                    Text("Le texte UTF-8 de moins de 100 Ko est transmis à la Master de confiance. Pour les autres fichiers, seuls le nom, la taille et la référence sont transmis. Limite totale de 64 Mo.")
                    Button("Importer depuis Fichiers"){picking=true}.disabled(pending)
                    Text(status)
                }
                Section("Point B · vérification") {
                    Text("Dépose la ressource sur le Node puis sélectionne-la dans 3 🍇 Resources. Les copies expirent à la fermeture de la Master.")
                    Button("Relire la sélection"){refresh()}.disabled(pending)
                    Text(preview).font(.caption).textSelection(.enabled)
                    if let original { ShareLink(item:original){Text("Partager l’original · "+original.lastPathComponent)} }
                    if !draft.isEmpty {Text(String(draft.prefix(400)));ShareLink(item:draft){Text("Partager le brouillon")}}
                    if !message.isEmpty {ShareLink(item:message){Text("Partager le texte sélectionné")}}
                }
                if let report {
                    Section("Bilan complet") {
                        Text("Inclut contexte, intention, journal récent, feedback, brouillon et ressource sélectionnée. Le fichier original reste séparé.")
                        ShareLink(item:report){Text("Partager le bilan JSON")}
                    }
                }
            }.navigationTitle("3 🍇 Resources").navigationBarTitleDisplayMode(.inline)
            .toolbar{Button("Fermer"){dismiss()}.disabled(pending)}
            .interactiveDismissDisabled(pending)
            .onAppear{refresh()}
            .fileImporter(isPresented:$picking,allowedContentTypes:[.data]){ result in
                switch result {
                case .success(let url):Task{await receive(url)}
                case .failure(let error):status=error.localizedDescription
                }
            }
        }
    }
    private func reset(){
        draft="";original=nil;report=nil;preview="";message=""
    }
    private func refresh(){
        guard !pending,let dir=reader.directory else{return}
        pending=true
        reset()
        reader.web.evaluateJavaScript("JSON.stringify(window.PIPilot42.extraction())"){value,error in
            defer {pending=false}
            guard let json=value as? String,json.utf8.count<=2000000,
                  let obj=(try? JSONSerialization.jsonObject(with:Data(json.utf8))) as? [String:Any] else {preview="Bilan indisponible.";return}
            draft=obj["draft"] as? String ?? ""
            let res=obj["resource"] as? [String:Any]
            if let token=res?["token"] as? String {original=reader.originals[token]}
            message=res?["text"] as? String ?? ""
            let url=dir.appendingPathComponent("PI-"+UUID().uuidString+".json")
            do {
                try Data(json.utf8).write(to:url,options:[.atomic,.completeFileProtection])
                report=url
            } catch {status=error.localizedDescription}
            preview=String(res?["name"] as? String ?? "Aucun dépôt sélectionné")+"\n"+String(json.prefix(1800))
        }
    }
    private func receive(_ src:URL) async {
        guard !pending,let dir=reader.directory else{return}
        pending=true
        reset()
        let token=UUID().uuidString
        let folder=dir.appendingPathComponent(token)
        let remaining=64000000-reader.volume
        do {
            guard reader.originals.count<64 else {throw CocoaError(.fileReadTooLarge)}
            let (dst,size,body)=try await Task.detached { () throws -> (URL,Int,String) in
                let scoped=src.startAccessingSecurityScopedResource()
                defer {if scoped {src.stopAccessingSecurityScopedResource()}}
                let meta=try src.resourceValues(forKeys:[.fileSizeKey,.isRegularFileKey,.isSymbolicLinkKey])
                guard meta.isRegularFile==true,meta.isSymbolicLink != true,let size=meta.fileSize,size<=remaining else {throw CocoaError(.fileReadTooLarge)}
                let fm=FileManager.default
                try fm.createDirectory(at:folder,withIntermediateDirectories:true)
                let dst=folder.appendingPathComponent(src.lastPathComponent)
                guard dst.standardizedFileURL.deletingLastPathComponent().path==folder.path else {throw CocoaError(.fileReadInvalidFileName)}
                try fm.copyItem(at:src,to:dst)
                guard try dst.resourceValues(forKeys:[.fileSizeKey]).fileSize==size else {throw CocoaError(.fileReadCorruptFile)}
                let readable=["txt","md","json","csv","log","tsv","srt","vtt"].contains(dst.pathExtension.lowercased())
                let body=readable && size<100000 ? (try? String(contentsOf:dst,encoding:.utf8)) ?? "" : ""
                return (dst,size,body)
            }.value
            reader.web.callAsyncJavaScript("return window.PIPilot42.take(body,name,size,token)",arguments:["body":body,"name":dst.lastPathComponent,"size":size,"token":token],in:nil,in:.page){result in
                pending=false
                if case .success(let value)=result,let msg=value as? String {
                    status=msg
                    if msg.hasPrefix("En transit · "){
                        reader.originals[token]=dst
                        reader.volume+=size
                        reader.note=msg
                        return
                    }
                } else { status="Import interrompu." }
                try? FileManager.default.removeItem(at:folder)
            }
        } catch {pending=false;status=error.localizedDescription;try? FileManager.default.removeItem(at:folder)}
    }
}
