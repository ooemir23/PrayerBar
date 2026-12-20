import Foundation

var failures = 0
func check(_ ok: Bool, _ what: String) {
    if !ok { failures += 1; print("FAIL: \(what)") }
}

func at(_ y: Int, _ m: Int, _ d: Int, _ h: Int, _ min: Int, _ zone: String) -> Date {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: zone)!
    return c.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
}

func offset(_ zone: String, _ date: Date) -> Int { TimeZone(identifier: zone)!.secondsFromGMT(for: date) }

// Every city in the shared list must map to a real time zone.
let letters = "abcdefghijklmnopqrstuvwxyz".map(String.init)
for city in (letters + [""]).flatMap({ PBCore.searchCities($0) }) {
    check(TimeZone(identifier: city.timeZone) != nil, "time zone of \(city.name): \(city.timeZone)")
}

let istanbul = Schedule(place: Place(), method: 13, hanafi: false)
let noon = at(2026, 12, 20, 12, 0, "Europe/Istanbul")
let today = istanbul.day(0, from: noon)
check(today.count == 6, "six times")
check(zip(today, today.dropFirst()).allSatisfy { $0.date < $1.date }, "times ascend")

let night = istanbul.state(at: at(2026, 12, 20, 23, 30, "Europe/Istanbul"))
check(night.previous.index == 5 && night.next.index == 0, "after isha, next is tomorrow's imsak")
let dawn = istanbul.state(at: at(2026, 12, 20, 1, 0, "Europe/Istanbul"))
check(dawn.previous.index == 5 && dawn.next.index == 0, "before imsak, previous is yesterday's isha")

// Windows zone names and IANA names must agree, including southern hemisphere DST.
for (windows, iana) in [("Cen. Australia Standard Time", "Australia/Adelaide"), ("GMT Standard Time", "Europe/London")] {
    for month: Int32 in [1, 7] {
        let a = PBCore.times(forYear: 2026, month: month, day: 15, latitude: -34.9, longitude: 138.6, timeZone: windows, method: 3, hanafi: false)
        let b = PBCore.times(forYear: 2026, month: month, day: 15, latitude: -34.9, longitude: 138.6, timeZone: iana, method: 3, hanafi: false)
        check(a == b, "\(windows) month \(month)")
    }
}
check(offset("Australia/Adelaide", at(2026, 1, 15, 12, 0, "UTC")) == 37800, "Adelaide summer offset")

// Online times: parsing, and preference over the local calculation.
let reply = #"{"data":[{"timings":{"Fajr":"06:46 (+03)","Sunrise":"08:18 (+03)","Dhuhr":"13:07 (+03)","Asr":"15:25 (+03)","Maghrib":"17:45 (+03)","Isha":"19:12 (+03)"},"date":{"gregorian":{"day":"20"}}}]}"#
let parsed = Schedule.parseMonth(Data(reply.utf8))
check(parsed[20] == [406, 498, 787, 925, 1065, 1152], "parse online month")
check(Schedule.parseMonth(Data("<html>".utf8)).isEmpty, "bad reply is ignored")
var synced = istanbul
synced.online["\(synced.monthKey(noon))/20"] = parsed[20]
check(synced.day(0, from: noon)[0].date == at(2026, 12, 20, 6, 46, "Europe/Istanbul"), "online time wins")
check(synced.day(1, from: noon)[0] == istanbul.day(1, from: noon)[0], "missing day is calculated")

