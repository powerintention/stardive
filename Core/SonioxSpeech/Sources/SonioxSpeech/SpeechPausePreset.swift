import Foundation

/// How long the user may pause mid-sentence before speech recognition ends the command.
///
/// Saved in UserDefaults under `endOfSpeechPause`. Comfort (2.5 s) is the default: with the
/// original short delays (0.7 s for Apple Speech, 0.5 s for OpenRouter "After a pause"), a short
/// breath or hesitation split French or Spanish sentences into fragments such as "Touche",
/// "Coma Céleste", "Touche l'onglet".
public enum SpeechPausePreset: String, CaseIterable, Identifiable, Sendable {
    /// 1.2 s: the fastest response, for short commands said in one breath.
    case normal
    /// 2.5 s: leaves room for a breath or a hesitation mid-sentence.
    case comfort
    /// 4.0 s: for slow or hesitant speech.
    case long

    public static let defaultsKey = "endOfSpeechPause"
    public static let defaultPreset = SpeechPausePreset.comfort

    public var id: String { rawValue }

    /// Seconds of silence (or of an unchanged transcript) that end a command.
    public var seconds: TimeInterval {
        switch self {
        case .normal: 1.2
        case .comfort: 2.5
        case .long: 4.0
        }
    }

    /// Short name with its delay, for the Settings picker.
    public var title: String {
        switch self {
        case .normal: "Normal (1.2 s)"
        case .comfort: "Comfort (2.5 s)"
        case .long: "Long (4 s)"
        }
    }

    /// The preset saved in `defaults`, or Comfort when nothing valid is saved yet.
    public static func saved(in defaults: UserDefaults = .standard) -> SpeechPausePreset {
        defaults.string(forKey: defaultsKey).flatMap(SpeechPausePreset.init(rawValue:)) ?? defaultPreset
    }

    public func save(in defaults: UserDefaults = .standard) {
        defaults.set(rawValue, forKey: Self.defaultsKey)
    }

    /// 20 ms audio frames of quiet that end an OpenRouter "After a pause" command.
    var quietFrames: Int { Int((seconds / 0.02).rounded()) }

    /// Soniox endpointing that tolerates a pause of about `seconds` inside a sentence.
    /// Soniox's `max_endpoint_delay_ms` tops out at 3 s, so Long uses 3 s there.
    public var sonioxEndpoint: SonioxEndpointSettings {
        switch self {
        case .normal:
            SonioxEndpointSettings(latencyAdjustmentLevel: 1, sensitivity: 0, maxDelay: .milliseconds(1200),
                                   fallbackDelay: .milliseconds(2000))
        case .comfort:
            SonioxEndpointSettings(latencyAdjustmentLevel: 0, sensitivity: -0.3, maxDelay: .milliseconds(2500),
                                   fallbackDelay: .milliseconds(3200))
        case .long:
            SonioxEndpointSettings(latencyAdjustmentLevel: 0, sensitivity: -0.6, maxDelay: .milliseconds(3000),
                                   fallbackDelay: .milliseconds(4700))
        }
    }

    /// How long after a task ends a new utterance still counts as a correction of it, so a
    /// fragment that follows a pause is read together with the previous instruction.
    public var correctionWindow: TimeInterval { max(5, seconds + 4) }
}

/// Names Apple Speech should prefer when they sound like ordinary words.
public enum SpeechVocabulary {
    public static let contextualStrings = [
        "Notion", "PILOES", "PCC", "FMW", "RING", "BROCH", "INTER", "Malt",
        "FaM", "FlaM", "FloW", "FloWork", "FarM", "FarMa", "FraM", "FolloWork",
        "GrokBot", "Ikigai", "Stardive", "OpenRouter", "Jev",
        "Shazam", "WhatsApp", "YouTube", "Safari", "Réglages",
    ]
}
