import AgentLoop
import SwiftUI
import UIKit
import UniformTypeIdentifiers

@MainActor final class ACTMission: ObservableObject {
    @Published var paused=UserDefaults.standard.bool(forKey:"act.paused") {
        didSet { UserDefaults.standard.set(paused,forKey:"act.paused"); pending=nil }
    }
    @Published var timerAllowed=UserDefaults.standard.object(forKey:"act.timerAllowed") as? Bool ?? true {
        didSet { UserDefaults.standard.set(timerAllowed,forKey:"act.timerAllowed"); pending=nil }
    }
    @Published var linksAllowed=UserDefaults.standard.bool(forKey:"act.linksAllowed") {
        didSet { UserDefaults.standard.set(linksAllowed,forKey:"act.linksAllowed"); pending=nil }
    }
    var gates:ACTGates { ACTGates(paused:paused,timer:timerAllowed,links:linksAllowed) }
    func pauseAll() {
        paused=true
        record("Missions ACT suspendues · nouvelles actions bloquées")
    }
    @Published var note = ""
    @Published var pending:ACTRule?
    @Published var until:Date? = UserDefaults.standard.object(forKey:"act.timer") as? Date {
        didSet { UserDefaults.standard.set(until,forKey:"act.timer") }
    }
    @Published var attempt:ACTAttempt? = UserDefaults.standard.data(forKey:"act.last").flatMap { try? JSONDecoder().decode(ACTAttempt.self,from:$0) } {
        didSet {
            if let attempt { UserDefaults.standard.set(try? JSONEncoder().encode(attempt),forKey:"act.last") }
            else { UserDefaults.standard.removeObject(forKey:"act.last") }
        }
    }
    func feedback(_ success:Bool) {
        guard let a=attempt else { return }
        let current=Self.read(a.slot)
        let revised=a.revised(current,success:success)
        if current != revised { Self.save(revised,a.slot) }
        let outcome=success ? "réussite déclarée" : "échec déclaré"
        record(a.key+" · "+a.rule.title+" · "+outcome+(current != revised ? " · retour en aperçu" : ""))
        attempt=nil
    }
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
        let reason=r.blocked(at:t,battery:battery,used:used) ?? gates.restriction(r)
        if practice { note="Simulation · "+description+" · "+(reason ?? "possible"); return }
        if let reason { note=(r.title.isEmpty ? "" : description+"\n")+reason; return }
        guard UIApplication.shared.applicationState == .active else { note="Revenez dans Stardive et redemandez ACT."; return }
        if r.permission == 1 && !confirmed {
            created=date; pendingKey=t.key; pending=r; note=description; return
        }
        let entry=ACTAttempt(slot:t.bh ?? 0,rule:r,key:t.key)
        if let url=r.destination {
            executing=true
            UIApplication.shared.open(url,options:[:]) { ok in
                Task { @MainActor in
                    self.executing=false
                    self.attempt=entry
                    if ok { UserDefaults.standard.set(t.key,forKey:"act.used") }
                    self.record(description+(ok ? " · ouverture acceptée par iPadOS" : " · ouverture refusée"))
                }
            }
        } else {
            attempt=entry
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
            if model.paused { Text("Missions suspendues · reprise dans ACT TIME Live").foregroundStyle(.orange) }
            else if model.pending != nil || model.attempt != nil || !model.note.isEmpty {
                Button("Suspendre les missions ACT") { model.pauseAll() }
            }
            if !model.note.isEmpty { Text(model.note).font(.callout) }
            if let rule=model.pending {
                if !rule.link.isEmpty { Text(rule.link).font(.caption) }
                Button("Confirmer dans les 30 s") { model.run(.now,practice:false,confirmed:true) }.buttonStyle(.borderedProminent)
                Button("Annuler") { model.cancel() }
            }
            if let a=model.attempt {
                Text("Dernier résultat à préciser · "+a.rule.title).font(.footnote)
                HStack {
                    Button("Réussi") { model.feedback(true) }
                    Button("Échec") { model.feedback(false) }
                }.buttonStyle(.bordered)
                Text("Un échec remet cette règle en aperçu si elle n’a pas changé.").font(.caption)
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
        Section("Autorisations ACT") {
            Text("Capacités disponibles · \(model.gates.count)/2").font(.headline)
            Toggle("Minuteurs locaux",isOn:$model.timerAllowed)
            Toggle("Ouverture de liens HTTPS",isOn:$model.linksAllowed)
            if model.paused {
                Button("Reprendre les missions ACT") { model.paused=false; model.cancel() }
            } else {
                Button("Suspendre les missions ACT") { model.pauseAll() }
            }
            Text("« Pilote, pause ACT » suspend les prochains lancements et annule la demande en attente. Seule la reprise manuelle les rétablit. Un minuteur déjà lancé continue.").font(.footnote)
        }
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
        ACTSimulation(slot:slot,draft:draft,gates:model.gates)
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

private struct ACTSimulation:View {
    let slot:Int
    let draft:ACTRule
    let gates:ACTGates
    @State private var date=Date.now
    @State private var power=80
    var body:some View {
        Section("Simuler ce brouillon · aucun geste") {
            DatePicker("Instant à Paris",selection:$date)
                .environment(\.timeZone,TimeZone(identifier:"Europe/Paris")!)
            Stepper("Batterie · \(power) %",value:$power,in:0...100,step:5)
            let t=ACTMoment(date)
            Text(t.label+"\n"+t.range).font(.footnote)
            if t.bh != slot { Text("Créneau différent de la BH choisie.") }
            else if let reason=draft.blocked(at:t,battery:power,used:false) ?? gates.restriction(draft) { Text(reason) }
            else { Text(draft.permission == 1 ? "Confirmation nécessaire" : "Action autorisée sur demande") }
            Text("Suppose un premier essai au premier plan. La simulation ne touche ni au journal ni aux permissions.").font(.caption)
        }
    }
}
