import AgentLoop
import SwiftUI
import UIKit
import UniformTypeIdentifiers

@MainActor final class ACTMission: ObservableObject {
    @Published var note = ""
    @Published var pending:ACTRule?
    @Published var until:Date?
    @Published var history = UserDefaults.standard.stringArray(forKey:"act.events") ?? []
    private var created = Date.distantPast
    private var pendingKey = ""
    private var executing = false
    static func read(_ bh:Int) -> ACTRule {
        guard let data=UserDefaults.standard.data(forKey:"act.rule.\(bh)") else { return ACTRule() }
        return (try? JSONDecoder().decode(ACTRule.self,from:data)) ?? ACTRule()
    }
    static func save(_ r:ACTRule,_ bh:Int) {
        UserDefaults.standard.set(try? JSONEncoder().encode(r),forKey:"act.rule.\(bh)")
    }
    func cancel() { pending=nil; note="" }
    func record(_ message:String) {
        note=message
        history=Array(([Date.now.formatted(date:.abbreviated,time:.standard)+" · "+message]+history).prefix(50))
        UserDefaults.standard.set(history,forKey:"act.events")
    }
    func run(_ date:Date, practice:Bool, confirmed:Bool=false) {
        guard !executing else { return }
        let t=ACTMoment(date)
        let r=Self.read(t.bh ?? 0)
        if confirmed {
            guard pending == r, date.timeIntervalSince(created) >= 0, date.timeIntervalSince(created) < 30, pendingKey == t.key else {
                pending=nil; note="Proposition expirée ou modifiée. Redemandez ACT."; return
            }
        }
        pending=nil
        let device=UIDevice.current
        device.isBatteryMonitoringEnabled=true
        let battery=Int((device.batteryLevel*100).rounded())
        let used=UserDefaults.standard.string(forKey:"act.used") == t.key
        let target = r.link.isEmpty ? "Minuteur local" : (r.destination?.host ?? "Lien invalide")
        let description = "\(r.title) · \(r.node) · \(r.minutes) min · \(target)"
        let reason=r.blocked(at:t,battery:battery,used:used)
        if practice { note="Simulation · "+description+" · "+(reason ?? "possible"); return }
        if let reason { note=(r.title.isEmpty ? "" : description+"\n")+reason; return }
        guard UIApplication.shared.applicationState == .active else { note="Revenez dans Stardive et redemandez ACT."; return }
        if r.permission == 1 && !confirmed {
            created=date; pendingKey=t.key; pending=r; note=description; return
        }
        if let url=r.destination {
            executing=true
            UIApplication.shared.open(url,options:[:]) { ok in
                Task { @MainActor in
                    self.executing=false
                    if ok { UserDefaults.standard.set(t.key,forKey:"act.used") }
                    self.record(description+(ok ? " · ouverture acceptée par iPadOS" : " · ouverture refusée"))
                }
            }
        } else {
            until=date.addingTimeInterval(Double(r.minutes*60))
            UserDefaults.standard.set(t.key,forKey:"act.used")
            record(description+" · démarré")
        }
    }
}

struct ACTMissionStatus:View {
    @ObservedObject var model:ACTMission
    var body:some View {
        VStack(alignment:.leading,spacing:8) {
            if !model.note.isEmpty { Text(model.note).font(.callout) }
            if let rule=model.pending {
                if !rule.link.isEmpty { Text(rule.link).font(.caption) }
                Button("Confirmer dans les 30 s") { model.run(.now,practice:false,confirmed:true) }.buttonStyle(.borderedProminent)
                Button("Annuler") { model.cancel() }
            }
            if let end=model.until {
                TimelineView(.periodic(from:.now,by:1)) { c in
                    if c.date < end { Text(end,style:.timer).font(.title2.monospacedDigit()) }
                    else { Text("Temps écoulé · bilan à faire") }
                }
                Button("Clore le minuteur") { model.until=nil; model.record("Minuteur clos") }
            }
        }
    }
}

