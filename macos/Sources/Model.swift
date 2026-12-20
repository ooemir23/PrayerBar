import AppKit
import AVFoundation
import StoreKit
import CoreLocation
import ServiceManagement
import UniformTypeIdentifiers
import UserNotifications

var prayerNames: [String] { (0..<6).map { PBCore.prayerName($0, language: currentLanguage) } }
let prayerDatives = ["İmsağa", "Güneşe", "Öğleye", "İkindiye", "Akşama", "Yatsıya"]

struct Place: Codable, Equatable {
    var name = "İstanbul"
    var latitude = 41.0082
    var longitude = 28.9784
    var timeZone = "Europe/Istanbul"
    var countryCode = "TR"
}

struct Prayer: Equatable {
    let index: Int
    let date: Date
}

/// Pure schedule math, shared by the UI, the alerts and the tests.
struct Schedule {
    let place: Place
    let method: Int
    let hanafi: Bool
    /// Times fetched from api.aladhan.com, keyed by `monthKey/day`. Missing days are calculated locally.
    var online: [String: [Int]] = [:]
    /// Manual correction in minutes per prayer.
    var offsets: [Int] = [0, 0, 0, 0, 0, 0]

    func monthKey(_ date: Date) -> String {
        let d = calendar.dateComponents([.year, .month], from: date)
        // Rounded to about 1 km, so location jitter does not refetch the month.
        let spot = String(format: "%.2f,%.2f", place.latitude, place.longitude)
        return "\(spot),\(place.timeZone),\(method),\(hanafi)/\(d.year!)-\(d.month!)"
    }

    /// Same request the Windows app makes.
    func monthURL(_ date: Date) -> URL {
        let d = calendar.dateComponents([.year, .month], from: date)
        var url = URLComponents(string: "https://api.aladhan.com/v1/calendar/\(d.year!)/\(d.month!)")!
        url.queryItems = [
            URLQueryItem(name: "latitude", value: String(format: "%.4f", place.latitude)),
            URLQueryItem(name: "longitude", value: String(format: "%.4f", place.longitude)),
            URLQueryItem(name: "method", value: String(method)),
            URLQueryItem(name: "school", value: hanafi ? "1" : "0"),
            URLQueryItem(name: "timezonestring", value: place.timeZone),
        ]
        return url.url!
    }

    /// Day of month -> six times in minutes. Empty if the reply is not usable.
    static func parseMonth(_ data: Data) -> [Int: [Int]] {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let days = root["data"] as? [[String: Any]] else { return [:] }
        var result: [Int: [Int]] = [:]
        for item in days {
            guard let timings = item["timings"] as? [String: String],
                  let date = item["date"] as? [String: Any],
                  let gregorian = date["gregorian"] as? [String: Any],
                  let day = (gregorian["day"] as? String).flatMap({ Int($0) }) else { continue }
            let minutes = ["Fajr", "Sunrise", "Dhuhr", "Asr", "Maghrib", "Isha"].compactMap { name -> Int? in
                // Values look like "06:46 (+03)".
                let parts = (timings[name] ?? "").prefix(5).split(separator: ":").compactMap { Int($0) }
                guard parts.count == 2, (0..<24).contains(parts[0]), (0..<60).contains(parts[1]) else { return nil }
                return parts[0] * 60 + parts[1]
            }
            if minutes.count == 6 { result[day] = minutes }
        }
        return result
    }

    var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: place.timeZone) ?? .current
        return c
    }

    func day(_ offset: Int, from now: Date) -> [Prayer] {
        let cal = calendar
        let noon = cal.date(bySettingHour: 12, minute: 0, second: 0, of: now)!
        let date = cal.date(byAdding: .day, value: offset, to: noon)!
        let d = cal.dateComponents([.year, .month, .day], from: date)
        let minutes = online["\(monthKey(date))/\(d.day!)"]
            ?? calculated(year: d.year!, month: d.month!, day: d.day!)
        return minutes.enumerated().map { i, m in
            Prayer(index: i, date: cal.date(bySettingHour: m / 60, minute: m % 60, second: 0, of: date)!
                + Double(offsets[i] * 60))
        }
    }

    private static var cache: [String: [Int]] = [:]

    private func calculated(year: Int, month: Int, day: Int) -> [Int] {
        let key = "\(place.latitude),\(place.longitude),\(place.timeZone),\(method),\(hanafi),\(year)-\(month)-\(day)"
        if let hit = Schedule.cache[key] { return hit }
        let minutes = PBCore.times(forYear: Int32(year), month: Int32(month), day: Int32(day),
                                   latitude: place.latitude, longitude: place.longitude,
                                   timeZone: place.timeZone, method: method, hanafi: hanafi).map(\.intValue)
        // A few timetables' worth; starting over is cheaper than tracking age.
        if Schedule.cache.count >= 128 { Schedule.cache = [:] }
        Schedule.cache[key] = minutes
        return minutes
    }

    /// The prayer period we are in and the one coming next.
    func state(at now: Date) -> (previous: Prayer, next: Prayer) {
        let all = day(-1, from: now) + day(0, from: now) + day(1, from: now)
        let i = all.firstIndex { $0.date > now }!
        return (all[i - 1], all[i])
    }
}

