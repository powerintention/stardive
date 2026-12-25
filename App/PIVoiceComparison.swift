import AVFoundation
import SwiftUI
import UniformTypeIdentifiers

struct PIVoiceComparison: View {
    let language:String
    @AppStorage("piHintEnabled") private var helpVoice = false
    @State private var vocabulary = ""
    @State private var compareHint = false
    @State private var choosing = false
    @State private var busy = false
    @State private var results = ""
    @State private var second = ""
    @State private var models:[String:String] = [:]
    @AppStorage("piAssetWhisper") private var first = ""
    @AppStorage("piMetal") private var metal = false
    var body: some View {
        Section("Comparer sur ma voix") {
            hints
            Text("Choisissez une courte phrase enregistrée dans Dictaphone et sauvegardée dans Fichiers. Test local de 15 s maximum, sans geste, sans iCTRL. Les résultats restent à l’écran.")
            Text("A · " + (models[first] ?? "Choisir Whisper ci-dessus"))
            Picker("B · facultatif",selection:$second) {
                Text("Aucun").tag("")
                ForEach(models.keys.sorted().filter { $0 != first },id:\.self) { id in
                    Text(models[id] ?? id).tag(id)
                }
            }
            .disabled(helpVoice && compareHint && !vocabulary.isEmpty)
            Button(busy ? "Test en cours…" : "Choisir un audio et tester") {
                choosing = true
            }.disabled(first.isEmpty || busy)
            .fileImporter(isPresented:$choosing,allowedContentTypes:[.audio]) { result in
                guard case .success(let url) = result else { return }
                let hint = PIVocabulary.hint(language)
                let paired = compareHint && !hint.isEmpty
                let ids = paired ? [first,first] : [first,second].filter { !$0.isEmpty }
                let files = ids.enumerated().map { index,id in
                    (id,models[id] ?? "Whisper",paired && index == 0 ? "" : hint)
                }
                let gpu = metal
                let lang = language
                busy = true
                results = "Préparation de l’audio…"
                Task {
                    defer { busy = false }
                    results = await withCheckedContinuation { c in
                        PIWhisper.decode.async {
                            c.resume(returning:Self.compare(url,files:files,lang:lang,gpu:gpu))
                        }
                    }
                }
            }
            if !results.isEmpty { Text(results).font(.callout).textSelection(.enabled) }
            Text("Le temps affiché mesure le décodage de cette phrase, hors chargement. Une seule copie du modèle est chargée à la fois.").font(.footnote)
        }
        .disabled(busy)
        .onAppear {
            vocabulary = UserDefaults.standard.string(forKey:"piHint."+language) ?? ""
            reload()
        }
        .onChange(of:first) { _,_ in reload() }
    }
    @ViewBuilder private var hints:some View {
            Toggle("Guider Whisper avec mon vocabulaire",isOn:$helpVoice)
            if helpVoice {
                TextField("Mots ou expressions · 180 caractères",text:$vocabulary,axis:.vertical)
                    .onChange(of:vocabulary) { _, value in
                        let limited = String(value.prefix(180))
                        if value != limited { vocabulary = limited }
                        UserDefaults.standard.set(limited,forKey:"piHint."+language)
                    }
                if language == "fr" {
                    Button("Proposer le lexique Pilote") {
                        vocabulary = "Pilote, plein écran, pause, lecture, reprends la vidéo, descends, remonte, en veille."
                    }.disabled(!vocabulary.isEmpty)
                }
                Text("Mots indicatifs par langue. Ce contexte peut aussi faire apparaître des mots absents. Testez avant Talk. Effet au prochain démarrage.").font(.footnote)
                Toggle("Tester A sans puis avec le vocabulaire",isOn:$compareHint).disabled(vocabulary.isEmpty)
            }

    }
    private func reload() {
        models = UserDefaults.standard.dictionary(forKey:"piListWhisper") as? [String:String] ?? [:]
        second = ""
        results = ""
    }
    nonisolated static func compare(_ url:URL,files:[(String,String,String)],lang:String,gpu:Bool) -> String {
        do {
            let access = url.startAccessingSecurityScopedResource()
            defer { if access { url.stopAccessingSecurityScopedResource() } }
            let file = try AVAudioFile(forReading:url,commonFormat:.pcmFormatFloat32,interleaved:false)
            let format = file.processingFormat
            let rate = format.sampleRate
            guard rate >= 8000, rate <= 192000, (1...2).contains(format.channelCount),
                  file.length > 0, Double(file.length)/rate <= 15.01,
                  let buffer = AVAudioPCMBuffer(pcmFormat:format,frameCapacity:AVAudioFrameCount(file.length)) else {
                return "Choisissez un audio mono ou stéréo de 15 secondes maximum."
            }
            try file.read(into:buffer)
            guard buffer.frameLength > 0, let channels = buffer.floatChannelData else { return "Audio vide." }
            let n = Int(buffer.frameLength)
            let duration = Double(n)/rate
            var pcm = [Int16](repeating:0,count:4000)
            for i in 0..<Int(duration*16000) {
                let position = Double(i)*rate/16000
                let j = min(Int(position),n-1)
                let fraction = Float(position-Double(j))
                var sample:Float = 0
                for ch in 0..<Int(format.channelCount) {
                    sample += channels[ch][j]*(1-fraction) + channels[ch][min(j+1,n-1)]*fraction
                }
                sample /= Float(format.channelCount)
                guard sample.isFinite else { return "Audio invalide." }
                pcm.append(Int16(max(-1,min(1,sample))*32767))
            }
            pcm += [Int16](repeating:0,count:11200)
            var report = [String(format:"%@ · %.2f s · %@",lang,duration,gpu ? "Metal demandé" : "CPU")]
            for (id,model,hint) in files {
                let name = model + (hint.isEmpty ? " · brut" : " · guidé")
                defer { pi_release_voice() }
                let path = try PIAsset.location(id).path
                let code = pi_prepare_voice(path,gpu ? 1 : 0)
                guard code > 0 else { report.append(name + " · échec de chargement"); continue }
                var out = [CChar](repeating:0,count:2048)
                let start = ProcessInfo.processInfo.systemUptime
                let status = pi_speech_prompt(path,lang,pcm,Int32(pcm.count),&out,2048,hint)
                let ms = Int((ProcessInfo.processInfo.systemUptime-start)*1000)
                let text = String(cString:out).trimmingCharacters(in:.whitespacesAndNewlines)
                let line = status == 0 ? (text.isEmpty ? "Aucun mot" : text) : "Erreur \(status)"
                report.append("\(name) · \(ms) ms\n\(line)")
            }
            return report.joined(separator:"\n\n")
        } catch { return error.localizedDescription }
    }
}
