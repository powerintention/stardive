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
    private var directory:URL?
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
        directory=nil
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
    @State private var words=""
    var body: some View {
        VStack(spacing:6){
            HStack {
                Button("Fermer"){dismiss()}.disabled(session.isStarting)
                Spacer()
                Button("HTML"){choosing=true}.disabled(reader.busy || !session.canConfigure)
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
        .onDisappear{reader.clear();Task{await session.stop()}}
    }
}
