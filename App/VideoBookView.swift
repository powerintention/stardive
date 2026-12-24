import AgentLoop
import SwiftUI
import UniformTypeIdentifiers

private struct BookFile: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data
    init(_ book: VideoBook) throws { data = try JSONEncoder().encode(book) }
    init(configuration: ReadConfiguration) throws { data = configuration.file.regularFileContents ?? Data() }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
}

struct VideoBookView: View {
    @State private var book = VideoBook()
    @State private var app = VideoBook.apps[0]
    @State private var phrase = ""
    @State private var steps: [String] = []
    @State private var info = ""
    @State private var importing = false
    @State private var exporting = false
    @State private var document: BookFile?
    @State private var clearing = false

    private func edit(_ message: String = "", _ change: (inout VideoBook) throws -> Void) {
        do { book = try VideoStore.shared.update(change); info = message }
        catch { info = "Opération refusée. Vérifiez le format, les doublons et les limites." }
    }

    var body: some View {
        Form {
            Section("Mémoire vidéo · PI 1.4") {
                Text("En mode vidéo, dans Safari ou YouTube, dites « Pilote, quand je dis cinéma je veux plein écran ». Activez ensuite la proposition ici. Dites « Pilote, cinéma » quand le bouton est visible.")
                Text("Les expressions enregistrées sont réservées dans le mode vidéo. Seuls les raccourcis personnalisés sont suivis ici. Un échec signalé désactive la règle.")
                if !info.isEmpty { Text(info).foregroundStyle(.orange) }
                Button("Actualiser") { edit { _ in } }
            }
            Section("Créer un raccourci") {
                Picker("Application", selection: $app) {
                    Text("Safari").tag(VideoBook.apps[0])
                    Text("YouTube").tag(VideoBook.apps[1])
                }
                TextField("Expression sans Pilote", text: $phrase)
                ForEach(VideoBook.choices, id: \.self) { step in
                    Button(steps.contains(step) ? "Retirer · " + step : "Ajouter · " + step) {
                        if steps.contains(step) { steps.removeAll { $0 == step } }
                        else { steps.append(step) }
                    }
                }
                Text(steps.joined(separator: " → "))
                Button("Proposer") {
                    edit("Proposition ajoutée. Activez-la ci-dessous.") { try $0.add(phrase, app: app, steps: steps) }
                }.disabled(steps.isEmpty || phrase.isEmpty)
            }
            Section("Raccourcis · taux de réussite déclaré") {
                ForEach(book.rules) { rule in
                    Toggle(isOn: Binding(get: { rule.enabled }, set: { value in
                        edit { b in
                            if let i = b.rules.firstIndex(where: { $0.id == rule.id }) { b.rules[i].enabled = value }
                        }
                    })) {
                        VStack(alignment: .leading) {
                            Text(rule.phrase).bold()
                            Text((rule.app == VideoBook.apps[0] ? "Safari" : "YouTube") + " · " + rule.steps.joined(separator: " → "))
                            Text((rule.score.map { "\($0) %" } ?? "Sans avis") + " · \(rule.wins + rule.losses) avis").font(.caption)
                        }
                    }.swipeActions {
                        Button("Supprimer", role: .destructive) { edit { $0.remove(rule.id) } }
                    }
                }
            }
            Section("Échanges · JSON en clair") {
                Button("Importer comme propositions") { importing = true }
                Button("Exporter pour la Master") {
                    edit { _ in }
                    if info.isEmpty { document = try? BookFile(book); exporting = document != nil }
                }
                Button("Effacer la mémoire", role: .destructive) { clearing = true }
            }
            Section("100 derniers essais") {
                ForEach(book.events) { e in
                    if let r = book.rules.first(where: { $0.id == e.rule }) {
                        VStack(alignment: .leading) {
                            Text(r.phrase + " · " + (r.app == VideoBook.apps[0] ? "Safari" : "YouTube"))
                            Text(e.date.formatted() + " · " + e.result).font(.caption)
                            if e.result == "à vérifier" {
                                HStack {
                                    Button("Réussi") { edit { $0.rate(e.id, success: true) } }
                                    Spacer()
                                    Button("Raté") { edit { $0.rate(e.id, success: false) } }
                                }.buttonStyle(.borderless)
                            }
                        }
                    }
                }
            }
        }
        .onAppear { edit { _ in } }
        .confirmationDialog("Effacer les règles et les retours ?", isPresented: $clearing) {
            Button("Tout effacer", role: .destructive) { edit { $0 = VideoBook() } }
        }
        .fileExporter(isPresented: $exporting, document: document, contentType: .json, defaultFilename: "Stardive-PI") { result in
            if case .failure = result { info = "Export impossible." }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            do {
                let url = try result.get()
                let scoped = url.startAccessingSecurityScopedResource()
                defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                let handle = try FileHandle(forReadingFrom: url)
                defer { try? handle.close() }
                let data = try handle.read(upToCount: 131073) ?? Data()
                edit("Import terminé. Les nouvelles règles sont inactives.") { try $0.merge(data) }
            } catch { info = "Lecture impossible." }
        }
    }
}