// Alerts: reminder, at time, per prayer switches and sounds.
func due(_ h: Int, _ m: Int, rules: [Rule] = Rule.defaults(), sounds: SoundChoices = SoundChoices()) -> [Alert] {
    let t = at(2026, 12, 20, h, m, "Europe/Istanbul")
    return istanbul.alerts(after: t.addingTimeInterval(-1), upTo: t, rules: rules, sounds: sounds)
}
func clock(_ i: Int, minus: Int = 0) -> (Int, Int) {
    let d = today[i].date.addingTimeInterval(-Double(minus) * 60)
    return (istanbul.calendar.component(.hour, from: d), istanbul.calendar.component(.minute, from: d))
}
let (ph, pm) = clock(2, minus: 15), (oh, om) = clock(2), (ih, im) = clock(0), (sh, sm) = clock(1)
check(due(ph, pm) == [Alert(title: "Öğleye 15 dakika kaldı", sound: "chime", reminderFor: today[2])], "reminder before dhuhr")
check(due(oh, om) == [Alert(title: "Öğle Vakti Girdi", sound: "adhan_short")], "dhuhr adhan")
check(due(ih, im, sounds: SoundChoices(fajr: "bell")) == [Alert(title: "İmsak Vakti Girdi", sound: "bell")], "imsak sound")
check(due(sh, sm) == [Alert(title: "Güneş Vakti Girdi", sound: nil)], "sunrise is silent by default")
var custom = Rule.defaults()
custom[2] = Rule(atTime: false, preMinutes: 30, playSound: false)
check(due(oh, om, rules: custom).isEmpty, "at-time switched off")
check(due(ph, pm, rules: custom).isEmpty, "old reminder time no longer fires")
let (qh, qm) = clock(2, minus: 30)
check(due(qh, qm, rules: custom) == [Alert(title: "Öğleye 30 dakika kaldı", sound: nil, reminderFor: today[2])], "silent 30 minute reminder")
check(Tones.gentleChime().count == 44 + 39690 * 2, "chime length")
check(Tones.warmBell().count == 44 + 63945 * 2, "bell length")

// Red menu bar: only inside the reminder window of the next prayer.
func reminding(_ minutesBefore: Int, _ rules: [Rule] = Rule.defaults()) -> Bool {
    istanbul.isReminding(at: today[2].date.addingTimeInterval(-Double(minutesBefore) * 60), rules: rules)
}
check(!reminding(16), "not red before the window")
check(reminding(15) && reminding(1), "red inside the window")
check(!reminding(0), "not red once the time arrives")
var noReminder = Rule.defaults()
noReminder[2].preMinutes = 0
check(!reminding(5, noReminder), "not red when the reminder is off")

// Offsets move a prayer.
var shifted = istanbul
shifted.offsets = [0, 0, 3, 0, 0, 0]
check(shifted.day(0, from: noon)[2].date == today[2].date + 180, "offset applies")

// Kerahat windows.
check(istanbul.kerahat(at: today[1].date + 60) == "Kerahat · İşrak öncesi", "after sunrise")
check(istanbul.kerahat(at: today[2].date - 60) == "Kerahat · İstiva öncesi", "before dhuhr")
check(istanbul.kerahat(at: today[4].date - 60) == "Kerahat · İsfirar öncesi", "before maghrib")
check(istanbul.kerahat(at: today[2].date + 60) == nil, "no kerahat after dhuhr")

// Ramadan names (Diyanet 2026: starts 19 February).
let ramadan = at(2026, 2, 25, 12, 0, "Europe/Istanbul")
check(istanbul.countdownTitle(for: 4, at: ramadan, ramadanMode: true).dative == "İftara", "iftar")
check(istanbul.countdownTitle(for: 4, at: ramadan, ramadanMode: false).dative == "Akşama", "ramadan mode off")
check(istanbul.countdownTitle(for: 4, at: noon, ramadanMode: true).short == "Akşam", "outside ramadan")

let extra = istanbul.extraTimes(at: noon)
check(extra[0].1 == today[1].date + 2700 && extra[1].1 < extra[2].1 && extra[1].1 > today[4].date, "extra times")

// Friday and religious days.
func special(_ date: Date, friday: Bool = true, holidays: Bool = true) -> [String] {
    istanbul.specialAlerts(after: date - 1, upTo: date, friday: friday, holidays: holidays,
                           rules: Rule.defaults(), sounds: SoundChoices()).map(\.title)
}
let fridayDhuhr = istanbul.day(0, from: at(2026, 12, 25, 9, 0, "Europe/Istanbul"))[2].date
check(special(fridayDhuhr - 2700).count == 1, "friday reminder")
check(special(fridayDhuhr - 2700, friday: false).isEmpty, "friday off")
check(special(today[2].date - 2700).isEmpty, "not on sunday")
check(special(at(2026, 8, 24, 20, 0, "Europe/Istanbul")) == ["Bu gece: Mevlid Kandili"], "kandil")
check(special(at(2026, 8, 24, 20, 0, "Europe/Istanbul"), holidays: false).isEmpty, "holidays off")
let eidPrayer = istanbul.day(0, from: at(2026, 3, 20, 9, 0, "Europe/Istanbul"))[1].date + 2700
check(special(eidPrayer - 12 * 3600).first?.hasPrefix("Yarın Ramazan Bayramı namazı") == true, "eid reminder")

