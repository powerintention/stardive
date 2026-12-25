import SwiftUI
import AgentLoop
import RunnerClient
import StardiveProtocol

struct PIFeedbackView: View {
    @EnvironmentObject private var session: SessionController
    let brief: PIBrief
    @AppStorage("pi.recentVotes") private var saved = Data()
    @State private var app = "com.apple.mobilesafari"
    @State private var scan:Task<Void,Never>?
    @State private var status = ""
    var votes:[PIVote] { (try? JSONDecoder().decode([PIVote].self,from:saved)) ?? [] }
    func record(_ r:PIReceipt,_ yes:Bool) {
        let next = votes.filter { $0.receipt.attempt != r.attempt } + [PIVote(r,yes)]
        if let d = try? JSONEncoder().encode(Array(next.suffix(200))) {
            saved = d
            app = r.host
            status = "Avis enregistré. Un seul vote par essai."
        }
    }
    func score(_ date:Date) -> PIScore {
        let m = ACTMoment(date)
        return PIScore(votes,brief:brief,slot:m.concordant && m.ms != nil ? (m.bh ?? 0) : 0,host:app)
    }
    var body: some View {
        Section("Master · intention et résultat") {
            if let r = session.piReceipt {
                Text("Dernier essai · BH \(r.slot) · \(r.host)")
                Text("Était-ce la bonne intention à cet instant ?")
                HStack {
                    Button("Oui") { record(r,true) }
                    Spacer()
                    Button("Non") { record(r,false) }
                }.buttonStyle(.bordered).disabled(scan != nil)
            }
            Picker("App du contrôle",selection:$app) {
                ForEach(VideoBook.apps,id:\.self) { id in Text(VideoBook.title(id)).tag(id) }
            }.disabled(scan != nil)
            TimelineView(.periodic(from:.now,by:5)) { t in
                let s = score(t.date)
                Text("\(s.positive) oui sur \(s.count) · score lissé \(Int(s.value*100)) %")
                if scan == nil {
                    Button("Surveiller 60 s sans Talk") { begin() }
                        .disabled(!s.ready || !session.localOnly || !session.canConfigure)
                } else {
                    Button("Arrêter") { scan?.cancel(); status = "Arrêt demandé." }
                }
            }
            Text("Même chemin, cible, app et BH. Score = (oui + 1) / (avis + 2), 30 avis récents maximum. Dès 90 % avec 8 avis minimum et dernier avis positif. Hors BH et jours libres exclus. Les 200 derniers avis avec leurs bilans restent sur cet appareil.")
            Text("Après activation, placez l’app choisie au premier plan sous 5 s. Contrôle iCTRL des libellés sans image ni geste. Arrêt dès détection, changement de contexte ou expiration. Gardez Stardive visible sur iPad.")
            Text(status)
            Button("Effacer les avis locaux",role:.destructive) { confirm = true }.disabled(scan != nil)
                .confirmationDialog("Effacer tous les avis de mission ?",isPresented:$confirm) {
                    Button("Effacer les avis",role:.destructive) { saved = Data(); status = "" }
                }
        }.onDisappear { scan?.cancel() }
    }
    @State private var confirm = false
    func begin() {
        let start = Date()
        let attempt = UUID()
        let slot = ACTMoment(start).bh
        status = "Placement de la fenêtre · 5 s"
        scan = Task { @MainActor in
            defer { scan = nil }
            guard let stored = SecretStore.get(.runner),let key = try? JSONDecoder().decode(RunnerCredentials.self,from:Data(stored.utf8)) else { status = "Appairage absent."; return }
            let phone = RunnerClient(credentials:key)
            func active() -> Bool {
                !Task.isCancelled && session.canConfigure && session.localOnly && session.piBrief == brief &&
                ACTMoment(Date()).bh == slot && score(Date()).ready && (0..<60).contains(Date().timeIntervalSince(start))
            }
            do {
                for n in 1...12 {
                    try await Task.sleep(nanoseconds:5_000_000_000)
                    guard active() else { status = "Fin ou contexte modifié."; return }
                    let screen = try await phone.observe(includeImage:false)
                    guard active(), screen.appBundleID.lowercased() == app,
                        let seen = PINavigator.see(screen,brief:brief) else { status = "Fin · contexte indisponible."; return }
                    session.piReceipt = PIReceipt(brief,date:start,seen:seen,gestures:0,calls:0,engine:"Local",host:app,attemptID:attempt)
                    status = seen ? "Cible détectée." : "Contrôle \(n) · cible non détectée."
                    if seen { return }
                }
            } catch { status = Task.isCancelled ? "Arrêté." : "Contrôle interrompu." }
        }
    }
}
