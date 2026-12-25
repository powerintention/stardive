import SwiftUI
import AgentLoop

struct ACTLive:View {
    let stamp:Date?
    var body: some View {
        TimelineView(.periodic(from:.now,by:1)) { context in
            let now = ACTMoment(context.date)
            VStack(alignment:.leading,spacing:9) {
                Text("⏳ ACT TIME Live").font(.headline)
                Text(now.label).monospacedDigit()
                if now.concordant {
                    Text("✓ Double calcul · "+now.range).font(.footnote).foregroundStyle(.teal)
                } else {
                    Text("Désaccord ACT · missions suspendues").foregroundStyle(.orange)
                }
                if now.bh != nil { Text(now.path).font(.footnote).foregroundStyle(.secondary) }
                if let stamp {
                    Text("À la commande").font(.caption.bold())
                    Text(ACTMoment(stamp).label).font(.footnote)
                }
            }.frame(maxWidth:.infinity,alignment:.leading).padding().background(.teal.opacity(0.13),in:RoundedRectangle(cornerRadius:18))
        }
    }
}