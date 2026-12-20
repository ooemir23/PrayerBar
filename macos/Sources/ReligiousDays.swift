import Foundation

/// The religious days and nights of one Gregorian year, from the list the Windows app shows.
struct ReligiousDayRow: Identifiable {
    let id: Int
    let date: String
    let hijri: String
    let name: String
    let daysLeft: String
    let day: String
    let weekday: String
    let month: String
    let isNight: Bool
    let isPast: Bool
    var isNext = false

    /// This year, or the next one once nothing is left of this year.
    static func currentYear(now: Date, calendar: Calendar) -> Int {
        let year = calendar.component(.year, from: now)
        return list(year: year, now: now, calendar: calendar).allSatisfy(\.isPast) ? year + 1 : year
    }

    static func list(year: Int, now: Date, calendar: Calendar) -> [ReligiousDayRow] {
        let f = DateFormatter()
        f.locale = appLocale
        f.calendar = calendar
        f.timeZone = calendar.timeZone
        func text(_ date: Date, _ format: String) -> String {
            f.dateFormat = format
            return f.string(from: date)
        }
        var rows = PBCore.religiousDays(forYear: Int32(year)).enumerated().map { index, r in
            let date = calendar.date(from: DateComponents(year: Int(r.year), month: Int(r.month), day: Int(r.day), hour: 12))!
            let last = calendar.date(byAdding: .day, value: Int(r.span) - 1, to: date)!
            var label = text(date, "d MMM EEE")
            if r.span > 1 {
                let sameMonth = calendar.component(.month, from: date) == calendar.component(.month, from: last)
                label = "\(text(date, sameMonth ? "d" : "d MMM"))–\(text(last, "d MMM"))"
            }
            // A kandil night belongs to the evening, so its Hijri date is that of the next day.
            let hijriDate = calendar.date(byAdding: .day, value: r.isNight ? 1 : 0, to: date)!
            let h = calendar.dateComponents([.year, .month, .day], from: hijriDate)
            let left = calendar.dateComponents([.day], from: calendar.startOfDay(for: now),
                                               to: calendar.startOfDay(for: date)).day!
            // An Eid that has started but not ended is still current.
            let past = left + Int(r.span) - 1 < 0
            return ReligiousDayRow(
                id: index, date: label,
                hijri: PBCore.hijri(forYear: Int32(h.year!), month: Int32(h.month!), day: Int32(h.day!), language: currentLanguage),
                name: r.isArife ? L("Ramazan Bayramı Arefesi") : holidayNames[r.holiday],
                daysLeft: past ? "" : left <= 0 ? L("Bugün") : left == 1 ? L("Yarın") : String(format: L("%d gün"), left),
                day: r.span > 1 ? "\(text(date, "d"))–\(text(last, "d"))" : text(date, "d"),
                weekday: text(date, "EEE"), month: text(date, "LLLL"), isNight: r.isNight,
                isPast: past)
        }
        if let next = rows.firstIndex(where: { !$0.isPast }) { rows[next].isNext = true }
        return rows
    }
}
