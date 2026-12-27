import SwiftUI
import RunnerClient

struct PIMission72View:View {
    @EnvironmentObject var session:SessionController
    @ObservedObject var flow:NativeFlow67
    @ObservedObject var reader:PIReader
    @State private var useModel=true
    @State private var input=0
    @State private var apps=[String]()
    @State private var steps=1
    @State private var seconds=0
    @State private var consent=false
    @State private var restore=false
    private var ready:Bool {!flow.active && !flow.analyzing && !reader.thinking}
    var body:some View {
        Group {
            Section("1 · Intention et parcours") {
                Text("Dans le bouton bleu de la Master 132, ouvre Path Sequence puis Pas. Après un bilan, la relecture passe à l’étape suivante si elle est disponible.").font(.caption)
                Button("Relire l’étape dans la Master"){Task{await flow.preview72(reader)}}.disabled(!ready)
                if let s=flow.stage72 {
                    Text(s.header).bold()
                    Text(s.identity).font(.caption2)
                    if s.isDraft {Text("E03 · une carte, une phrase. Sélectionne une image du Labo ou la capture iCTRL. En cas de doute, le brouillon est bloqué.").bold()}
                    Text(s.permanent).font(.footnote)
                    Text(s.trail.joined(separator:" → ")+" · "+s.user+" · "+(s.sim ? "horaires libres":"créneaux ACT")).font(.caption)
                    ForEach(Array(s.refs.enumerated()),id:\.offset){ row in Text(row.element).font(.caption).textSelection(.enabled) }
                }
            }
            if let d=flow.draftScroll73 {
                Section("Défilement proposé") {
                    Text(d.source+" · vers le "+d.direction+" · "+d.anchors.joined(separator:" / "))
                    Button("Confirmer cette démonstration"){flow.acceptScroll73()}.disabled(!ready)
                }
            }
            if let d=flow.book.gesture73 {
                Section("Défilement appris") {
                    Text(d.source+" · vers le "+d.direction+" · "+d.anchors.joined(separator:" / "))
                    Button("Oublier le défilement",role:.destructive){flow.forgetScroll73()}.disabled(!ready)
                }
            }
            if flow.stage72 != nil {
                scope.disabled(!ready)
                action.disabled(!ready)
            }
            Section("3 · Retour et reprise") {
                Text(flow.stats72).font(.caption)
                Toggle("Conserver le carnet et la dernière copie",isOn:$flow.remember).disabled(!ready)
                Text("Le carnet partagé peut inclure les textes lus, la consigne et le bilan. L’image reste en mémoire vive. Désactiver la conservation efface le fichier du carnet.").font(.caption)
                if flow.book.checkpoint72 != nil {
                    Button("Restaurer dans un parcours vide"){restore=true}.disabled(!ready)
                        .confirmationDialog("Transmettre le dernier parcours au HTML local de confiance ?",isPresented:$restore){
                            Button("Restaurer en pause"){Task{await flow.restore72(reader)}}
                        }
                }
                ForEach(flow.book.fusion72 ?? []) {r in
                    DisclosureGroup(r.source.header){
                        Text(r.date.formatted()+" · "+r.source.user).font(.caption)
                        Text(r.text).font(.footnote).textSelection(.enabled)
                        if r.novel {Button("Retenir la piste « "+r.terms+" »"){flow.learn72(r)}.disabled(!ready)}
                        ShareLink(item:r.text){Text("Exporter ce bilan")}
                    }
                }
            }
        }
    }
    private var scope:some View {
        Section("2 · Même mission, même GGUF"){
            TextField("Précision facultative pour ce passage",text:$flow.note72,axis:.vertical)
            Toggle("Rechercher puis synthétiser avec le GGUF",isOn:$useModel)
                .onChange(of:useModel){_,v in if !v && (input==1 || input==3){input=0}}
            if useModel {Text(reader.ggufName47).font(.caption)}
            Picker("Contexte",selection:$input){
                Text("Parcours et mémoire").tag(0)
                if useModel && flow.image69 != nil {Text("Image du Labo").tag(1)}
                if session.linked57 {
                    Text("iCTRL · textes visibles").tag(2)
                    Text("Observer mon défilement").tag(4)
                    if flow.book.gesture73 != nil {Text("Rejouer un défilement").tag(5)}
                    if useModel {Text("iCTRL · une image et texte").tag(3)}
                }
            }.onChange(of:input){_,_ in apps=[];steps=1}
            if input==0 {
                Stepper("\(steps) étape(s) maximum",value:$steps,in:1...56)
                if steps>1 {
                    Picker("Entre deux étapes",selection:$seconds){
                        Text("Enchaîner").tag(0);Text("5 secondes").tag(5);Text("30 secondes").tag(30)
                        Text("5 minutes").tag(300);Text("15 minutes").tag(900);Text("1 Bi-Hour").tag(7200)
                    }
                    Text("Le délai réel s’ajoute au traitement. Les créneaux ACT restent prioritaires. En mode temporisé, garde Stardive au premier plan sur secteur. Écran maintenu allumé. Arrêt sur interruption de l’attente.").font(.caption)
                }
            }
            if input>=2 {
                Text("Uniquement en plein écran sur du contenu non sensible. Touche les apps dans l’ordre souhaité. Retour à Stardive après lecture.").font(.caption)
                if input==4 {Text("Sur la page test, attends 3 secondes, fais un petit défilement vertical, puis ne touche plus rien. Deux lignes dont une liée à la recherche doivent rester visibles.")}
                ForEach(input>=4 ? ["Safari","Notes"]:PIFlow67.sources.keys.sorted(),id:\.self){name in
                    Button((apps.firstIndex(of:name).map{String($0+1)+" · "} ?? "+ ")+name){
                        if apps.contains(name) {apps.removeAll{$0==name}}
                        else if input>=3 {apps=[name]} else{apps.append(name)}
                    }
                }
            }
        }
    }
    private var action:some View {
        Section {
            Button(input>=2 ? "Autoriser ce passage iCTRL…":"Lancer la mission locale"){
                if input>=2 {consent=true} else {launch()}
            }.disabled(input>=2 && (apps.isEmpty || !session.linked57))
            .confirmationDialog("Ouverture réelle · "+apps.joined(separator:" → ")+" → Stardive",isPresented:$consent,titleVisibility:.visible){
                Button(input==5 ? "Autoriser un défilement réel unique":(input==3 ? "Ouvrir et analyser une capture":"Ouvrir et lire le texte visible")){launch()}
            }message:{Text("Les extraits et la synthèse rejoignent la Master locale. Une image peut inclure des notifications. Vérifie la liste et la page ouverte.")}
            Text("Avec iCTRL, « Pilote, analyse le parcours » traite une étape relue avec le GGUF sans ouvrir d’app. « Pilote, stop Flow » interrompt la suite.").font(.caption)
        }
    }
    private func launch(){
        session.mission72(reader,count:input==0 ? steps:1,model:useModel,file:input==1,sources:input>=2 ? apps:[],visual:input==3,seconds:input==0 && steps>1 ? seconds:0,gesture:input==4 ? 1:(input==5 ? 2:0))
        apps=[]
    }
}
