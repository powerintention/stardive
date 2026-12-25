import SwiftUI
import AgentLoop

struct PIMissionSettings: View {
    @EnvironmentObject private var session: SessionController
    @AppStorage("piAgent") var enabled = false
    @AppStorage("piNav") var navigate = false
    @AppStorage("piSteps") var steps = 6
    @AppStorage("piDuration") var seconds = 90
    var body: some View {
        Section("Mission · modèle sur cet appareil") {
            PIPocketPanel()
            Toggle("Activer au prochain Talk local",isOn:$enabled)
                .disabled(!enabled && session.piPocket == nil && PIAsset.selected("GGUF").isEmpty)
            Toggle("Autoriser les boutons de navigation",isOn:$navigate)
            Stepper("Gestes · \(steps)",value:$steps,in:1...20)
            Stepper("Durée · \(seconds) s",value:$seconds,in:15...300,step:15)
            Text("Importez un GGUF texte ou choisissez PocketPal. Dites « Pilote, mission trouve budget » ou saisissez la cible pendant Talk. Le moteur de mission utilise votre seuil, indépendamment de l’interprète habituel. Défilement dans une seule app. En option, certains boutons comme Retour, Bibliothèque et Favoris peuvent modifier la vue. Une réponse tardive ne déclenche aucun geste. Stop interrompt la mission, le calcul en cours peut se terminer.")
        }
    }
}

struct PIMissionInput: View {
    @EnvironmentObject private var session: SessionController
    @AppStorage("piAgent") var enabled = false
    @State private var goal = ""
    @State private var launch: Task<Void,Never>?
    @FocusState private var focus: Bool
    var body: some View {
        if enabled {
            if let brief = session.piBrief {
                Button("Master · " + brief.target) { goal = brief.target }
            }
            HStack {
                TextField("Texte à trouver",text:$goal).focused($focus).textFieldStyle(.roundedBorder)
                if launch != nil {
                    Button("Annuler") { launch?.cancel() }
                } else {
                    Button("Dans 5 s") {
                        focus = false
                        let phrase = "mission trouve " + goal
                        launch = Task { @MainActor in
                            defer { launch = nil }
                            let start = Date()
                            do { try await Task.sleep(nanoseconds:5_000_000_000) } catch { return }
                            guard session.isRunning, !Task.isCancelled, Date().timeIntervalSince(start) < 7 else { return }
                            await session.inject(utterance:phrase)
                        }
                    }.disabled(PINavigator.goal("mission trouve " + goal) == nil)
                }
            }.padding(.horizontal).onDisappear { launch?.cancel() }
        }
    }
}
