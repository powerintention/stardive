import AVFoundation
import SonioxSpeech
import Speech
import AgentLoop

/// Turns microphone buffers into utterances using Apple Speech.
///
/// Recognition is restarted after each utterance:
/// an utterance ends when the transcript has not changed for `endpointSilence` seconds.
final class SpeechPipeline {
    enum Failure: Error, CustomStringConvertible {
        case microphoneDenied, speechDenied, recognizerUnavailable, localUnavailable

        var description: String {
            switch self {
            case .microphoneDenied: "Microphone access was denied."
            case .speechDenied: "Speech recognition access was denied."
            case .localUnavailable: "Apple Speech local indisponible pour cette langue. Session arrêtée."
            case .recognizerUnavailable: "Speech recognition is not available for this language."
            }
        }
    }

    /// Called on the main queue with the transcript so far of the utterance in progress.
    var onPartial: ((String) -> Void)?
    /// Called on the main queue once per finished utterance.
    var onUtterance: ((String) -> Void)?

    /// Names Apple Speech should prefer when they sound like ordinary words.
    static let contextualStrings = SpeechVocabulary.contextualStrings

    /// Seconds without a transcript change that end an utterance: the saved end-of-speech pause
    /// (Settings → End-of-speech pause), read again at the start of each session.
    var requireLocal = false
    var onLocalUnavailable: (() -> Void)?
    var videoMode = false
    var pilotDeadline: TimeInterval = 0
    // Timing hint only. The loop checks the live rule, app and screen again before acting.
    private var activePhrases = Set<String>()
    var endpointSilence: TimeInterval = SpeechPausePreset.saved().seconds
    /// Text kept from a recognition task that Apple ended on its own before the pause elapsed.
    private var carried = ""

    /// Built from the saved Apple Speech language (Settings → Models) at the start of each session.
    private var recognizer: SFSpeechRecognizer?
    private let lock = NSLock()
    private var request: SFSpeechAudioBufferRecognitionRequest?

    // Main queue only.
    private var task: SFSpeechRecognitionTask?
    private var current = ""
    private var endpoint: DispatchWorkItem?
    private var running = false
    private(set) var onDevice = false
    private(set) var restarts = 0
    private(set) var lastError = ""