final class AppModel: NSObject, ObservableObject, CLLocationManagerDelegate, UNUserNotificationCenterDelegate, AVAudioPlayerDelegate {
    private let defaults = UserDefaults.standard
    private let manager = CLLocationManager()
    private var timer: Timer?
    private var activity: NSObjectProtocol?
    private var lastTick = Date()
    private var player: AVAudioPlayer?
    private let isBundled = Bundle.main.bundleIdentifier != nil

    @Published var now = Date()
    @Published var locationMessage = ""
    @Published var place = Place() { didSet { save(try? JSONEncoder().encode(place), "place") } }
    @Published var method = 13 { didSet { save(method, "method") } }
    @Published var hanafi = false { didSet { save(hanafi, "hanafi") } }
    @Published var autoLocation = true { didSet { save(autoLocation, "autoLocation") } }
    @Published var notify = true { didSet { save(notify, "notify") } }
    @Published var rules = Rule.defaults() { didSet { save(try? JSONEncoder().encode(rules), "rules") } }
    @Published var sound = "adhan_short" { didSet { save(sound, "sound") } }
    @Published var fajrSound = "same" { didSet { save(fajrSound, "fajrSound") } }
    @Published var preSound = "chime" { didSet { save(preSound, "preSound") } }
    @Published var volume = 80.0 { didSet { save(volume, "volume"); player?.volume = Float(volume / 100) } }
    @Published var bigReminder = false { didSet { save(bigReminder, "bigReminder") } }
    private let bigWindow = BigReminder()
    @Published var showLogo = true { didSet { save(showLogo, "showLogo") } }
    @Published var showSeconds = false { didSet { save(showSeconds, "showSeconds") } }
    @Published var displayStyle = plainStyle { didSet { save(displayStyle, "displayStyle") } }
    @Published var customTemplate = "{kisa}→{kalan_kisa}" { didSet { save(customTemplate, "customTemplate") } }
    private let logo = Bundle.main.url(forResource: "logo", withExtension: "png").flatMap { NSImage(contentsOf: $0) }

    private var drawnImage: (key: String, image: NSImage)?

    func menuImage(red: Bool) -> NSImage {
        let s = schedule
        let display = s.menuDisplay(style: Pro.style(displayStyle, pro: isPro), template: customTemplate, seconds: showSeconds,
                                    ramadan: ramadanMode, at: now)
        let prayer = s.state(at: now).next.index
        let key = "\(display.line1)|\(display.line2)|\(display.showPhaseIcon)|\(display.showDot)|\(prayer)|\(showLogo)|\(red)"
        if let drawn = drawnImage, drawn.key == key { return drawn.image }
        let image = menuBarImage(display, prayer: prayer, logo: showLogo ? logo : nil, red: red)
        drawnImage = (key, image)
        return image
    }

    @Published var language = 0 {
        didSet { save(language, "language"); currentLanguage = resolveLanguage(language) }
    }
    @Published var offsets = [0, 0, 0, 0, 0, 0] { didSet { save(offsets, "offsets") } }
    @Published var quietFullScreen = true { didSet { save(quietFullScreen, "quietFullScreen") } }
    @Published var showKerahat = true { didSet { save(showKerahat, "showKerahat") } }
    @Published var ramadanMode = true { didSet { save(ramadanMode, "ramadanMode") } }
    @Published var fridayReminder = true { didSet { save(fridayReminder, "fridayReminder") } }
    @Published var holidayReminders = true { didSet { save(holidayReminders, "holidayReminders") } }
    @Published var showExtraTimes = false { didSet { save(showExtraTimes, "showExtraTimes") } }
    @Published var muteUntil = Date.distantPast { didSet { save(muteUntil, "muteUntil") } }
    @Published var hotkey = false { didSet { save(hotkey, "hotkey"); applyHotkey() } }
    @Published var hotkeyFailed = false
    private let globalKey = Hotkey()
    @Published var isPro = false
    @Published var products: [Product] = []
    @Published var shopMessage = ""
    @Published var customSound = "" { didSet { save(customSound, "customSound") } }
    @Published var launchAtLogin = SMAppService.mainApp.status == .enabled

