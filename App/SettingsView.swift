import AgentLoop
import SonioxSpeech
import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var session: SessionController
    @State private var showingCountdownWarning = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ForEach(KeyProvider.allCases, id: \.self) { provider in
                        ProviderRow(provider: provider)
                    }
                } header: {
                    Text("API Keys")
                } footer: {
                    Label("Keys are stored in this iPhone’s Keychain.", systemImage: "lock.fill")
                }

                Section {
                    ModelPickers()
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                } header: {
                    Text("Models")
                }

                Section {
                    Picker(selection: $session.appleSpeechLanguage) {
                        ForEach(AppleSpeechLanguage.allCases) { language in
                            Text(language.title).tag(language)
                        }
                    } label: {
                        Label("Apple Speech language", systemImage: "globe")
                    }
                    .pickerStyle(.menu)
                    .accessibilityIdentifier("apple-speech-language")
                } footer: {
                    Text("The language used for voice input with Apple Speech, Soniox and OpenRouter, and for the assistant’s replies. It applies from the next Talk session.")
                }

                Section {
                    Text(verbatim: "Stardive PI \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?") · build \(Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?")").font(.caption)
                    NavigationLink("⏳ ACT TIME Live") {
                        Form {
                            ACTLive(stamp:nil)
                            Toggle("ACT seul sans iCTRL",isOn:$session.actOnly).disabled(!session.canConfigure)
                            Text("Activez Local uniquement. L’essai vocal reste prioritaire et simule tout. En ACT seul, les commandes d’écran ordinaires sont suspendues.").font(.footnote)
                            ACTMissionEditor(model:session.actMission)
                            Text("En mode Local uniquement, dites « Pilote, ACT TIME Live ». Test possible en essai vocal sans iCTRL. Les minutes entières indiquent le temps restant dans la tranche, hors contraintes de votre agenda.")
                        }.navigationTitle("PILOES")
                    }
                    NavigationLink("Mémoire PI 1.5") { VideoBookView() }
                    Toggle("Local uniquement · 0 appel IA externe", isOn: $session.localOnly)
                    Text("Au prochain Talk, ce mode utilise Pilote et la voix locale choisie. Les modèles distants sont désactivés. Activez Interprétation souple pour choisir votre interprète local.").font(.footnote)
                    NavigationLink("Diagnostic iCTRL et gestes") { PIConnectionView() }
                    if session.localOnly {
                        NavigationLink("Voix locale · " + (session.piVoice == "apple" ? "Apple Speech" : "Whisper")) {
                            Form {
                                Picker("Voix",selection:$session.piVoice) {
                                    Text("Apple Speech").tag("apple")
                                    Text("Whisper · Français").tag("fr")
                                    Text("Whisper · Español").tag("es")
                                    Text("Whisper · English").tag("en")
                                }
                                PIAssetPicker(kind:"Whisper")
                                PIWhisperControls()
                                if ["fr","es","en"].contains(session.piVoice) {
                                    PIVoiceComparison(language:session.piVoice).id(session.piVoice)
                                }
                            }.navigationTitle("Voix locale")
                        }.disabled(!session.canConfigure)
                    }
                    if !session.localOnly {
                        Toggle("Mode vidéo · Pilote", isOn: $session.videoMode)
                    }
                    Toggle("Interprétation souple", isOn: $session.pilotFlexible)
                        .disabled(!session.canConfigure)
                    if session.pilotFlexible {
                        if session.localOnly {
                            PILocalSettings()
                        } else {
                            Stepper("Seuil de confiance · \(session.pilotThreshold) %", value: $session.pilotThreshold, in: 10...100, step: 5)
                                .disabled(!session.canConfigure)
                            Text("Le modèle estime lui-même sa confiance pour chaque série d’actions. Score absent ou sous le seuil, série bloquée. Les commandes locales et les confirmations restent indépendantes.").font(.footnote)
                        }
                    }
                    if session.localOnly {
                        Picker("Veille de Pilote", selection: $session.pilotSeconds) {
                            ForEach(PilotWindow.durations, id: \.self) { seconds in
                                Text(seconds == 0 ? "Pilote à chaque fois" : "\(seconds) s").tag(seconds)
                            }
                        }
                        .disabled(!session.canConfigure)
                        Text("Avec un délai, dites « Pilote » seul ou avec une commande, puis enchaînez sans préfixe. Chaque commande locale reconnue relance le délai. Dites « en veille » pour le fermer. Le micro reste actif. Une vidéo peut aussi prononcer une commande.").font(.footnote)
                    }
                    Toggle("Traitement vocal · expérimental", isOn: $session.voiceProcessing)
                    Text("À essayer avec les haut-parleurs. Si le son change ou si le micro ne démarre plus, désactivez cette option puis relancez Talk.").font(.footnote)
                    Toggle("Atténuer les autres apps pendant Talk", isOn: $session.duckMedia)
                    Text("Mode vidéo dès le prochain Talk. En veille ou sans délai, commencez par « Pilote », par exemple « Pilote, plein écran ». Piloto, Pilotte et Pilotes sont aussi reconnus. Stop reste disponible seul, même dans une vidéo. Apple Speech attend 0,65 s pour une commande reconnue, y compris les raccourcis actifs, sauf si une phrase active plus longue commence pareil. Si le bouton vidéo manque, touchez le lecteur pour le faire apparaître puis répétez.")
                        .font(.footnote)
                    Picker(selection: $session.endOfSpeechPause) {
                        ForEach(SpeechPausePreset.allCases) { preset in
                            Text(preset.title).tag(preset)
                        }
                    } label: {
                        Label("End-of-speech pause", systemImage: "timer")
                    }
                    .pickerStyle(.menu)
                    .accessibilityIdentifier("end-of-speech-pause")
                } footer: {
                    Text("How long you can pause in the middle of a sentence before Stardive treats it as finished. Comfort (2.5 s) avoids cutting a sentence at a short breath; Normal (1.2 s) reacts sooner. It applies from the next Talk session.")
                }

                Section {
                    Toggle("Skip action countdowns", isOn: Binding(
                        get: { session.skipActionCountdowns },
                        set: { skip in
                            if skip { showingCountdownWarning = true }
                            else { session.skipActionCountdowns = false }
                        }
                    ))
                    .accessibilityIdentifier("skip-action-countdowns")
                    .alert("Skip action countdowns?", isPresented: $showingCountdownWarning) {
                        Button("Cancel", role: .cancel) {}
                        Button("Skip Countdowns", role: .destructive) {
                            session.skipActionCountdowns = true
                        }
                    } message: {
                        Text("Stardive can send messages, post, make payments, or delete items immediately, even if it misunderstands you. You won’t have time to cancel. This stays on until you turn it off.")
                    }
                    if !session.skipActionCountdowns {
                        Picker("Countdown", selection: $session.countdownSeconds) {
                            ForEach(SessionController.countdownChoices, id: \.self) { seconds in
                                Text("\(seconds) seconds").tag(seconds)
                            }
                        }
                        .accessibilityIdentifier("countdown-seconds")
                        Toggle("Confirm before typing or pressing Return", isOn: $session.confirmTypingAndEnter)
                            .accessibilityIdentifier("confirm-typing-enter")
                    }
                } header: {
                    Text("Safety")
                } footer: {
                    Text(session.skipActionCountdowns
                         ? "Actions run without a countdown. Turn this off to restore the time to cancel."
                         : "By default, Stardive gives you three seconds to cancel actions it identifies as risky.")
                }

                Section {
                    NavigationLink("Recent taps") { RecentTapsView() }
                        .accessibilityIdentifier("recent-taps")
                    LabeledContent("Session usage", value: session.sessionUsageText)
                        .accessibilityIdentifier("session-usage")
                    if let url = session.exportLogFile() {
                        ShareLink(item: url) {
                            Label("Export session log", systemImage: "square.and.arrow.up")
                        }
                        .accessibilityIdentifier("export-log")
                    }
                } header: {
                    Text("Diagnostics")
                } footer: {
                    Text("Usage counts the action model’s tokens since the last Talk started, this launch. The cost is an estimate from OpenRouter base prices. The exported log can contain what was heard and typed; it is stamped in Paris time.")
                }
            }
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", systemImage: "checkmark") { dismiss() }
                        .accessibilityIdentifier("settings-done")
                }
            }
        }
    }
}

