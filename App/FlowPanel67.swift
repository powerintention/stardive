// Visible only inside the native app. No system-wide keyboard or floating window.
import SwiftUI
import RunnerClient

struct FlowAccess67:View {
    @ObservedObject var flow:NativeFlow67
    @ObservedObject var reader:PIReader
    @State private var opened=false
    var body:some View {
        Button(flow.active ? "● FloW":"FloW"){opened=true}
            .keyboardShortcut("f",modifiers:[.command,.shift])
            .sheet(isPresented:$opened){FlowPanel67(flow:flow,reader:reader)}
    }
}

private struct FlowPanel67:View {
    @EnvironmentObject var session:SessionController
    @Environment(\.dismiss) var dismiss
    @ObservedObject var flow:NativeFlow67
    @ObservedObject var reader:PIReader
    @State private var source="Safari"
    @State private var goal=""
    @State private var code=""
    @State private var operation="mark"
    @State private var assisted=true
    @State private var q=""
    @State private var window=0
    @State private var erase=false
    @State private var sent=""
    @State private var note=""
    @State private var tab=0
    private var rows:[PIFlow67.Entry] {
        flow.book.search(q,after:window==0 ? .distantPast:Date().addingTimeInterval(-Double(window)*60))
    }
    private var export:String {
        rows.map{$0.date.ISO8601()+" · "+$0.source+"\n"+$0.body}.joined(separator:"\n\n")
    }
    var body:some View {
        NavigationStack {
            List {
                Section {
                    Text(flow.status).font(.headline)
                    Text(flow.stats).font(.caption).foregroundStyle(.secondary)
                    if flow.waiting {Button("Valider le geste"){flow.approve()}.keyboardShortcut(.return,modifiers:[.command])}
                    if flow.active || flow.analyzing {
                        Button("Pause FloW",role:.destructive){flow.stop()}.keyboardShortcut(".",modifiers:[.command])
                    }
                    if session.linked57 {
                        Button("STOP iCTRL et micro",role:.destructive){flow.stop();Task{await session.stop()}}
                    } else {Text("Active Pilote iPad · iCTRL en mode local dans la Master pour lire l’écran et agir.").font(.footnote)}
                    Picker("Panneau",selection:$tab){
                        Text("Veille").tag(0);Text("Vidéo").tag(1);Text("Mémoire").tag(2)
                    }.pickerStyle(.segmented)
                }
                if tab==0 {watch}
                if tab==1 {video}
                if tab==2 {memory}
            }.navigationTitle("FloW  ·  67").navigationBarTitleDisplayMode(.inline)
            .toolbar{ToolbarItem(placement:.confirmationAction){Button("Fermer"){dismiss()}}}
            .onAppear{source=flow.book.source;goal=flow.book.goal}
            .confirmationDialog("Effacer le carnet FloW et la veille ?",isPresented:$erase){
                Button("Tout effacer dans FloW",role:.destructive){flow.wipe();goal="";q="";note="";sent="";code=""}
            }
        }
    }
    private var watch:some View {
        Section("Intention · lecture seule"){
            Picker("App visible",selection:$source){
                ForEach(PIFlow67.sources.keys.sorted(),id:\.self){name in Text(name).tag(name)}
            }
            TextField("Ex. mémoire locale",text:$goal)
            Text("Deux lectures espacées de 350 ms, puis environ 15 s de repos. Deux mots communs ou le seul mot demandé. Un extrait stable de 420 caractères maximum par cycle.").font(.footnote)
            Toggle("Conserver sur cet appareil",isOn:$flow.remember)
            Text("Désactiver efface le fichier. Les extraits restent en mémoire vive jusqu’à effacement.").font(.caption)
            Button("Nouvelle veille · \(reader.hours58) h max"){
                session.launch67("watch",goal:goal,source:source)
            }.disabled(!session.linked57 || flow.active || PIFlow67.words(goal).isEmpty)
            if let end=flow.book.cutoff {
                Text(flow.book.source+" · "+flow.book.goal+"\nÉchéance "+end.formatted()).font(.footnote)
                Button("Reprendre sans prolonger"){session.launch67("resume")}.disabled(!session.linked57 || flow.active || !flow.book.valid(at:Date()))
            }
            Text("L’écran actif est interrogé. Seuls les extraits de l’app choisie sont retenus. Pas d’accès aux onglets cachés. Le système peut suspendre la session.").font(.caption)
        }
    }
    private var video:some View {
        Section("Safari · FloW 131"){
            Text("Arme la vidéo dans Safari. Reviens ici, indique son code à usage unique et choisis le même geste.").font(.footnote)
            TextField("6 chiffres",text:$code).keyboardType(.numberPad)
            Picker("Geste",selection:$operation){
                Text("Repère").tag("mark");Text("Étude 5 s").tag("study")
            }.pickerStyle(.segmented)
            Toggle("Validation vocale",isOn:$assisted)
            Text(assisted ? "Dès que Safari affiche le bouton, dis « Pilote valide Flow » dans les 20 s." : "Autorisation unique au lancement. Un seul toucher.").font(.caption)
            Button(assisted ? "Vérifier puis attendre":"Déléguer ce geste"){
                session.launch67(assisted ? "assist":"once",code:code,action:operation)
                code=""
            }.disabled(!session.linked57 || flow.active || code.utf8.count != 6 || !code.utf8.allSatisfy{(48...57).contains($0)})
            Text("Commande d’arrêt · Pilote stop. Si la vidéo a déjà reçu le geste, touche aussi Stop dans Safari.").font(.caption)
        }
    }
    private var memory:some View {
        Group {
            Section("Carnet · \(flow.book.entries.count)/256"){
                Toggle("Conserver sur cet appareil",isOn:$flow.remember)
                Text("Fichier local protégé, exclu de la sauvegarde. Désactiver supprime ce fichier.").font(.caption)
                TextField("Note personnelle",text:$note,axis:.vertical)
                Button("Garder dans FloW"){flow.note(note);note=""}.disabled(note.isEmpty)
                TextField("Filtrer ou poser une question",text:$q,axis:.vertical)
                Picker("Période",selection:$window){
                    Text("Tout").tag(0);Text("10 min").tag(10);Text("2 h").tag(120);Text("24 h").tag(1440)
                }.pickerStyle(.segmented)
                Text("Question sur tout le carnet · les passages écartés sont ignorés. Le filtre ci-dessus s’applique à la liste et au partage.").font(.caption)
                HStack{
                    Button("Extrait"){flow.consult(q,model:false)}
                    Button("Apple"){flow.consult(q,model:true)}
                    Button("GGUF"){flow.consult(q,model:true,gguf:true)}
                }.buttonStyle(.bordered).disabled(q.isEmpty || flow.analyzing)
                if flow.analyzing {ProgressView("Lecture locale")}
                if !flow.queryResult.isEmpty {Text(flow.queryResult).textSelection(.enabled)}
                if !rows.isEmpty {ShareLink(item:export){Text("Partager la sélection · \(rows.count)")}}
                if !sent.isEmpty {Text(sent).font(.caption)}
                Button("Effacer le carnet",role:.destructive){erase=true}
            }
            ForEach(rows){item in
                VStack(alignment:.leading,spacing:8) {
                    Text(item.source+" · "+item.date.formatted()).font(.caption).foregroundStyle(.secondary)
                    Text(item.body).textSelection(.enabled)
                    HStack {
                        Button(item.accepted==true ? "✓ Utile":"Utile"){flow.rate(item.id,true)}
                        Button(item.accepted==false ? "✓ Écarté":"Écarter"){flow.rate(item.id,false)}
                        Button("Vers le fil"){
                            Task{let ok=await reader.share67(item.source+" · "+item.date.ISO8601()+"\n"+item.body)
                                sent=ok ? "Ajouté au fil de la Master." : "Ouvre la Master 131 au premier plan."}
                        }.disabled(!reader.ready)
                    }.buttonStyle(.borderless).font(.footnote)
                }.swipeActions{Button("Supprimer",role:.destructive){flow.remove(item.id)}}
            }
        }
    }
}