    @Published var onlineSync = true { didSet { save(onlineSync, "onlineSync") } }
    @Published private var online: [String: [Int]] = [:] { didSet { save(online, "online") } }
    private var attempts: [String: Date] = [:]

    var schedule: Schedule {
        Schedule(place: place, method: method, hanafi: hanafi, online: onlineSync ? online : [:], offsets: offsets)
    }

    /// Fetches the months around today once; a failed month is retried after 10 minutes.
    private func sync() {
        for offset in [-1, 0, 1] { fetch(schedule.calendar.date(byAdding: .day, value: offset, to: now)!) }
    }

    /// Online times of the month containing `date`, if not cached yet.
    func fetch(_ date: Date) {
        guard onlineSync, isBundled else { return }
        let s = schedule
        let key = s.monthKey(date)
        if online["\(key)/1"] != nil || Date().timeIntervalSince(attempts[key] ?? .distantPast) < 600 { return }
        attempts[key] = Date()
        let session = URLSession(configuration: .ephemeral)
        defer { session.finishTasksAndInvalidate() }
        session.dataTask(with: s.monthURL(date)) { [weak self] data, _, _ in
            let days = Schedule.parseMonth(data ?? Data())
            guard !days.isEmpty else { return }
            DispatchQueue.main.async {
                guard let self else { return }
                // Keep the cache small; a dropped month is fetched again when needed.
                if self.online.count > 800 {
                    self.online = [:]
                    self.attempts = [:]
                }
                for (day, minutes) in days { self.online["\(key)/\(day)"] = minutes }
            }
        }.resume()
    }

    private let imsakiyeWindow = ImsakiyeWindow()
    func showImsakiye() { imsakiyeWindow.show(self) }