private struct RecentTapsView: View {
    @EnvironmentObject private var session: SessionController
    @State private var taps: [String] = []

    var body: some View {
        List {
            if taps.isEmpty {
                Text("No recent taps").foregroundStyle(.secondary)
            } else {
                Section {
                    ForEach(taps.indices, id: \.self) { index in
                        Text(taps[index]).monospacedDigit()
                    }
                } footer: {
                    Text("Newest first. Each attempted tap shows the target, screen coordinates and age of the screen used to choose it. Up to 20 entries stay in memory until the app quits.")
                }
                Button("Clear tap history", role: .destructive) {
                    session.clearTaps()
                    taps = []
                }
            }
        }
        .navigationTitle("Recent taps")
        .onAppear { taps = session.recentTaps }
    }
}

private struct ProviderRow: View {
    let provider: KeyProvider
    @State private var saved = false

    var body: some View {
        NavigationLink {
            KeyEditor(provider: provider, saved: $saved)
        } label: {
            HStack(spacing: 12) {
                Image(systemName: provider == .openRouter ? "arrow.triangle.branch" : "waveform")
                    .font(.body.weight(.medium))
                    .foregroundStyle(.white)
                    .frame(width: 34, height: 34)
                    .background(provider == .openRouter ? Color.blue : Color.indigo, in: .rect(cornerRadius: 9))
                VStack(alignment: .leading, spacing: 3) {
                    Text(provider.rawValue)
                    Text(provider == .openRouter ? "Actions and voice input" : "Optional live transcription")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if saved {
                    Label("Saved", systemImage: "checkmark.circle.fill")
                        .font(.subheadline)
                        .foregroundStyle(.green)
                } else {
                    Text("Add").foregroundStyle(.tint)
                }
            }
            .padding(.vertical, 5)
        }
        .accessibilityIdentifier("provider-\(provider.account.rawValue)")
        .onAppear { saved = SecretStore.get(provider.account) != nil }
    }
}

private struct KeyEditor: View {
    let provider: KeyProvider
    @Binding var saved: Bool
    @EnvironmentObject private var session: SessionController
    @State private var draft = ""
    @State private var replacing = false
    @State private var confirmingRemoval = false
    @State private var testing = false
    @State private var result: KeyProvider.Check?
    @State private var storageError: String?

