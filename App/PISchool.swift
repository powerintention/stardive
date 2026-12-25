import SwiftUI
import AgentLoop
import Vision
import PhotosUI

struct PISchool: View {
    struct Correction:Decodable {
        let text:String
        let node:String
    }
    @AppStorage("piTeaching41") var active = false
    @State private var book = [PILesson]()
    @State private var draft = ""
    @State private var action = "unknown"
    @State private var notice = ""
    @State private var pasted = ""
    @State private var choices = [String]()
    @State private var photo:PhotosPickerItem?
    private static let titles = ["play":"Lecture","pause":"Pause","expand":"Plein écran","up":"Remonter","down":"Descendre","cinema":"Mode cinéma","path":"Parcours Master","unknown":"Aucune action"]
    private static var url:URL { URL.applicationSupportDirectory.appendingPathComponent("pi-lessons41.json") }
    static func rows() -> [PILesson] {
        guard let data=try? Data(contentsOf:url) else { return [] }
        return PILesson.load(String(decoding:data,as:UTF8.self))
    }
    private func write(_ list:[PILesson]) {
        do {
            let folder=Self.url.deletingLastPathComponent()
            try FileManager.default.createDirectory(at:folder,withIntermediateDirectories:true)
            let data = try JSONEncoder().encode(list)
            guard PILesson.load(String(decoding:data,as:UTF8.self)) == list else { notice="Limite de 100 exemples ou doublon.";return }
            var url = Self.url
            try data.write(to:url,options:[.atomic,.completeFileProtection])
            book=list
            var flags=URLResourceValues()
            flags.isExcludedFromBackup=true
            try url.setResourceValues(flags)
            notice="Enregistré · pris en compte au prochain Talk local."
        } catch { notice=error.localizedDescription }
    }
    private func inspect() {
        let key=PILesson.key(draft)
        if let hit=book.first(where:{$0.phrase==key}) {
            notice="Exact · "+(Self.titles[hit.label] ?? hit.label)
        } else {
            let hits=PILesson.nearby(draft,book)
            notice=hits.isEmpty ? "Aucune proximité suffisante." : "Exemples voisins pour GGUF\n"+hits.map{$0.phrase+" → "+$0.label}.joined(separator:"\n")
        }
    }
    var body: some View {
        Form {
            Section("Apprentissage local") {
                Toggle("Utiliser mes exemples",isOn:$active)
                Text("Dites Pilote puis la phrase exacte. Les exemples proches aident GGUF pour les demandes simples. Activez Missions locales et pointeur pour les parcours et le cinéma.")
                Text("Seule la phrase corrigée et son action sont enregistrées. Retirez les informations privées.")
            }
            Section("Message ou correction") {
                TextField("Phrase sans Pilote",text:$draft,axis:.vertical)
                Picker("Résultat",selection:$action) {
                    ForEach(Self.titles.keys.sorted(),id:\.self) { k in Text(Self.titles[k] ?? k).tag(k) }
                }
                Button("Comparer sans geste") { inspect() }
                Button("Enregistrer ou remplacer cette phrase") {
                    guard let lesson=PILesson(draft,action) else { notice="Simplifiez la phrase, sans préfixe, négation ou ordre composé. Pour un refus, choisissez Aucune action.";return }
                    write(book.filter{$0.phrase != lesson.phrase}+[lesson])
                }
                Text(notice).foregroundStyle(.secondary)
            }
            Section("Capture ou Master") {
                PhotosPicker("Lire une capture",selection:$photo,matching:.images)
                    .task(id:photo) {
                        guard let item=photo else { return }
                        choices=[]
                        do {
                            guard let data=try await item.loadTransferable(type:Data.self), data.count < 25000000 else { notice="Image indisponible ou trop lourde.";return }
                            let lines=try await Task.detached {
                                let req=VNRecognizeTextRequest()
                                req.recognitionLanguages=["fr-FR","en-US"]
                                try VNImageRequestHandler(data:data,options:[:]).perform([req])
                                return (req.results ?? []).prefix(80).compactMap{$0.topCandidates(1).first?.string}
                            }.value
                            try Task.checkCancellation()
                            choices=lines
                            notice=lines.isEmpty ? "Aucun texte reconnu." : "Choisissez une ligne puis corrigez-la."
                        } catch { if !Task.isCancelled { notice=error.localizedDescription } }
                    }
                TextField("Coller le JSON de la Master",text:$pasted,axis:.vertical).lineLimit(1...3)
                Button("Lire les corrections") {
                    choices=[]
                    guard pasted.utf8.count<500000,let rows=try? JSONDecoder().decode([Correction].self,from:Data(pasted.utf8)),rows.count<=32 else { notice="Export Master invalide.";return }
                    choices=rows.map{$0.text}
                    notice="\(choices.count) propositions · sélectionnez puis vérifiez."
                }
                ForEach(choices.indices,id:\.self) { i in
                    Button(choices[i]) { draft=choices[i];action="unknown";inspect() }
                }
                Button("Effacer les brouillons") { choices=[];photo=nil;pasted="";draft="";notice="" }
            }
            Section("Exemples · \(book.count)/100") {
                ForEach(book,id:\.phrase) { item in
                    Button(item.phrase+" → "+(Self.titles[item.label] ?? item.label)) { draft=item.phrase;action=item.label;inspect() }
                }.onDelete { offsets in var copy=book;copy.remove(atOffsets:offsets);write(copy) }
            }
        }.navigationTitle("Atelier PI").onAppear { book=Self.rows() }
    }
}
