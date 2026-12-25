import SwiftUI
import RunnerClient

struct PIConnectionView: View {
    @EnvironmentObject private var session: SessionController
    @State private var status = ""
    @State private var busy = false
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