    override init() {
        super.init()
        showLogo = defaults.object(forKey: "showLogo") as? Bool ?? true
        showSeconds = defaults.bool(forKey: "showSeconds")
        displayStyle = defaults.object(forKey: "displayStyle") as? Int ?? plainStyle
        customTemplate = defaults.string(forKey: "customTemplate") ?? customTemplate
        language = defaults.integer(forKey: "language")
        currentLanguage = resolveLanguage(language)
        if let data = defaults.data(forKey: "place"), let p = try? JSONDecoder().decode(Place.self, from: data) { place = p }
        method = defaults.object(forKey: "method") as? Int ?? method
        hanafi = defaults.object(forKey: "hanafi") as? Bool ?? hanafi
        autoLocation = defaults.object(forKey: "autoLocation") as? Bool ?? autoLocation
        notify = defaults.object(forKey: "notify") as? Bool ?? notify
        // The first Mac build had one reminder time for all prayers; keep that choice.
        rules = Rule.defaults(preMinutes: defaults.object(forKey: "preMinutes") as? Int ?? 15)
        if let data = defaults.data(forKey: "rules"), let r = try? JSONDecoder().decode([Rule].self, from: data),
           r.count == 6 { rules = r }
        fajrSound = defaults.string(forKey: "fajrSound") ?? fajrSound
        preSound = defaults.string(forKey: "preSound") ?? preSound
        volume = defaults.object(forKey: "volume") as? Double ?? volume
        bigReminder = defaults.bool(forKey: "bigReminder")
        if let o = defaults.array(forKey: "offsets") as? [Int], o.count == 6 { offsets = o }
        quietFullScreen = defaults.object(forKey: "quietFullScreen") as? Bool ?? true
        showKerahat = defaults.object(forKey: "showKerahat") as? Bool ?? true
        ramadanMode = defaults.object(forKey: "ramadanMode") as? Bool ?? true
        fridayReminder = defaults.object(forKey: "fridayReminder") as? Bool ?? true
        holidayReminders = defaults.object(forKey: "holidayReminders") as? Bool ?? true
        showExtraTimes = defaults.bool(forKey: "showExtraTimes")
        muteUntil = defaults.object(forKey: "muteUntil") as? Date ?? .distantPast
        hotkey = defaults.bool(forKey: "hotkey")
        customSound = defaults.string(forKey: "customSound") ?? customSound
        sound = defaults.string(forKey: "sound") ?? sound
        onlineSync = defaults.object(forKey: "onlineSync") as? Bool ?? onlineSync
        online = defaults.dictionary(forKey: "online") as? [String: [Int]] ?? [:]
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    /// Off while rendering snapshots, which must not change the user's settings.
    static var persists = true

    private func save(_ value: Any?, _ key: String) { if AppModel.persists { defaults.set(value, forKey: key) } }

    func start() {
        startShop()
        // Keeps App Nap from delaying prayer time alerts.
        activity = ProcessInfo.processInfo.beginActivity(options: .userInitiatedAllowingIdleSystemSleep,
                                                         reason: "Prayer time alerts")
        if isBundled {
            let center = UNUserNotificationCenter.current()
            center.delegate = self
            center.requestAuthorization(options: [.alert]) { _, _ in }
        }
        let t = Timer(timeInterval: 1, repeats: true) { [weak self] _ in self?.tick() }
        t.tolerance = 0.1
        RunLoop.main.add(t, forMode: .common)
        timer = t
        NotificationCenter.default.addObserver(forName: .NSSystemTimeZoneDidChange, object: nil, queue: .main) { [weak self] _ in
            self?.detectLocation()
        }
        applyHotkey()
        detectLocation()
    }

    private func applyHotkey() {
        // Only the running app owns a global key, not the snapshot or test runs.
        guard timer != nil else { return }
        hotkeyFailed = !globalKey.set(hotkey) { Hotkey.togglePanel() }
    }

    var isMuted: Bool { muteUntil > now }

    func muteForOneHour() { muteUntil = Date() + 3600 }

    func muteForToday() {
        muteUntil = Calendar.current.startOfDay(for: Calendar.current.date(byAdding: .day, value: 1, to: Date())!)
    }

    func refreshNow() {
        online = [:]
        attempts = [:]
        sync()
        detectLocation()
    }

    func testNotification() {
        post(L("Deneme bildirimi"), L("PrayerBar bildirimleri çalışıyor."))
        play(preSound)
    }

    func setCoordinates(latitude: Double, longitude: Double) -> Bool {
        guard (-90...90).contains(latitude), (-180...180).contains(longitude) else { return false }
        autoLocation = false
        locationMessage = ""
        place = Place(name: String(format: "%.3f, %.3f", latitude, longitude), latitude: latitude, longitude: longitude,
                      timeZone: TimeZone.current.identifier, countryCode: "")
        lastTick = Date()
        return true
    }

    private func tick() {
        let current = Date()
        // After sleep, stay quiet about times that passed long ago.
        if notify, muteUntil <= current, current.timeIntervalSince(lastTick) < 120 { fireAlerts(after: lastTick, upTo: current) }
        lastTick = current
        now = current
        sync()
    }

    private func fireAlerts(after: Date, upTo: Date) {
        let sounds = SoundChoices(entry: sound, fajr: fajrSound, pre: preSound)
        let s = schedule
        let due = s.specialAlerts(after: after, upTo: upTo, friday: fridayReminder, holidays: holidayReminders,
                                  rules: rules, sounds: sounds)
            + s.alerts(after: after, upTo: upTo, rules: rules, sounds: sounds)
        for alert in due { post(alert.title, place.name) }
        // Games, videos and presentations: the notification still arrives, silently.
        if due.isEmpty || (quietFullScreen && FullScreen.isActive) { return }
        if let last = due.compactMap(\.sound).last { play(last) }
        if bigReminder, let prayer = due.compactMap(\.reminderFor).last { showBigReminder(prayer) }
    }

    private func post(_ title: String, _ body: String) {
        guard isBundled else { return }
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: title, content: content, trigger: nil))
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler done: @escaping (UNNotificationPresentationOptions) -> Void) {
        done([.banner, .list])
    }

    func play(_ name: String) {
        stopSound()
        switch name {
        case "none": return
        case "chime": player = try? AVAudioPlayer(data: Tones.gentleChime())
        case "bell": player = try? AVAudioPlayer(data: Tones.warmBell())
        case "custom" where isPro: player = try? AVAudioPlayer(contentsOf: URL(fileURLWithPath: customSound))
        default:
            player = Bundle.main.url(forResource: name, withExtension: "mp3").flatMap { try? AVAudioPlayer(contentsOf: $0) }
        }
        // Like Windows: a sound that cannot be opened falls back to the chime.
        if player == nil { player = try? AVAudioPlayer(data: Tones.gentleChime()) }
        player?.volume = Float(volume / 100)
        player?.delegate = self
        player?.play()
    }

    func stopSound() {
        player?.stop()
        player = nil
    }

    func audioPlayerDidFinishPlaying(_ finished: AVAudioPlayer, successfully: Bool) {
        if finished === player { player = nil }
    }

    /// Without a prayer this previews the next one.
    func showBigReminder(_ prayer: Prayer? = nil) {
        let s = schedule
        let prayer = prayer ?? s.state(at: Date()).next
        let c = s.calendar.dateComponents([.hour, .minute], from: prayer.date)
        // A preview outside the reminder window shows a mostly full ring.
        let window = max(Double(rules[prayer.index].preMinutes) * 60, prayer.date.timeIntervalSinceNow * 1.25)
        let content = ReminderContent(prayer: prayer, timeText: String(format: "%02d:%02d", c.hour!, c.minute!),
                                      place: place.name, window: window)
        bigWindow.show(content) { [weak self] in self?.stopSound() }
    }

    var isReminding: Bool { notify && schedule.isReminding(at: now, rules: rules) }

    func chooseCustomSound() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.mp3, .wav]
        NSApp.activate(ignoringOtherApps: true)
        guard panel.runModal() == .OK, let url = panel.url else { return }
        let files = FileManager.default
        let folder = files.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("PrayerBar/CustomSound", isDirectory: true)
        let copy = folder.appendingPathComponent(url.lastPathComponent)
        do {
            try? files.removeItem(at: folder)
            try files.createDirectory(at: folder, withIntermediateDirectories: true)
            try files.copyItem(at: url, to: copy)
            customSound = copy.path
        } catch {
            customSound = url.path
        }
    }

    // MARK: Location

    func select(_ city: PBCity) {
        autoLocation = false
        locationMessage = ""
        place = Place(name: city.name, latitude: city.latitude, longitude: city.longitude,
                      timeZone: city.timeZone, countryCode: city.countryCode)
        method = PBCore.recommendedMethod(forCountry: city.countryCode)
        lastTick = Date()
    }

    func detectLocation() {
        guard autoLocation, isBundled else { return }
        switch manager.authorizationStatus {
        case .notDetermined: manager.requestWhenInUseAuthorization()
        case .denied, .restricted: locationMessage = L("Konum izni kapalı. Şehri elle seçebilirsiniz.")
        default: manager.requestLocation()
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        if manager.authorizationStatus != .notDetermined { detectLocation() }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        locationMessage = L("Konum alınamadı. Şehri elle seçebilirsiniz.")
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        CLGeocoder().reverseGeocodeLocation(location) { [weak self] marks, _ in
            DispatchQueue.main.async {
                // A manual choice made meanwhile wins.
                guard let self, self.autoLocation else { return }
                let mark = marks?.first
                let code = mark?.isoCountryCode ?? ""
                self.place = Place(name: mark?.locality ?? mark?.administrativeArea ?? L("Konumum"),
                                   latitude: location.coordinate.latitude, longitude: location.coordinate.longitude,
                                   timeZone: mark?.timeZone?.identifier ?? TimeZone.current.identifier,
                                   countryCode: code)
                if !code.isEmpty { self.method = PBCore.recommendedMethod(forCountry: code) }
                self.locationMessage = ""
                self.lastTick = Date()
            }
        }
    }

    /// Asked once. "Yes" is the default button, but nothing is added without the click.
    func askAboutLaunchAtLogin() {
        guard !defaults.bool(forKey: "askedLaunchAtLogin") else { return }
        save(true, "askedLaunchAtLogin")
        guard SMAppService.mainApp.status != .enabled else { return }
        let alert = NSAlert()
        alert.messageText = L("PrayerBar, Mac açılınca otomatik başlasın mı?")
        alert.informativeText = L("Bunu daha sonra ayarlardan değiştirebilirsiniz.")
        alert.addButton(withTitle: L("Evet"))
        alert.addButton(withTitle: L("Hayır"))
        NSApp.activate(ignoringOtherApps: true)
        if alert.runModal() == .alertFirstButtonReturn { setLaunchAtLogin(true) }
    }

    func setLaunchAtLogin(_ on: Bool) {
        do { try on ? SMAppService.mainApp.register() : SMAppService.mainApp.unregister() } catch {}
        launchAtLogin = SMAppService.mainApp.status == .enabled
    }
}
