import Foundation

public struct ACTMoment: Sendable {
    public let year, quarter, bm, day, hour, minute, second, month, weekday:Int
    public let concordant:Bool
    public let range:String
    public let ms:Int?
    public let bh:Int?
    public let available:Int
    public static let meanings = ["1🫒🍓 Règle + Modèle","2🍓 Modèle","3🍓🫐 Modèle + Action","4🫐 Action","5🫐🍋 Action + Retour","6🍋 Retour","7🍋🫒 Retour + Règle","8🫒 Règle"]
    public init(_ date:Date) {
        var c = Calendar(identifier:.gregorian)
        c.timeZone = TimeZone(identifier:"Europe/Paris")!
        let d = c.dateComponents([.year,.month,.day,.weekday,.hour,.minute,.second],from:date)
        year=d.year!; month=d.month!; day=d.day!; weekday=(d.weekday!+5)%7+1
        hour=d.hour!; minute=d.minute!; second=d.second!
        quarter=(month-1)/4+1; bm=(month-1)/2+1
        let first = c.date(from:DateComponents(year:year,month:bm*2-1,day:1))!
        let monday = c.date(byAdding:.day,value:(9-c.component(.weekday,from:first))%7,to:first)!
        let delta = c.dateComponents([.day],from:monday,to:c.startOfDay(for:date)).day!
        if (0..<56).contains(delta) { ms=delta/7+1 }
        else if delta < 0 {
            let previous = c.date(byAdding:.month,value:-2,to:first)!
            let offset = (9-c.component(.weekday,from:previous))%7
            let priorDay = c.dateComponents([.day],from:previous,to:c.startOfDay(for:date)).day! - offset
            ms = priorDay < 56 ? 8 : nil
        } else { ms=nil }
        let proof=Self.weekProof(date,calendar:c)
        let civilDay=day, civilMonth=month, civilBM=bm, index=ms, weekDay=weekday
        let assigned = (index == 8 && civilDay <= 3 && civilMonth%2 == 1) ? (civilBM == 1 ? 6 : civilBM-1) : civilBM
        concordant = proof.number == index && (index == nil || proof.bm == assigned) && proof.day == weekDay
        range=proof.range
        bh = (6..<22).contains(hour) ? (hour-6)/2+1 : nil
        available = bh == nil ? 0 : (7200-(hour%2*3600+minute*60+second))/60
    }
    // Independent check: locate the ISO week that contains the date, then
    // count its Monday among the Mondays of the fixed month pair.
    private static func weekProof(_ date:Date,calendar c:Calendar) -> (number:Int?,bm:Int,day:Int,range:String) {
        var iso=Calendar(identifier:.iso8601)
        iso.timeZone=c.timeZone
        guard let interval=iso.dateInterval(of:.weekOfYear,for:date),
              let sunday=c.date(byAdding:.day,value:6,to:interval.start) else { return (nil,0,0,"") }
        let monday=interval.start
        let month=c.component(.month,from:monday)
        let pair=(month+1)/2
        let year=c.component(.year,from:monday)
        let day=(c.dateComponents([.day],from:monday,to:c.startOfDay(for:date)).day ?? -1)+1
        var count=1
        var cursor=monday
        while let prior=c.date(byAdding:.day,value:-7,to:cursor),
              c.component(.year,from:prior)==year,
              (c.component(.month,from:prior)+1)/2==pair {
            count+=1
            cursor=prior
        }
        let range=String(format:"%02d/%02d – %02d/%02d",c.component(.day,from:monday),month,c.component(.day,from:sunday),c.component(.month,from:sunday))
        return count<=8 ? (count,pair,day,range) : (nil,pair,day,"Jour libre")
    }
    public var cycle:Int { ms == 8 && day <= 3 && month%2 == 1 ? (bm == 1 ? 6 : bm-1) : bm }
    public var cycleYear:Int { cycle == 6 && month == 1 ? year-1 : year }
    public var key:String { "\(year)-\(month)-\(day)-\(bh ?? 0)" }
    public var label:String {
        let week = ms.map { "MS\($0)/8 · J\(weekday)" } ?? "Jour libre"
        let slot = bh.map { "BH" + Self.meanings[$0-1] + " · \(available) min entières" } ?? "Hors BH · reprise à 06 h"
        return String(format:"Paris · %02d/%02d/%04d · %02d:%02d:%02d",day,month,year,hour,minute,second)
            + "\nQ\((cycle-1)/2+1) · BM\(cycle) · \(week)\n" + slot
    }
    public var path:String {
        let m = (hour%2)*60+minute
        return "0🖤 → 15 s #\((minute%2)*4+second/15+1) → 2 min #\(m/2+1) → ¼ h #\(m/15+1) → BH\(bh ?? 0) → J\(weekday) → " + (ms.map{"MS\($0)"} ?? "libre") + " → BM\(cycle) → Q\((cycle-1)/2+1) → \(cycleYear)⚪️"
    }
    public static func matches(_ phrase:String) -> Bool {
        ["act time live","act time","act temps live","acte time live","a c t time live","act time laive","temps actuel"].contains(LocalCommand.normalised(phrase))
    }
}

extension ACTMoment {
    public static func stops(_ phrase:String) -> Bool { LocalCommand(utterance:phrase) == .stop }
}