// Full screen detection on a notched 1470x956 screen.
let screen = CGSize(width: 1470, height: 956)
check(FullScreen.covers(window: screen, screen: screen, notch: 32), "whole screen")
check(FullScreen.covers(window: CGSize(width: 1470, height: 924), screen: screen, notch: 32), "below the notch")
check(!FullScreen.covers(window: CGSize(width: 1470, height: 923), screen: screen, notch: 32), "zoomed window")
check(!FullScreen.covers(window: CGSize(width: 1470, height: 923), screen: screen, notch: 0), "menu bar visible")

// Timetables.
func table(_ date: Date, offset: Int = 0, ramadan: Bool = false) -> Imsakiye {
    Imsakiye(schedule: istanbul, now: date, monthOffset: offset, ramadan: ramadan)
}
let december = table(noon)
check(december.rows.count == 31 && december.fileName == "imsakiye_2026_12", "December")
check(december.rows.filter(\.isToday).count == 1 && december.rows[19].isToday, "today is marked")
check(table(at(2026, 12, 1, 12, 0, "Europe/Istanbul")).fileName == "imsakiye_2026_12", "first of the month")
check(table(noon, offset: 1).fileName == "imsakiye_2027_01", "next month")
check(table(noon, offset: 2).rows.count == 28, "February")
let fasting = table(at(2026, 2, 25, 12, 0, "Europe/Istanbul"), ramadan: true)
check(fasting.rows.count == 30 && fasting.rows[0].date.hasPrefix("19 Şub"), "Ramadan 2026 starts 19 February")
check(table(noon, ramadan: true).fileName == "imsakiye_ramazan_2027", "next Ramadan")
let csv = december.csv().components(separatedBy: "\r\n")
check(csv.count == 34 && csv[1].split(separator: ";").count == 8 && csv[2].split(separator: ";").count == 8, "CSV shape")
check(december.html().components(separatedBy: "<tr>").count == 33, "HTML rows")

// Religious days (Diyanet 2026).
func days(_ date: Date, year: Int = 2026) -> [ReligiousDayRow] {
    ReligiousDayRow.list(year: year, now: date, calendar: istanbul.calendar)
}
let listed = days(noon)
check(listed.count == 12, "twelve entries in 2026")
check(listed.allSatisfy(\.isPast), "all past on 20 December")
check(days(noon, year: 2027).filter(\.isNext).count == 1, "next one is marked")
let secondDayOfEid = days(at(2026, 3, 21, 12, 0, "Europe/Istanbul"))
check(secondDayOfEid.first(where: \.isNext)?.name == "Ramazan Bayramı", "running Eid is current")
check(secondDayOfEid.first(where: \.isNext)?.daysLeft == "Bugün", "running Eid says today")
check(days(at(2026, 3, 18, 12, 0, "Europe/Istanbul")).first(where: \.isNext)?.daysLeft == "Yarın", "eve of Eid")

check(ReligiousDayRow.currentYear(now: noon, calendar: istanbul.calendar) == 2027, "year end shows next year")
check(ReligiousDayRow.currentYear(now: ramadan, calendar: istanbul.calendar) == 2026, "mid year stays")

// Every Hijri month name must come through, including the ones starting with Ş.
var hijriMonths = Set<String>()
for offset in 0..<360 {
    let c = istanbul.calendar.dateComponents([.year, .month, .day], from: noon + Double(offset) * 86400)
    let text = PBCore.hijri(forYear: Int32(c.year!), month: Int32(c.month!), day: Int32(c.day!), language: 1)
    check(text.split(separator: " ").count == 3, "Hijri date of day \(offset): '\(text)'")
    hijriMonths.insert(String(text.split(separator: " ").dropFirst().first ?? ""))
}
check(hijriMonths.count == 12 && hijriMonths.isSuperset(of: ["Şaban", "Şevval"]), "all twelve months")

// Languages.
check(resolveLanguage(0, preferred: ["tr-TR", "en-US"]) == 1, "system Turkish")
check(resolveLanguage(0, preferred: ["ja-JP", "de-DE"]) == 4, "first supported")
check(resolveLanguage(0, preferred: ["ja-JP"]) == 2, "English fallback")
check(resolveLanguage(12, preferred: ["tr"]) == 12, "manual choice")
let sources = ["Views", "ImsakiyeView", "BigReminder", "Model", "Daily", "Imsakiye", "ReligiousDays", "Store"]
    .map { try! String(contentsOfFile: "macos/Sources/\($0).swift", encoding: .utf8) }.joined()
