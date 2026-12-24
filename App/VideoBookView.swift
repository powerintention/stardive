import AgentLoop
import SwiftUI
import UniformTypeIdentifiers

private struct BookFile: FileDocument {
    static let lines = UTType(filenameExtension: "jsonl") ?? .plainText
    static var readableContentTypes: [UTType] { [.json, lines] }
    init(data: Data) { self.data = data }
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
    @State private var training = false
    @State private var document: BookFile?
    @State private var clearing = false

    private func edit(_ message: String = "", _ change: (inout VideoBook) throws -> Void) {
        do { book = try VideoStore.shared.update(change); info = message }
        catch { info = "Opération refusée. Vérifiez le format, les doublons et les limites." }
    }

    var body: some View {
        Form {
            Section("Mémoire PI 1.5") {
                Text("En mode vidéo, dans Safari ou YouTube, dites « Pilote, quand je dis cinéma je veux plein écran ». Activez ensuite la proposition ici. Dites « Pilote, cinéma » quand le bouton est visible.")
                Text("Dans Notes, Fichiers ou Notion, essayez « Pilote, quand je dis suite je veux descendre ». Le défilement se fait seul, clavier fermé.")
                Text("Les expressions enregistrées sont réservées dans le mode vidéo. Seuls les raccourcis personnalisés sont suivis ici. Un échec signalé désactive la règle.")
                if !info.isEmpty { Text(info).foregroundStyle(.orange) }
                Button("Actualiser") { edit { _ in } }
            }
            Section("Créer un raccourci") {
                Picker("Application", selection: $app) {
                    ForEach(VideoBook.apps, id: \.self) { id in Text(VideoBook.title(id)).tag(id) }
                }
                TextField("Expression sans Pilote", text: $phrase)
                ForEach(VideoBook.options(app), id: \.self) { step in
                    Button(steps.contains(step) ? "Retirer · " + step : "Ajouter · " + step) {
                        if steps.contains(step) { steps.removeAll { $0 == step } }
                        else if VideoBook.navigation.contains(step) { steps = [step] }
                        else { steps.removeAll { VideoBook.navigation.contains($0) }; steps.append(step) }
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
                            Text(VideoBook.title(rule.app) + " · " + rule.steps.joined(separator: " → "))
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
                    if info.isEmpty { training = false; document = try? BookFile(book); exporting = document != nil }
                }
                Text("JSONL en clair · une ligne par règle active avec au moins une réussite confirmée et aucun échec. Vérifiez vos expressions avant tout partage.")
                Button("Exporter les exemples JSONL") {
                    edit { _ in }
                    guard info.isEmpty else { return }
                    guard let data = try? book.dataset(), !data.isEmpty else {
                        info = "Aucun exemple admissible. Confirmez d’abord un essai réussi."
                        return
                    }
                    training = true
                    document = BookFile(data: data)
                    exporting = true
                }
                Button("Effacer la mémoire", role: .destructive) { clearing = true }
            }
            Section("100 derniers essais") {
                ForEach(book.events) { e in
                    if let r = book.rules.first(where: { $0.id == e.rule }) {
                        VStack(alignment: .leading) {
                            Text(r.phrase + " · " + VideoBook.title(r.app))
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
        .onChange(of: app) { _, _ in steps = [] }
        .onAppear { edit { _ in } }
        .confirmationDialog("Effacer les règles et les retours ?", isPresented: $clearing) {
            Button("Tout effacer", role: .destructive) { edit { $0 = VideoBook() } }
        }
        .fileExporter(isPresented: $exporting, document: document, contentType: training ? BookFile.lines : .json, defaultFilename: training ? "Exemples-PI.jsonl" : "Stardive-PI") { result in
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
