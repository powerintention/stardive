import AVFoundation
import SonioxSpeech

/// Both recognizers share this input path so an audio route change rebuilds either tap.
final class MicCapture {
    static let outputSampleRate: Double = 16_000

    enum Output {
        case native((AVAudioPCMBuffer) -> Void)
        case pcm16(@Sendable (Data) -> Void)
        case meterOnly
    }

    private(set) var engine: AVAudioEngine?
    private let lock = NSLock()
    private var buffers = 0
    private var latestLevel: Float = 0

    /// Monotonic across tap replacements, so the monitor can detect a stalled replacement.
    var stats: (buffers: Int, level: Float) {
        lock.lock(); defer { lock.unlock() }
        return (buffers, latestLevel)
    }

    func start(_ output: Output = .meterOnly) throws {
        guard engine == nil else { return }
        let session = AVAudioSession.sharedInstance()
        // Mixing keeps other apps' audio playing while we listen.
        try session.setCategory(.playAndRecord, mode: .default, options: UserDefaults.standard.bool(forKey: "piDuck")
            ? [.mixWithOthers, .defaultToSpeaker, .duckOthers] : [.mixWithOthers, .defaultToSpeaker])
        try session.setActive(true)

        do {
            let engine = AVAudioEngine()
            let input = engine.inputNode
            // Configure before reading the hardware format. A fresh engine is used on route changes.
            if UserDefaults.standard.bool(forKey: "piVoiceProcessing") {
                do { try input.setVoiceProcessingEnabled(true) }
                catch {
                    throw NSError(domain: "Stardive.Audio", code: 1, userInfo: [
                        NSLocalizedDescriptionKey: "Traitement vocal indisponible. Désactivez le filtre expérimental puis relancez Talk."
                    ])
                }
            }
            let format = input.outputFormat(forBus: 0)
            guard format.sampleRate > 0, format.channelCount > 0,
                  format.commonFormat == .pcmFormatFloat32, !format.isInterleaved else {
                throw MicError.noInput
            }
            let tap = Tap(output: output, sampleRate: format.sampleRate)
            let size: AVAudioFrameCount = if case .native = output { 1024 } else { 2048 }
            // installTap is deprecated in the iOS 27 SDK but available; installAudioTap needs that SDK.
            input.installTap(onBus: 0, bufferSize: size, format: format) { [weak self] buffer, _ in
                guard let self, let level = tap.receive(buffer) else { return }
                self.lock.withLock {
                    self.buffers += 1
                    self.latestLevel = level
                }
            }
            self.engine = engine
            engine.prepare()
            try engine.start()
        } catch {
            if engine != nil { stop() }
            else { try? session.setActive(false, options: .notifyOthersOnDeactivation) }
            throw error
        }
    }

    func stop() {
        guard let engine else { return }
        self.engine = nil
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    /// Copy so the consumer keeps the audio after the tap reuses its buffer.
    static func copy(_ buffer: AVAudioPCMBuffer) -> AVAudioPCMBuffer {
        guard let out = AVAudioPCMBuffer(pcmFormat: buffer.format, frameCapacity: max(buffer.frameLength, 1)) else { return buffer }
        out.frameLength = buffer.frameLength
        let frames = Int(buffer.frameLength)
        let channels = Int(buffer.format.channelCount)
        if let src = buffer.floatChannelData, let dst = out.floatChannelData {
            for c in 0..<(buffer.format.isInterleaved ? 1 : channels) {
                dst[c].update(from: src[c], count: buffer.format.isInterleaved ? frames * channels : frames)
            }
        }
        return out
    }

    private enum MicError: LocalizedError {
        case noInput
        var errorDescription: String? { "No usable microphone input is available." }
    }

    // One tap owns one converter; only its serial audio callback touches the filter history.
    final class Tap: @unchecked Sendable {
        let output: Output
        var converter: PCM16Converter?

        init(output: Output, sampleRate: Double) {
            self.output = output
            if case .pcm16 = output {
                converter = PCM16Converter(inputSampleRate: sampleRate, outputSampleRate: MicCapture.outputSampleRate)
            }
        }

        func receive(_ buffer: AVAudioPCMBuffer) -> Float? {
            guard buffer.frameLength > 0, buffer.format.commonFormat == .pcmFormatFloat32,
                  let channels = buffer.floatChannelData else { return nil }
            let channel = channels[0]
            return UnsafeBufferPointer(start: channel, count: Int(buffer.frameLength)).withMemoryRebound(to: Float.self) { samples in
                var sum: Float = 0
                for sample in samples { sum += sample * sample }
                switch output {
                case .pcm16(let send):
                    if let data = converter?.convert(samples) { send(data) }
                case .native(let send): send(MicCapture.copy(buffer))
                case .meterOnly: break
                }
                return min(1, (sum / Float(samples.count)).squareRoot() * 8)
            }
        }
    }
}