    static func requestPermissions() async throws {
        guard await AVAudioApplication.requestRecordPermission() else { throw Failure.microphoneDenied }
        let status = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { continuation.resume(returning: $0) }
        }
        guard status == .authorized else { throw Failure.speechDenied }
    }

    func start() throws {
        guard !running else { return }
        // Read the language again each session, so a change in Settings applies without a restart.
        recognizer = AppleSpeechLanguage.makeRecognizer()
        guard let recognizer, recognizer.isAvailable else { throw Failure.recognizerUnavailable }

        guard !requireLocal || recognizer.supportsOnDeviceRecognition else {
            throw Failure.localUnavailable
        }
        running = true
        endpointSilence = SpeechPausePreset.saved().seconds
        activePhrases.removeAll()
        if videoMode, let book = try? VideoStore.shared.update({ _ in }) {
            activePhrases = Set(book.rules.filter { $0.enabled }.map { $0.phrase })
        }
        carried = ""
        beginRecognition()
    }

    func stop() {
        guard running else { return }
        running = false
        endpoint?.cancel()
        endpoint = nil
        endRecognition()
        current = ""
        carried = ""
    }

    // MARK: - Audio thread

    func append(_ buffer: AVAudioPCMBuffer) {
        lock.withLock { request?.append(buffer) }
    }

    // MARK: - Recognition (main queue)

    private func beginRecognition() {
        guard running, let recognizer else { return }
        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        request.contextualStrings = Self.contextualStrings + (videoMode ? ["Pilote", "plein écran", "ignorer la publicité"] : [])
        guard let local = PISpeechPolicy.onDevice(strict: requireLocal, supported: recognizer.supportsOnDeviceRecognition) else {
            onLocalUnavailable?()
            return
        }
        onDevice = local
        request.requiresOnDeviceRecognition = local
        if requireLocal {
            request.contextualStrings = PISpeechPolicy.hints(active: activePhrases, vocabulary: Self.contextualStrings)
        }

        lock.lock()
        self.request = request
        lock.unlock()

        task = recognizer.recognitionTask(with: request) { [weak self] result, error in
            DispatchQueue.main.async {
                self?.handle(result: result, error: error, for: request)
            }
        }
    }

    private func endRecognition() {
        lock.lock()
        let old = request
        request = nil
        lock.unlock()
        old?.endAudio()
        task?.cancel()
        task = nil
    }

    private func handle(result: SFSpeechRecognitionResult?, error: Error?, for request: SFSpeechAudioBufferRecognitionRequest) {
        lock.lock()
        let isCurrent = request === self.request
        lock.unlock()
        guard running, isCurrent else { return }

        if let result {
            let text = Self.join(carried, result.bestTranscription.formattedString)
            if text != current {
                current = text
                onPartial?(text)
                scheduleEndpoint()
            }
            if result.isFinal {
                // Only this pipeline ends audio, when it finishes an utterance; a final result
                // here means Apple closed the task. Keep the words and keep listening until the
                // pause has elapsed, so a final result on a short silence does not cut the sentence.
                if current.isEmpty {
                    finishUtterance()
                } else {
                    carryOnAfterAppleEndedTask(restartAfter: 0)
                }
                return
            }
        }
        if let error {
            // Long silences end a task with an error; start a fresh one.
            lastError = (error as NSError).localizedDescription
            if current.isEmpty {
                // Nothing said yet: the words, if any, were already delivered or never came.
                endRecognition()
                restarts += 1
                restart(after: 0.3)
            } else {
                carryOnAfterAppleEndedTask(restartAfter: 0.3)
            }
        }
    }

    /// Apple ended the recognition task while a sentence was in progress. Keeps its words in
    /// `carried`, starts a new task, and leaves the end-of-speech timer running: the utterance
    /// ends only when the transcript has stayed unchanged for the whole pause.
    private func carryOnAfterAppleEndedTask(restartAfter delay: TimeInterval) {
        carried = current
        endRecognition()
        restarts += 1
        if endpoint == nil { scheduleEndpoint() }
        restart(after: delay)
    }

    private func restart(after delay: TimeInterval) {
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
            guard let self, self.running, self.task == nil else { return }
            self.beginRecognition()
        }
    }

    private static func join(_ first: String, _ second: String) -> String {
        let a = first.trimmingCharacters(in: .whitespacesAndNewlines)
        let b = second.trimmingCharacters(in: .whitespacesAndNewlines)
        if a.isEmpty { return b }
        if b.isEmpty { return a }
        return a + " " + b
    }

    private func scheduleEndpoint() {
        endpoint?.cancel()
        let item = DispatchWorkItem { [weak self] in self?.finishUtterance() }
        endpoint = item
        // Keep the existing fast endpoint for short commands during a local window.
        let bare = ProcessInfo.processInfo.systemUptime < pilotDeadline && !VideoSpeech.interruptsCountdown(current)
        let candidate = bare ? "Pilote " + current : current
        DispatchQueue.main.asyncAfter(deadline: .now() + (videoMode ? VideoSpeech.delay(candidate, normal: endpointSilence, active: activePhrases) : endpointSilence), execute: item)
    }

    private func finishUtterance(restartAfter delay: TimeInterval = 0) {
        endpoint?.cancel()
        endpoint = nil
        let text = current.trimmingCharacters(in: .whitespacesAndNewlines)
        current = ""
        carried = ""
        endRecognition()
        if !text.isEmpty {
            onUtterance?(text)
        }
        restarts += 1
        restart(after: delay)
    }
}