let keys = try! NSRegularExpression(pattern: #"\bL\("((?:[^"\\]|\\.)*)"\)"#)
    .matches(in: sources, range: NSRange(sources.startIndex..., in: sources))
    .map { String(sources[Range($0.range(at: 1), in: sources)!]) }
check(keys.count > 60, "found the texts: \(keys.count)")
for language in 2...12 {
    currentLanguage = language
    for key in keys {
        let translated = PBCore.windowsText(key, language: language) != nil || macTexts[key] != nil
        check(translated && !L(key).isEmpty, "\(languageCodes[language - 1]) translation of \(key)")
        for spec in ["%@", "%d"] where key.contains(spec) {
            check(L(key).contains(spec), "\(languageCodes[language - 1]) keeps \(spec) in \(key)")
        }
    }
    for i in 0..<6 {
        check(!prayerNames[i].isEmpty && !PBCore.atTimeTitle(i, language: language).isEmpty
              && PBCore.reminderTitle(i, minutes: 15, language: language).contains("15")
              && !PBCore.untilLine(i, language: language, ramadan: true).isEmpty, "prayer texts \(language)/\(i)")
    }
    for h in 1...11 {
        check(PBCore.holidayLine(h, tonight: true, language: language).contains(holidayNames[h])
              && PBCore.eidBody(h, time: "07:00", city: "Ankara", language: language).contains("Ankara"),
              "holiday texts \(language)/\(h)")
    }
}
currentLanguage = 1

// Menu bar styles, through the Windows formatter. 14:00, so the next prayer is Asr.
let afternoon = at(2026, 12, 20, 14, 0, "Europe/Istanbul")
func shown(_ style: Int, _ template: String = "", seconds: Bool = false) -> PBDisplay {
    istanbul.menuDisplay(style: style, template: template, seconds: seconds, ramadan: true, at: afternoon)
}
check(shown(plainStyle).line1.hasPrefix("İkindi 1:"), "plain: \(shown(plainStyle).line1)")
check(shown(0).line1 == "İkindiye" && !shown(0).line2.isEmpty, "classic: \(shown(0).line1)")
check(shown(1).line1.hasPrefix("İ→1"), "arrow: \(shown(1).line1)")
check(shown(3).line1.hasPrefix("İkindi · 15:"), "with time: \(shown(3).line1)")
check(shown(4).showPhaseIcon && shown(6).showDot, "icon and dot")
check(shown(7).line2.hasPrefix("15:"), "next prayer time")
check(shown(8, "{vakit} {saat}\\n{kalan}").line1.hasPrefix("İkindi 15:") && !shown(8, "{vakit}\\n{kalan}").line2.isEmpty, "template")
for language in 1...12 {
    currentLanguage = language
    for style in -1...8 {
        check(!shown(style).line1.isEmpty && !shown(style, seconds: true).line1.isEmpty, "style \(style) in \(language)")
        let image = menuBarImage(shown(style), prayer: 3, logo: nil, red: false)
        check(image.size.width > 20 && image.size.height == 22, "image of style \(style)")
    }
}
currentLanguage = 1

currentLanguage = 1
check(L("PrayerBar bildirimleri çalışıyor.") == "EzanBar bildirimleri çalışıyor.", "Turkish name")
currentLanguage = 2
check(L("PrayerBar bildirimleri çalışıyor.") == "AzanBar notifications are working.", "name elsewhere")
currentLanguage = 1

check(Pro.style(3, pro: false) == 3 && Pro.style(plainStyle, pro: false) == plainStyle, "free styles")
check(Pro.style(4, pro: false) == plainStyle && Pro.style(8, pro: true) == 8, "pro styles")

// Print a sample day so it can be compared with a published timetable.
let cal = istanbul.calendar
print("İstanbul 2026-12-20:", today.map { String(format: "%02d:%02d", cal.component(.hour, from: $0.date), cal.component(.minute, from: $0.date)) }.joined(separator: " "))
print("Qibla:", Int(PBCore.qibla(forLatitude: 41.0082, longitude: 28.9784).rounded()))

if failures > 0 { exit(1) }
print("All macOS tests passed")