    private var editing: Bool { !saved || replacing }
    private var input: String? { KeyProvider.cleaned(draft) }

    var body: some View {
        Form {
            Section {
                if editing {
                    HStack {
                        Image(systemName: "key.fill").foregroundStyle(.secondary)
                        SecureField(replacing ? "New API key" : "Paste API key", text: $draft)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .privacySensitive()
                            .accessibilityIdentifier("key-input")
                            .onChange(of: draft) { resetFeedback() }
                    }
                    if !draft.isEmpty && input == nil {
                        Text("Enter a single key without spaces.").foregroundStyle(.red)
                    }
                    Button(replacing ? "Save Replacement" : "Save Key", action: save)
                        .disabled(input == nil || result == .rejected)
                        .accessibilityIdentifier("save-key")
                    if replacing {
                        Button("Cancel Replacement", role: .cancel) { finishEditing() }
                    }
                } else {
                    Label("Saved in Keychain", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                    Button("Replace Key") {
                        resetFeedback()
                        replacing = true
                    }
                }
            } header: {
                Text("API Key")
            } footer: {
                if replacing {
                    Text("The saved key stays in use until you save its replacement.")
                } else {
                    Text(provider == .openRouter
                         ? "OpenRouter powers actions and can also transcribe your voice."
                         : "Soniox transcribes as you speak. Without a key, Automatic uses Apple Speech.")
                }
            }

            Section {
                Button {
                    resetFeedback()
                    testing = true
                } label: {
                    HStack {
                        Label("Test Connection", systemImage: "network")
                        Spacer()
                        if testing { ProgressView() }
                    }
                }
                .disabled(editing && input == nil)
                .accessibilityIdentifier("test-key")
                if let result {
                    Label(result.message, systemImage: result == .accepted ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                        .foregroundStyle(result == .accepted ? Color.green : Color.orange)
                        .font(.subheadline)
                }
            } footer: {
                Text("Checks the key with \(provider.rawValue) without sending audio or screenshots.")
            }

            Section {
                Link(destination: provider.dashboard) {
                    Label("Get API key from \(provider.rawValue)", systemImage: "arrow.up.right.square")
                }
                if !editing {
                    Button("Remove Key", role: .destructive) { confirmingRemoval = true }
                        .accessibilityIdentifier("remove-key")
                }
            }
        }
        .disabled(testing)
        .navigationTitle(provider.rawValue)
        .task(id: testing) {
            guard testing else { return }
            guard let key = editing ? input : SecretStore.get(provider.account) else {
                storageError = "Couldn’t read the key. Reopen Settings and try again."
                testing = false
                return
            }
            let check = await provider.check(key: key)
            guard !Task.isCancelled else { return }
            result = check
            testing = false
        }
        .alert("Remove \(provider.rawValue) key?", isPresented: $confirmingRemoval) {
            Button("Remove", role: .destructive) {
                guard session.canConfigure else { return }
                guard SecretStore.remove(provider.account) else {
                    storageError = "Couldn’t remove the key. Try again."
                    return
                }
                saved = false
                finishEditing()
                session.settingsDidChange()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This deletes the key from this iPhone. It won’t revoke it at \(provider.rawValue).")
        }
        .alert("Keychain", isPresented: Binding(get: { storageError != nil }, set: { if !$0 { storageError = nil } })) {
            Button("OK") {}
        } message: {
            Text(storageError ?? "")
        }
    }

    private func save() {
        guard session.canConfigure, let input else { return }
        guard SecretStore.set(input, for: provider.account) else {
            storageError = "Couldn’t save the key. Try again."
            return
        }
        saved = true
        finishEditing()
        session.settingsDidChange()
    }

    private func finishEditing() {
        draft = ""
        replacing = false
        resetFeedback()
    }

    private func resetFeedback() {
        result = nil
        storageError = nil
    }
}

struct PIWhisperControls: View {
    @AppStorage("piMetal") private var metal = false
    @AppStorage("piSilence") private var silence = 700
    @AppStorage("piRMS") private var rms = 400
    var body: some View {
        Section("Whisper · réglages locaux") {
            Toggle("Essayer Metal",isOn:$metal)
            Text("Accélération GPU expérimentale. Si l’app se ferme ou ralentit, désactivez Metal et choisissez un modèle plus léger.")
            Stepper("Silence · \(silence) ms",value:$silence,in:300...1500,step:100)
            Stepper("Seuil micro · \(rms)",value:$rms,in:100...1500,step:50)
            Text("Baissez le seuil si votre voix est faible. Montez-le si la vidéo déclenche l’écoute. Trois phrases maximum en cours ou en attente.")
            Button("Restaurer les réglages audio") { metal = false; silence = 700; rms = 400 }
        }
    }
}
