// Local route diagnostics, build 64.
import Foundation

extension RunnerError {
    public var mayObserve64:Bool {
        switch self {
        case .timeout, .rpc, .unreachable: return true
        default: return false
        }
    }

    public var summary64:String {
        switch self {
        case let .rpc(code,message):
            let short=message.split(whereSeparator:{$0.isWhitespace}).joined(separator:" ").prefix(160)
            return "RPC "+String(code)+" · "+String(short)
        case .timeout: return "Délai dépassé. Vérifie le serveur iCTRL avant de réessayer."
        case .unreachable: return "Serveur inaccessible. Relance le serveur local iCTRL."
        case .phoneLocked: return "Déverrouille l’iPad."
        case .unauthorized: return "Accès refusé. Vérifie la liaison iCTRL et l’heure de l’iPad."
        case .notPaired, .pairingDenied, .pairingBusy: return "Appairage iCTRL indisponible."
        case let .rejected(status,_,_): return "Refus HTTP "+String(status)
        case .invalidResponse: return "Réponse iCTRL invalide."
        case .unknownElement: return "Élément absent. Observe à nouveau l’écran."
        case .notAPhoneAction: return "Action non prise en charge par iCTRL."
        }
    }
}
