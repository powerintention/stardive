import AgentLoop
import RunnerClient
import StardiveProtocol
import SwiftUI

struct PISignalLab: View {
    @EnvironmentObject private var session: SessionController
    @AppStorage("piSignals") private var signals = false
    @State private var phrase = "Je veux voir le clip en grand"
    @State private var result = ""
    @State private var job: Task<Void,Never>?
    @State private var reverse = false

    var body: some View {
        Section("GGUF texte · contexte local") {
            Toggle("Trois indices dans Talk",isOn:$signals)
            Text("Avec GGUF texte, en local et interprétation souple, les demandes qui arrivent au modèle déclenchent une lecture iCTRL sans image. Le modèle reçoit seulement la demande et les indicateurs plein écran, lecture, pause. Les règles et exemples prioritaires restent inchangés.")
            TextField("Phrase à comparer",text:$phrase)
            Toggle("Tester avec indices en premier",isOn:$reverse)
            Text("Essai sans geste. Le GGUF importé classe deux fois la phrase, en ignorant les raccourcis. Placez la vidéo au premier plan sous 5 s. Inversez l’ordre au deuxième essai pour observer l’effet du chargement.")
            if job != nil {
                Button("Annuler la suite") { job?.cancel(); result = "Annulé" }
            } else {
                Button("Comparer dans 5 s · sans image") {
                    let input = phrase, threshold = session.pilotThreshold
                    let order = reverse ? [true,false] : [false,true]
                    job = Task { @MainActor in
                        defer { job = nil }
                        guard let stored = SecretStore.get(.runner), let key = try? JSONDecoder().decode(RunnerCredentials.self,from:Data(stored.utf8)) else {
                            result = "Appairage absent."; return
                        }
                        let start = Date()
                        result = "Placez la vidéo au premier plan."
                        do {
                            try await Task.sleep(nanoseconds:5_000_000_000)
                            guard session.canConfigure, Date().timeIntervalSince(start) < 7 else { result = "Essai expiré."; return }
                            let before = ProcessInfo.processInfo.systemUptime
                            let context = PIAffordances(try await RunnerClient(credentials:key).observe(includeImage:false))
                            try Task.checkCancellation()
                            result = "\(context.hint) · lecture \(Int((ProcessInfo.processInfo.systemUptime-before)*1000)) ms"
                            for use in order {
                                try Task.checkCancellation()
                                guard session.canConfigure else { return }
                                let t = ProcessInfo.processInfo.systemUptime
                                let scores = try await PIAsset.interpret(input,image:nil,signals:use ? context : nil)
                                try Task.checkCancellation()
                                let elapsed = Int((ProcessInfo.processInfo.systemUptime-t)*1000)
                                let choice = PIIntent.resolve(scores,threshold:threshold) ?? "abstention"
                                let score = Int((scores.values.max() ?? 0)*100)
                                result += "\n" + (use ? "Avec" : "Sans") + " · \(choice) · \(score) % · \(elapsed) ms"
                            }
                        } catch { result = Task.isCancelled ? "Annulé" : "Essai interrompu · vérifiez iCTRL et le GGUF texte." }
                    }
                }.disabled(!session.localOnly || !PIIntent.eligible(phrase) || phrase.count > 240 || PIAsset.selected("GGUF").isEmpty)
                Text("Prérequis de l’essai · Local uniquement, GGUF importé et phrase simple.")
            }
            Text(result)
        }.onDisappear { job?.cancel() }
    }
}
