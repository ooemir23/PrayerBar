import Foundation

/// The rows of a monthly or Ramadan timetable and its exports.
struct Imsakiye {
    struct Row: Identifiable {
        let id: Date
        let date: String
        let hijri: String
        let times: [String]
        let isToday: Bool
        let isFriday: Bool
        let isPast: Bool
    }

    let title: String
    let period: String
    let rows: [Row]
    let fileName: String

    /// `monthOffset` counts from the current month. Ramadan is 30 days from its first day, as on Windows.
    init(schedule: Schedule, now: Date, monthOffset: Int, ramadan: Bool) {
        let cal = schedule.calendar
        let today = cal.date(bySettingHour: 12, minute: 0, second: 0, of: now)!
        func text(_ date: Date, _ format: String) -> String {
            let f = DateFormatter()
            f.locale = appLocale
            f.calendar = cal
            f.timeZone = cal.timeZone
            f.dateFormat = format
            return f.string(from: date)
        }
        func parts(_ date: Date) -> (Int32, Int32, Int32) {
            let d = cal.dateComponents([.year, .month, .day], from: date)
            return (Int32(d.year!), Int32(d.month!), Int32(d.day!))
        }

        let dates: [Date]
        if ramadan {
            let (y, m, d) = parts(today)
            let s = PBCore.ramadanStart(forYear: y, month: m, day: d).map(\.intValue)
            let start = cal.date(from: DateComponents(year: s[0], month: s[1], day: s[2], hour: 12))!
            dates = (0..<30).map { cal.date(byAdding: .day, value: $0, to: start)! }
            period = "\(L("Ramazan İmsakiyesi")) \(text(start, "yyyy"))"
            fileName = "imsakiye_ramazan_\(text(start, "yyyy"))"
        } else {
            let first = cal.date(byAdding: .month, value: monthOffset,
                                 to: cal.date(bySetting: .day, value: 1, of: today).map {
                                     // `bySetting` searches forward, so step back to this month's first day.
                                     cal.component(.day, from: today) == 1 ? $0 : cal.date(byAdding: .month, value: -1, to: $0)!
                                 }!)!
            dates = cal.range(of: .day, in: .month, for: first)!.map { cal.date(byAdding: .day, value: $0 - 1, to: first)! }
            period = text(first, "LLLL yyyy")
            fileName = "imsakiye_\(text(first, "yyyy_MM"))"
        }

        title = "\(schedule.place.name) — \(period)"
        rows = dates.map { date in
            let (y, m, d) = parts(date)
            return Row(id: date, date: text(date, "d MMM EEE"),
                       hijri: PBCore.hijri(forYear: y, month: m, day: d, language: currentLanguage),
                       times: schedule.day(0, from: date).map { text($0.date, "HH:mm") },
                       isToday: cal.isDate(date, inSameDayAs: now),
                       isFriday: cal.component(.weekday, from: date) == 6,
                       isPast: date < today && !cal.isDate(date, inSameDayAs: now))
        }
    }

    private var header: [String] { [L("Tarih"), L("Hicri")] + prayerNames }

    private func cells(_ row: Row) -> [String] {
        ["\(row.date) \(Calendar.current.component(.year, from: row.id))", row.hijri] + row.times
    }

    /// Semicolons and a byte order mark, so Excel opens it with Turkish letters intact.
    func csv() -> String {
        let lines = [title, header.joined(separator: ";")] + rows.map { cells($0).joined(separator: ";") }
        return "\u{FEFF}" + lines.joined(separator: "\r\n") + "\r\n"
    }

    func html() -> String {
        func escape(_ s: String) -> String {
            s.replacingOccurrences(of: "&", with: "&amp;").replacingOccurrences(of: "<", with: "&lt;")
                .replacingOccurrences(of: ">", with: "&gt;")
        }
        func tr(_ values: [String], _ tag: String) -> String {
            "<tr>" + values.map { "<\(tag)>\(escape($0))</\(tag)>" }.joined() + "</tr>"
        }
        return """
        <!doctype html><html lang="\(languageCodes[currentLanguage - 1])" dir="\(isRightToLeft ? "rtl" : "ltr")"><meta charset="utf-8"><title>\(escape(title))</title>
        <style>body{font:13px -apple-system,sans-serif;margin:24px}h1{font-size:20px;color:#0f766e}
        table{border-collapse:collapse;width:100%}th,td{border:1px solid #ddd;padding:4px 8px;text-align:center}
        th{background:#0f766e;color:#fff}tr:nth-child(even){background:#f4f8f7}</style>
        <h1>\(escape(title))</h1><p>\(appName)</p><table>
        \(tr(header, "th"))
        \(rows.map { tr(cells($0), "td") }.joined(separator: "\n"))
        </table></html>
        """
    }
}
