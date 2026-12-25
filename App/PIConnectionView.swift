import StardiveProtocol
import SwiftUI
import RunnerClient
import AgentLoop

struct PIConnectionView: View {
    @EnvironmentObject private var session: SessionController
    @State private var status = ""
    @State private var busy = false
    @AppStorage("piGuide40") private var guide40 = false
    @AppStorage("piCinema") private var cinema = false
    @AppStorage("piFind") private var find = false
    @AppStorage("piFindCap") private var cap = 4
    @AppStorage("piSparse") private var sparse = false
    @State private var trial: Task<Void,Never>?
    @State private var report = ""
    @discardableResult @MainActor private func probe(_ name: String, _ operation: () async throws -> String) async -> Bool {
        guard session.canConfigure, !Task.isCancelled else { return false }
        let previous = report
        report = previous + "\n\(name) en cours…"
        let start = ProcessInfo.processInfo.systemUptime
        let result: String
        var ok = true
        do { result = try await operation() }
        catch { ok = false; result = "Échec · " + RunnerClient.diagnosticError(error) }
        guard !Task.isCancelled else { return false }
        let ms = Int((ProcessInfo.processInfo.systemUptime - start) * 1000)
        report = previous + "\n\(name) · \(ms) ms · " + result
        return ok
    }

    @MainActor private func isolate(_ key: RunnerCredentials) async {
        report = "Lecture seule · mesures successives"
        let ready = await probe("device_info") { try await RunnerClient(credentials:key).diagnosticDevice() }
        guard ready else {
            if !Task.isCancelled { report += "\nArrêt avant les captures · vérifiez l’accès local iCTRL." }
            return
        }
        await probe("Éléments seuls") {
            let frame = try await RunnerClient(credentials:key).observe(includeImage:false)
            let buttons = PIAffordances(frame)
            return "\(frame.elements.count) éléments · \(frame.width)×\(frame.height) pt\nLecture \(buttons.play ? "oui":"—") · Pause \(buttons.pause ? "oui":"—") · Plein écran \(buttons.expand ? "oui":"—")\n" + VideoSpeech.adReport(frame)
        }
        await probe("JPEG seul") { try await RunnerClient(credentials:key).diagnosticJPEG() }
        var summary: (() throws -> String)?
        await probe("Observation combinée") {
            let frame = try await RunnerClient(credentials:key).diagnosticObservation()
            summary = { try VideoSpeech.trial(frame) }
            return "\(frame.elements.count) éléments · \(frame.jpeg?.count ?? 0) octets"
        }
        guard !Task.isCancelled else { return }
        if let summary { await probe("Rapport") { try summary() } }
        else { report += "\nRapport combiné indisponible" }
    }

    private enum Trial { case isolate, compare, vision }