struct ACTMissionEditor:View {
    @ObservedObject var model:ACTMission
    @State private var slot=ACTMoment(.now).bh ?? 1
    @State private var draft=ACTRule()
    @State private var saved=false
    @State private var importing=false
    @State private var exporting=false
    @State private var result=""
    @State private var proposal:ACTPlan?
    @State private var document=ACTDocument()
    var body:some View {
        Section("Mission par Bi-Hour") {
            Picker("Créneau",selection:$slot) {
                ForEach(1...8,id:\.self) { i in Text("\(4+i*2)–\(6+i*2) h · "+ACTMoment.meanings[i-1]).tag(i) }
            }
            TextField("Intention · ex. préparer HOME",text:$draft.title)
            TextField("Chemin · FMW / RING / BROCH / INTER / Node",text:$draft.node)
            Stepper("Durée · \(draft.minutes) min",value:$draft.minutes,in:1...120)
            Stepper("Batterie mini · \(draft.floor) %",value:$draft.floor,in:0...100,step:5)
            TextField("Lien HTTPS ou vide pour minuteur",text:$draft.link).autocorrectionDisabled().textInputAutocapitalization(.never)
            Picker("Autorisation",selection:$draft.permission) {
                Text("Aperçu").tag(0); Text("Confirmer").tag(1); Text("Automatique sur demande").tag(2)
            }
            Text("Local uniquement · au premier plan · une action par BH et par jour après la commande. Ouvrir un lien peut accéder au réseau. Le minuteur visuel ne déclenche aucune alarme.").font(.footnote)
            Button(saved ? "Enregistré" : "Enregistrer cette BH") {
                ACTMission.save(draft,slot); saved=true; model.cancel()
            }.disabled(!draft.link.isEmpty && draft.destination == nil)
        }.onAppear { draft=ACTMission.read(slot) }
        .onChange(of:slot) { _,v in draft=ACTMission.read(v); saved=false }
        .onChange(of:draft) { _,_ in saved=false }
        exchange
        Section("Journal sur cet appareil · 50 entrées") {
            if !model.history.isEmpty {
                ShareLink(item:model.history.joined(separator:"\n")) { Text("Partager le journal · contient vos intentions") }
            }
            ForEach(Array(model.history.enumerated()),id:\.offset) { _,entry in Text(entry).font(.footnote) }
        }
    }
}
private struct ACTDocument:FileDocument {
    static var readableContentTypes:[UTType] { [.json] }
    var data=Data()
    init() {}
    init(configuration:ReadConfiguration) throws { data=configuration.file.regularFileContents ?? Data() }
    func fileWrapper(configuration:WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents:data) }
}
extension ACTMissionEditor {
    private var exchange:some View {
        Section("Master · piloes.act.v1") {
            Button("Exporter le brouillon JSON sans autorisation") {
                do {
                    document.data=try ACTPlan(bh:slot,rule:draft).data()
                    _=try ACTPlan.preview(document.data)
                    exporting=true
                } catch { result="Vérifiez le titre, le chemin et le lien." }
            }.fileExporter(isPresented:$exporting,document:document,contentType:.json,defaultFilename:"ACT-BH\(slot)") { response in
                if case .success = response { result="Export enregistré" }
                else { result="Export interrompu" }
            }
            Button("Lire une proposition JSON") { proposal=nil; result=""; importing=true }
                .fileImporter(isPresented:$importing,allowedContentTypes:[.json]) { selection in
                    do {
                        let url=try selection.get()
                        let scope=url.startAccessingSecurityScopedResource()
                        defer { if scope { url.stopAccessingSecurityScopedResource() } }
                        let handle=try FileHandle(forReadingFrom:url)
                        defer { try? handle.close() }
                        proposal=try ACTPlan.preview(handle.read(upToCount:16385) ?? Data())
                    } catch { result="Import interrompu ou JSON invalide. Aucune modification." }
                }
            if let p=proposal {
                Text("BH\(p.bh) · \(p.rule.title) · \(p.rule.minutes) min\n\(p.rule.node)\n\(p.rule.link)").textSelection(.enabled)
                if slot == p.bh {
                    Button("Remplacer le brouillon en aperçu") {
                        draft=p.rule; proposal=nil; saved=false; result="Vérifiez puis enregistrez cette BH."
                    }
                } else { Text("Choisissez la BH\(p.bh) dans le sélecteur pour préparer le brouillon.") }
                Button("Écarter") { proposal=nil }
            }
            if !result.isEmpty { Text(result).font(.footnote) }
        }
    }
}
