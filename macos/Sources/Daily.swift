import Foundation

/// Index = HolidayId in src/core/prayer_calc.h.
var holidayNames: [String] { [""] + (1...11).map { PBCore.holidayName($0, language: currentLanguage) } }

extension Schedule {
    private func ymd(_ date: Date) -> (Int32, Int32, Int32) {
        let d = calendar.dateComponents([.year, .month, .day], from: date)
        return (Int32(d.year!), Int32(d.month!), Int32(d.day!))
    }

    func isRamadan(_ now: Date) -> Bool {
        let (y, m, d) = ymd(now)
        return PBCore.hijriMonth(forYear: y, month: m, day: d) == 9
    }

    /// "Sahura" / "İftara" during Ramadan, the usual dative name otherwise.
    func countdownTitle(for prayer: Int, at now: Date, ramadanMode: Bool) -> (short: String, dative: String) {
        if ramadanMode && isRamadan(now) {
            if prayer == 0 { return (L("Sahur"), "Sahura") }
            if prayer == 4 { return (L("İftar"), "İftara") }
        }
        return (prayerNames[prayer], prayerDatives[prayer])
    }

    /// Same windows as ComputeKerahatStatus: 45 minutes after sunrise, before dhuhr and before maghrib.
    func kerahat(at now: Date) -> String? {
        let today = day(0, from: now)
        let window: TimeInterval = 45 * 60
        if now >= today[1].date && now < today[1].date + window { return L("Kerahat · İşrak öncesi") }
        if now >= today[2].date - window && now < today[2].date { return L("Kerahat · İstiva öncesi") }
        if now >= today[4].date - window && now < today[4].date { return L("Kerahat · İsfirar öncesi") }
        return nil
    }

    /// Duha, Islamic midnight and the start of the last third of the night (ComputeExtraTimes).
    func extraTimes(at now: Date) -> [(String, Date)] {
        let today = day(0, from: now)
        let night = day(1, from: now)[0].date.timeIntervalSince(today[4].date)
        return [(L("Kuşluk"), today[1].date + 45 * 60),
                (L("Gece yarısı"), today[4].date + (night / 2 / 60).rounded(.down) * 60),
                (L("Teheccüd"), today[4].date + (night * 2 / 3 / 60).rounded(.down) * 60)]
    }

    /// Friday and religious day reminders, with the Windows app's timing.
    func specialAlerts(after: Date, upTo: Date, friday: Bool, holidays: Bool,
                       rules: [Rule], sounds: SoundChoices) -> [Alert] {
        func due(_ date: Date) -> Bool { date > after && date <= upTo }
        var result: [Alert] = []
        let today = day(0, from: upTo)
        if friday && calendar.component(.weekday, from: upTo) == 6 && due(today[2].date - 45 * 60) {
            result.append(Alert(title: L("Cuma namazına yaklaşık 45 dakika kaldı. Hayırlı Cumalar!"),
                                sound: rules[2].playSound ? sounds.pre : nil))
        }
        guard holidays else { return result }
        let (y, m, d) = ymd(upTo)
        var isNight: ObjCBool = false
        let id = PBCore.holidayEve(forYear: y, month: m, day: d, isNight: &isNight)
        if id == 9 || id == 11 {
            // Eid prayer is about 45 minutes after sunrise; remind 12 hours ahead.
            let prayer = day(1, from: upTo)[1].date + 45 * 60
            if due(prayer - 12 * 3600) {
                let c = calendar.dateComponents([.hour, .minute], from: prayer)
                let time = String(format: "%02d:%02d", c.hour!, c.minute!)
                result.append(Alert(title: PBCore.eidBody(id, time: time, city: place.name, language: currentLanguage),
                                    sound: sounds.pre))
            }
        } else if id > 0 && due(calendar.date(bySettingHour: 20, minute: 0, second: 0, of: upTo)!) {
            result.append(Alert(title: PBCore.holidayLine(id, tonight: isNight.boolValue, language: currentLanguage),
                                sound: sounds.pre))
        }
        return result
    }
}
