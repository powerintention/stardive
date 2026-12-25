import StardiveProtocol
import SwiftUI
import RunnerClient
import AgentLoop

struct PIConnectionView: View {
    @EnvironmentObject private var session: SessionController
    @State private var status = ""
    @State private var busy = false
    @AppStorage("piCinema") private var cinema = false
    @AppStorage("piFind") private var find = false
    @AppStorage("piFindCap") private var cap = 4
    @AppStorage("piSparse") private var sparse = false
    @State private var trial: Task<Void,Never>?
    @State private var report = ""
    var body: some View {
        Form {
            if session.localOnly {
                Section("Isoler le microphone") {
                    Toggle("Essai vocal sans iCTRL",isOn:$session.piPractice).disabled(!session.canConfigure)
                    Text("Talk affiche la transcription traitée sans envoyer de geste. Vision limitée au texte pendant cet essai. Désactivez ce réglage pour piloter l’écran.")
                }
            }
            Section("iCTRL · accès local") {
                Button("Tester sans geste ni microphone") {
                    busy = true
                    status = "Vérification du service local…"
                    Task {
                        defer { busy = false }
                        do {
                            var request = URLRequest(url:URL(string:"http://127.0.0.1:8200/whoami")!,timeoutInterval:4)
                            request.cachePolicy = .reloadIgnoringLocalCacheData
                            let (_,response) = try await URLSession.shared.data(for:request)
                            guard (response as? HTTPURLResponse)?.statusCode == 200 else {
                                status = "Réponse inattendue sur le port 8200."; return
                            }
                            guard let stored = SecretStore.get(.runner), let key = try? JSONDecoder().decode(RunnerCredentials.self,from:Data(stored.utf8)) else {
                                status = "Service accessible · lancez Talk pour l’appairage."; return
                            }
                            status = "Service accessible · vérification de device_info…"
                            do {
                                _ = try await RunnerClient(credentials:key).call("device_info",timeout:8)
                                status = "iCTRL répond · appairage reconnu."
                            } catch { status = "Service accessible · device_info en échec. \(error.localizedDescription)" }
                        } catch { status = "Service inaccessible. Relancez iCTRLUITests-Runner et réessayez." }
                    }
                }.disabled(busy || !session.canConfigure)
                Text(status)
            }
            NavigationLink("Master · missions PILOES") { PIBriefView() }.disabled(!session.canConfigure)
            PIMissionSettings().disabled(!session.canConfigure)
            Section("Recherche locale · texte à l’écran") {
                Toggle("Chercher par défilement",isOn:$find)
                Stepper("Limite · \(cap) gestes",value:$cap,in:1...8)
                Text("En Local uniquement, dites « Pilote, cherche plus bas ACT TIME » ou « Pilote, cherche plus haut budget ». Safari, YouTube, Notes, Fichiers et Notion. Recherche parmi les libellés accessibles, sans ouvrir de résultat. Arrêt si une vue se répète. Vérifiez le sens du défilement avant usage.")
            }.disabled(!session.canConfigure)
            Section("Mission cinéma · Safari et YouTube") {
                Toggle("Enchaîner et vérifier en local",isOn:$cinema).disabled(!session.canConfigure)
                Text("Au prochain Talk en Local uniquement, affichez les commandes d’un seul lecteur. Dites « Pilote, pause puis plein écran » ou « Pilote, lecture puis plein écran ». Deux gestes maximum. Vérification des libellés sans image après chaque appui. Si les commandes disparaissent, réaffichez-les et répétez la demande.")
            }
            PISignalLab().disabled(busy || trial != nil || !session.canConfigure)
            Section("Laboratoire · plein écran") {
                Toggle("Lecture légère · Pilote local",isOn:$sparse).disabled(!session.canConfigure)
                Text("Au prochain Talk local, évite l’image lors des premières lectures ordinaires. Les contrôles de stabilité et la vision peuvent encore en demander.")
                Text("Essai séparé avec une capture locale et ses éléments. Choisissez une vidéo sans données privées et affichez les boutons. Aucune action, aucun envoi externe. Si iPadOS suspend Stardive, le test peut être retardé.")
                if trial != nil {
                    Button("Annuler") { trial?.cancel(); report = "Annulé" }
                } else {
                    Button("Comparer dans 5 s · lecture seule") {
                        trial = Task { @MainActor in
                            defer { trial = nil }
                            guard let stored = SecretStore.get(.runner), let key = try? JSONDecoder().decode(RunnerCredentials.self,from:Data(stored.utf8)) else {
                                report = "Appairage absent."; return
                            }
                            report = "Placez Safari ou YouTube au premier plan."
                            let start = Date()
                            do {
                                try await Task.sleep(nanoseconds:5_000_000_000)
                                guard session.canConfigure, Date().timeIntervalSince(start) < 7 else { report = "Essai expiré."; return }
                                let screen = try await RunnerClient(credentials:key).observe(includeImage:true)
                                try Task.checkCancellation()
                                report = try VideoSpeech.trial(screen)
                            } catch { report = Task.isCancelled ? "Annulé" : "Lecture impossible · vérifiez iCTRL." }
                        }
                    }.disabled(busy || !session.canConfigure)
                }
                Text(report)
            }.onDisappear { trial?.cancel() }
            Section("Défilement local") {
                Picker("Orientation",selection:$session.piRotation) {
                    Text("Standard").tag(0)
                    Text("Paysage A").tag(1)
                    Text("Paysage B").tag(2)
                }.disabled(!session.canConfigure)
                Text("Si « descends » déplace la page horizontalement, essayez Paysage A puis B si le sens est inversé. Relancez Talk après chaque choix. Revenez à Standard en portrait.")
            }
        }.navigationTitle("Diagnostic")
    }
}