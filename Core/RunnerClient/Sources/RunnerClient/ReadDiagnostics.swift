import Foundation
import ImageIO

extension RunnerClient {
    static func sizeConflict(_ w: Double, _ h: Double, _ x: Double, _ y: Double) -> String {
        "Screen and runner dimensions disagree. JPEG \(w)×\(h) pt · écran \(x)×\(y) pt. Return to the previous orientation or restart iCTRL."
    }

    // Only display known metadata. RPC messages may include private screen content.
    public static func diagnosticError(_ error: Error) -> String {
        guard let failure = error as? RunnerError else {
            if error is EncodingError { return "encodage JSON impossible" }
            if error is DecodingError { return "décodage JSON impossible" }
            return "\(String(describing: type(of: error))) · code \((error as NSError).code)"
        }
        switch failure {
        case .timeout(let method, let seconds): return "\(method) · délai dépassé (\(seconds) s)"
        case .unauthorized(_, _): return "authentification refusée"
        case .unreachable: return "service inaccessible"
        case .rejected(let status, _, _): return "HTTP \(status)"
        case .rpc(let code, _): return "RPC \(code)"
        case .invalidResponse(let detail):
            if detail.hasPrefix("Screen and runner dimensions disagree. JPEG ") {
                return "Dimensions incompatibles · " + String(detail.dropFirst("Screen and runner dimensions disagree. ".count)).replacingOccurrences(of: ". Return to the previous orientation or restart iCTRL.", with: "")
            }
            switch detail {
            case "JPEG illisible": return "décodage JPEG impossible"
            case "page_source returned no tree text": return "page_source · arbre absent"
            case "screenshot returned no base64 image data": return "screenshot · base64 absent ou invalide"
            case "device_info reported no point_width and point_height": return "dimensions absentes"
            case "The app changed while reading controls.": return "application changée pendant la lecture"
            default: return "réponse iCTRL invalide"
            }
        case .notPaired: return "appairage absent"
        case .phoneLocked: return "appareil verrouillé"
        default: return "erreur iCTRL"
        }
    }

    public func diagnosticDevice() async throws -> String {
        let info = try await call("device_info", timeout: 8)
        guard let w = info["point_width"]?.doubleValue, let h = info["point_height"]?.doubleValue,
              w > 0, h > 0 else {
            throw RunnerError.invalidResponse("device_info reported no point_width and point_height")
        }
        return "\(w)×\(h) pt"
    }

    public static func trialBlock(elapsed: Double, available: Bool) -> String? {
        guard available else { return "Talk actif ou en transition · arrêtez Talk puis réessayez." }
        guard elapsed >= 5, elapsed < 20 else {
            return "Capture annulée · fenêtre de 20 s dépassée ou horloge incohérente. Gardez Stardive visible."
        }
        return nil
    }

    /// Independent JPEG for local classification only. No element coordinates.
    public func diagnosticImage() async throws -> Data {
        let reply = try await screenshotReply()
        return try Self.decodeJPEG(reply["data"]?.stringValue).data
    }

    public func diagnosticJPEG() async throws -> String {
        let reply = try await screenshotReply()
        let w = reply["point_width"]?.doubleValue ?? 0
        let h = reply["point_height"]?.doubleValue ?? 0
        return try Self.inspectJPEG(reply["data"]?.stringValue) + " · \(w)×\(h) pt"
    }

    static func inspectJPEG(_ encoded: String?) throws -> String {
        try decodeJPEG(encoded).description
    }

    private static func decodeJPEG(_ encoded: String?) throws -> (data: Data, description: String) {
        guard let encoded, let data = Data(base64Encoded: encoded), !data.isEmpty else {
            throw RunnerError.invalidResponse("screenshot returned no base64 image data")
        }
        guard data.starts(with: [0xff, 0xd8]),
              let source = CGImageSourceCreateWithData(data as CFData, nil),
              CGImageSourceGetStatus(source) == .statusComplete,
              let image = CGImageSourceCreateImageAtIndex(source, 0, [kCGImageSourceShouldCacheImmediately: true] as CFDictionary),
              CGImageSourceGetStatusAtIndex(source, 0) == .statusComplete else {
            throw RunnerError.invalidResponse("JPEG illisible")
        }
        return (data, "\(data.count) octets · \(image.width)×\(image.height) px")
    }
}
