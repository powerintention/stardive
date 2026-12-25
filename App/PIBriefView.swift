import SwiftUI
import AgentLoop
import UniformTypeIdentifiers

private struct PIEnvelope:FileDocument {
    static var readableContentTypes:[UTType] { [.json] }
    var data=Data()
    init() {}
    init(configuration:ReadConfiguration) throws { data=configuration.file.regularFileContents ?? Data() }
    func fileWrapper(configuration:WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents:data) }
}

struct PIBriefView:View {
    @EnvironmentObject private var session: SessionController
    @State private var route = "PILOES / SEMES FAMILY HOME / Budget"
    @State private var text = ""
    @State private var proposal: PIBrief?
    @State private var importing = false
    @State private var exporting = false
    @State private var document = PIEnvelope()
    @State private var name = "PILOES"
    @State private var status = ""
    func share<T:Encodable>(_ item:T,_ title:String) {
        guard let data = try? JSONEncoder().encode(item) else { status = "Export impossible."; return }
        document.data = data
        name = title
        exporting = true
    }
    var body: some View {
        Form {
            Section("Mission · piloes.find.v1") {
                TextField("Chemin séparé par /",text:$route,axis:.vertical)
                TextField("Texte à trouver",text:$text)
                Button("Préparer") {
                    let b = PIBrief(path:route.components(separatedBy:"/").map { $0.trimmingCharacters(in:.whitespacesAndNewlines) },target:text)
                    proposal = b.valid ? b : nil
                    status = b.valid ? "" : "Chemin ou cible non valide."
                }
                Button("Importer une proposition JSON") { proposal = nil; importing = true }
                Text("Une mission à la fois, en mémoire jusqu’à fermeture. Aucun droit importé. Le chemin classe la mission sans ouvrir d’app.")
            }
            if let b = proposal {
                Section("Aperçu") {
                    Text(b.path.joined(separator:" → "))
                    Text(b.target)
                    Button("Charger pour le prochain Talk") {
                        session.piBrief = b
                        session.piReceipt = nil
                        proposal = nil
                        status = "Chargée. Activez le moteur de mission, lancez Talk et touchez Master pour remplir la cible."
                    }
                }
            }
            if let b = session.piBrief {
                PIFeedbackView(brief:b).id(b.id)
                Section("Mission active") {
                    Text(b.path.joined(separator:" → "))
                    Text(b.target)
                    Button("Exporter la mission") { share(b,"PILOES-mission") }
                    if let r = session.piReceipt {
                        Text(r.act)
                        Text(r.seen ? "Libellé détecté" : "Détection non confirmée")
                        Text("\(r.engine) · \(r.gestures) geste(s) · \(r.calls) appel(s)")
                        Button("Exporter le dernier bilan") { share(r,"PILOES-bilan") }
                    }
                    Text("Le bilan correspond au dernier contrôle autonome ou à une mission du même texte normalisé pendant Talk. Les exports contiennent le chemin et la cible en clair.")
                    Button("Décharger") { session.piReceipt = nil; session.piBrief = nil; status = "" }
                }
            }
            Text(status)
        }.navigationTitle("Master · PILOES")
        .fileImporter(isPresented:$importing,allowedContentTypes:[.json]) { selection in
            do {
                let url = try selection.get()
                let access = url.startAccessingSecurityScopedResource()
                defer { if access { url.stopAccessingSecurityScopedResource() } }
                let handle = try FileHandle(forReadingFrom:url)
                defer { try? handle.close() }
                let data = try handle.read(upToCount:16385) ?? Data()
                proposal = PIBrief.parse(data)
                status = proposal == nil ? "Format refusé." : ""
            } catch { status = "Import interrompu." }
        }
        .fileExporter(isPresented:$exporting,document:document,contentType:.json,defaultFilename:name) { result in
            status = (try? result.get()) == nil ? "Export interrompu." : "Export terminé."
        }
    }
}
