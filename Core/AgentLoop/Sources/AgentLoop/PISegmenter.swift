/// 16 kHz mono. Voice duration is independent of preroll and silence.
public struct PISegmenter: Sendable {
    private var lead = [Int16]()
    private var samples = [Int16]()
    private var silence = 0
    private var speech = 0
    private let tail: Int
    private let energy: Double
    public init(pauseMS: Int, rms: Int) {
        tail = min(1500,max(300,pauseMS))*16
        let threshold = Double(min(2000,max(80,rms)))
        energy = threshold * threshold
    }
    public mutating func receive(_ frame: [Int16]) -> [Int16]? {
        guard !frame.isEmpty else { return nil }
        let voiced = frame.reduce(0.0) { $0 + Double($1)*Double($1) } > Double(frame.count)*energy
        if speech == 0 {
            if !voiced { lead = Array((lead+frame).suffix(4000)); return nil }
            samples = lead
            lead.removeAll()
        }
        samples += frame
        if voiced { speech += frame.count; silence = 0 } else { silence += frame.count }
        guard silence >= tail || samples.count >= 160000 else { return nil }
        defer { samples = []; speech = 0; silence = 0 }
        guard speech >= 1600 else { return nil }
        if samples.count < 17600 { samples += Array(repeating:0,count:17600-samples.count) }
        return samples
    }
}