    @MainActor private func schedule(_ mode: Trial) {
        guard trial == nil, !busy, session.canConfigure else { return }
        trial = Task { @MainActor in
            defer { trial = nil }
            guard let stored = SecretStore.get(.runner),
                  let key = try? JSONDecoder().decode(RunnerCredentials.self, from: Data(stored.utf8)) else {
                report = "Appairage absent."
                return
            }
            report = "Dans 5 s · affichez le lecteur et gardez Stardive visible."
            let start = ContinuousClock.now
            do {
                try await Task.sleep(nanoseconds:5_000_000_000)
                try Task.checkCancellation()
                let elapsed = start.duration(to: .now).components
                let seconds = Double(elapsed.seconds) + Double(elapsed.attoseconds) / 1e18
                if let reason = RunnerClient.trialBlock(elapsed:seconds, available:session.canConfigure) {
                    report = reason
                    return
                }
                let client = RunnerClient(credentials:key)
                switch mode {
                case .isolate:
                    await isolate(key)
                case .compare:
                    report = "Comparaison en cours…"
                    do {
                        let frame = try await client.diagnosticObservation()
                        try Task.checkCancellation()
                        report = try VideoSpeech.trial(frame)
                    } catch RunnerError.invalidResponse(let detail) where detail.hasPrefix("Screen and runner dimensions disagree.") {
                        try Task.checkCancellation()
                        report = RunnerClient.diagnosticError(RunnerError.invalidResponse(detail)) + "\nRepères séparés · aucun geste."
                        await probe("Nouvelle lecture sans image") {
                            let frame = try await client.observe(includeImage:false)
                            return try VideoSpeech.trial(frame)
                        }
                    }
                case .vision:
                    report = "Capture JPEG locale…"
                    let data = try await client.diagnosticImage()
                    try Task.checkCancellation()
                    guard session.canConfigure else { report = "Talk actif · diagnostic arrêté."; return }
                    let image = try PIAsset.thumbnail(data)
                    report = "JPEG reçu · analyse Qwen en cours…"
                    let scores = try await PIAsset.interpret("Sur cette image, identifie uniquement le bouton central de lecture ou pause du lecteur vidéo. Triangle visible = play, deux barres visibles = pause, sinon unknown. Aucune exécution.", image:image)
                    try Task.checkCancellation()
                    let labels = ["play":"Lecture", "pause":"Pause"]
                    let label = scores.keys.first.flatMap { labels[$0] } ?? "indéterminé"
                    report = "Qwen · image seule · bouton estimé · \(label) · \(Int((scores.values.max() ?? 0)*100)) % · aucun geste"
                }
            } catch {
                if Task.isCancelled { report = "Annulé" }
                else if let issue = error as? PIAsset.Issue { report = issue.localizedDescription }
                else { report = "Lecture impossible · " + RunnerClient.diagnosticError(error) }
            }
        }
    }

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
                }.disabled(busy || trial != nil || !session.canConfigure)
                Text(status)
            }
            NavigationLink("Master · missions PILOES") { PIBriefView() }.disabled(!session.canConfigure)
            NavigationLink("Atelier PI · mes exemples") { PISchool() }.disabled(!session.canConfigure)
            PIMissionSettings().disabled(!session.canConfigure)
            Section("Recherche locale · texte à l’écran") {
                Toggle("Chercher par défilement",isOn:$find)
                Stepper("Limite · \(cap) gestes",value:$cap,in:1...8)
                Text("En Local uniquement, dites « Pilote, cherche plus bas ACT TIME » ou « Pilote, cherche plus haut budget ». Safari, YouTube, Notes, Fichiers et Notion. Recherche parmi les libellés accessibles, sans ouvrir de résultat. Arrêt si une vue se répète. Vérifiez le sens du défilement avant usage.")
            }.disabled(!session.canConfigure)
            Section("Publicité · YouTube et Safari") {
                Text("Pendant Talk en mode local avec iCTRL, dites « Pilote, passe la pub » ou « Pilote, ignore les publicités ». Une demande vise une seule publicité. Attendez le bouton explicite de passage. Aucune surveillance en continu.")
            }
            Section("Pilote · missions guidées") {
                Toggle("Missions locales et pointeur",isOn:$guide40).disabled(!session.canConfigure)
                Text("Au prochain Talk local, ce mode prend la priorité sur Cinéma pour les commandes reconnues. Dites « Pilote, affiche les commandes », « Pilote, mode cinéma », « Pilote, passe la pub dès que possible » ou « Pilote, descends trois fois ». Attente limitée pour une pub, sans surveillance permanente.")
                Text("Safari · dites « Pilote, appui long sur le lien » ou « Pilote, double clic sur le texte » suivi du libellé exact. Gardez une seule fenêtre et une cible visible. Arrêt par Stop ou « Pilote, arrête ».")
            }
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
                    Text("Diagnostic détaillé · deux captures locales successives. Masquez vos données privées. Seuls les compteurs et les erreurs sont affichés.")
                    Button("Isoler la lecture · dans 5 s") { schedule(.isolate) }
                        .disabled(busy || !session.canConfigure)
                    Button("Comparer dans 5 s · lecture seule") { schedule(.compare) }
                        .disabled(busy || !session.canConfigure)
                    Text("Vision locale · une capture de tout l’écran après 5 s, jusqu’à 20 s en cas de retard. Masquez vos données. Qwen indique le bouton visible, sans geste. Modèle GGUF et mmproj requis.")
                    Button("Tester Qwen · image seule dans 5 s") { schedule(.vision) }
                        .disabled(busy || !session.canConfigure)
                }
                Text(report).textSelection(.enabled)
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