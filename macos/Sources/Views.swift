import SwiftUI

private let accent = Color(red: 0.06, green: 0.46, blue: 0.43)

struct MenuLabel: View {
    @ObservedObject var model: AppModel
    var body: some View { Image(nsImage: model.menuImage(red: model.isReminding)) }
}

enum Page { case times, alerts, settings, appearance, pro }

struct PanelView: View {
    @ObservedObject var model: AppModel
    @State var page = Page.times

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            switch page {
            case .times: main
            case .alerts: AlertsView(model: model, openPro: { page = .pro })
            case .settings:
                SettingsView(model: model, openAppearance: { page = .appearance })
                Button(L("PrayerBar Pro ve destek") + " ›") { page = .pro }
            case .appearance: AppearanceView(model: model, openPro: { page = .pro })
            case .pro: ProView(model: model)
            }
            Divider()
            HStack {
                if page == .times {
                    Button(L("Bildirimler")) { page = .alerts }
                    Button(L("Ayarlar")) { page = .settings }
                } else {
                    Button(L("‹ Vakitler")) { page = .times }
                }
                Spacer()
                Button { model.stopSound() } label: {
                    Image(systemName: "speaker.slash.fill") // the text did not fit beside the other buttons
                }
                .help(L("Sesi durdur"))
                Button(L("Çıkış")) { NSApp.terminate(nil) }
            }
        }
        .padding(16)
        .frame(width: 320)
        .environment(\.layoutDirection, layoutDirection)
    }

    @ViewBuilder private var main: some View {
        let schedule = model.schedule
        let (previous, next) = schedule.state(at: model.now)
        let today = schedule.day(0, from: model.now)
        let total = next.date.timeIntervalSince(previous.date)
        let left = max(0, Int(next.date.timeIntervalSince(model.now).rounded(.up)))
        let d = schedule.calendar.dateComponents([.year, .month, .day], from: model.now)

        HStack(alignment: .firstTextBaseline) {
            Text(model.place.name).font(.title3.bold())
            Spacer()
            Text(PBCore.hijri(forYear: Int32(d.year!), month: Int32(d.month!), day: Int32(d.day!), language: currentLanguage))
                .font(.caption).foregroundStyle(.secondary)
        }
        VStack(alignment: .leading, spacing: 4) {
            Text(PBCore.untilLine(next.index, language: currentLanguage,
                                  ramadan: model.ramadanMode && schedule.isRamadan(model.now))).font(.caption).foregroundStyle(.secondary)
            Text(String(format: "%02d:%02d:%02d", left / 3600, left / 60 % 60, left % 60))
                .font(.system(size: 34, weight: .semibold).monospacedDigit())
            ProgressView(value: min(1, max(0, model.now.timeIntervalSince(previous.date) / total))).tint(accent)
        }
        if model.showKerahat, let warning = schedule.kerahat(at: model.now) {
            Label(warning, systemImage: "exclamationmark.triangle.fill").font(.caption).foregroundStyle(.orange)
        }
        if model.isMuted {
            Label(String(format: L("Bildirimler %@ saatine kadar susturuldu"), time(model.muteUntil, schedule)), systemImage: "bell.slash.fill")
                .font(.caption).foregroundStyle(.secondary)
        }
        VStack(spacing: 2) {
            ForEach(today, id: \.index) { p in
                HStack {
                    Text(prayerNames[p.index])
                    Spacer()
                    Text(time(p.date, schedule)).monospacedDigit()
                }
                .fontWeight(p == next ? .bold : .regular)
                .padding(.vertical, 4).padding(.horizontal, 8)
                .background(p == next ? accent.opacity(0.22) : .clear, in: RoundedRectangle(cornerRadius: 6))
            }
        }
        if model.showExtraTimes {
            HStack {
                ForEach(schedule.extraTimes(at: model.now), id: \.0) { name, date in
                    VStack { Text(name).foregroundStyle(.secondary); Text(time(date, schedule)).monospacedDigit() }
                        .frame(maxWidth: .infinity)
                }
            }
            .font(.caption)
        }
        Button(L("İmsakiye ve dini günler…")) { model.showImsakiye() }
        Text(String(format: L("Kıble: kuzeyden %d°"),
                    Int(PBCore.qibla(forLatitude: model.place.latitude, longitude: model.place.longitude).rounded())))
            .font(.caption).foregroundStyle(.secondary)
        if !model.locationMessage.isEmpty {
            Text(model.locationMessage).font(.caption).foregroundStyle(.orange)
        }
    }

    private func time(_ date: Date, _ schedule: Schedule) -> String {
        let c = schedule.calendar.dateComponents([.hour, .minute], from: date)
        return String(format: "%02d:%02d", c.hour!, c.minute!)
    }
}

struct SettingsView: View {
    @ObservedObject var model: AppModel
    var openAppearance: () -> Void = {}
    @State private var query = ""
    @State private var latitude = ""
    @State private var longitude = ""
    @State private var badCoordinates = false

    var body: some View {
        Text(L("Ayarlar")).font(.title3.bold())
        Toggle(L("Konumu otomatik algıla"), isOn: Binding(
            get: { model.autoLocation },
            set: { model.autoLocation = $0; model.detectLocation() }))
        TextField(L("Şehir ara (ör. Konya)"), text: $query).textFieldStyle(.roundedBorder)
        if !query.isEmpty {
            VStack(alignment: .leading, spacing: 4) {
                ForEach(PBCore.searchCities(query), id: \.self) { city in
                    Button("\(city.name), \(city.country)") { model.select(city); query = "" }
                        .buttonStyle(.link)
                }
            }
        }
        Picker(L("Hesaplama"), selection: $model.method) {
            ForEach(PBCore.methods(), id: \.value) { Text(methodName($0.value, $0.name)).tag($0.value) }
        }
        Toggle(L("İkindi: Hanefi"), isOn: $model.hanafi)
        Toggle(L("Vakitleri internetten güncelle (Aladhan)"), isOn: $model.onlineSync)
        DisclosureGroup(L("Elle koordinat gir")) {
            HStack {
                TextField(L("Enlem"), text: $latitude)
                TextField(L("Boylam"), text: $longitude)
                Button(L("Uygula")) {
                    func number(_ s: String) -> Double? { Double(s.replacingOccurrences(of: ",", with: ".")) }
                    if let a = number(latitude), let o = number(longitude) {
                        badCoordinates = !model.setCoordinates(latitude: a, longitude: o)
                    } else {
                        badCoordinates = true
                    }
                }
            }
            .textFieldStyle(.roundedBorder)
            if badCoordinates { Text(L("Geçerli bir enlem ve boylam girin.")).font(.caption).foregroundStyle(.orange) }
        }
        DisclosureGroup(L("Vakit düzeltmesi (dakika)")) {
            ForEach(0..<6, id: \.self) { i in
                Stepper("\(prayerNames[i]): \(model.offsets[i])", value: $model.offsets[i], in: -30...30)
            }
        }
        Divider()
        Button(L("Menü çubuğu görünümü") + " ›", action: openAppearance)
        Toggle(L("Kerahat vaktini göster"), isOn: $model.showKerahat)
        Toggle(L("Ramazan'da İftar/Sahur sayacı"), isOn: $model.ramadanMode)
        Toggle(L("Kuşluk, gece yarısı, teheccüd"), isOn: $model.showExtraTimes)
        Toggle(L("⌥⌘P kısayolu ile aç/kapat"), isOn: $model.hotkey)
        if model.hotkeyFailed { Text(L("Kısayol başka bir uygulamada kullanılıyor.")).font(.caption).foregroundStyle(.orange) }
        Button(L("Konumu ve vakitleri şimdi yenile")) { model.refreshNow() }
        Divider()
        Picker(L("Dil"), selection: $model.language) {
            Text(L("Sistem dili")).tag(0)
            ForEach(1...12, id: \.self) { Text(languageNames[$0 - 1]).tag($0) }
        }
        Toggle(L("Mac açılınca başlat"), isOn: Binding(
            get: { model.launchAtLogin }, set: { model.setLaunchAtLogin($0) }))
    }
}

struct AlertsView: View {
    @ObservedObject var model: AppModel
    var openPro: () -> Void = {}

    var body: some View {
        Text(L("Bildirimler")).font(.title3.bold())
        Toggle(L("Bildirimler açık"), isOn: $model.notify)
        HStack {
            Text(L("Sustur:"))
            Button(L("1 saat")) { model.muteForOneHour() }
            Button(L("Bugün")) { model.muteForToday() }
            if model.isMuted { Button(L("Sesi aç")) { model.muteUntil = .distantPast } }
            Spacer()
            Button(L("Deneme")) { model.testNotification() }
        }
        Group {
            Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 6) {
                GridRow {
                    Text("")
                    Text(L("Vaktinde"))
                    Text(L("Önceden"))
                    Text(L("Ses"))
                }
                .font(.caption).foregroundStyle(.secondary)
                ForEach(0..<6, id: \.self) { i in
                    GridRow {
                        Text(prayerNames[i])
                        Toggle("\(prayerNames[i]) vaktinde", isOn: $model.rules[i].atTime)
                        Picker("\(prayerNames[i]) önceden", selection: $model.rules[i].preMinutes) {
                            ForEach([0, 5, 10, 15, 20, 30, 45, 60], id: \.self) {
                                Text($0 == 0 ? L("Kapalı") : String(format: L("%d dk"), $0)).tag($0)
                            }
                        }
                        .frame(width: 90)
                        Toggle("\(prayerNames[i]) sesli", isOn: $model.rules[i].playSound)
                    }
                    .labelsHidden()
                }
            }
            HStack {
                Toggle(L("Hatırlatmada büyük ekran aç"), isOn: $model.bigReminder)
                Spacer()
                Button(L("Dene")) { model.showBigReminder() }
            }
            Toggle(L("Tam ekran uygulama açıkken sessiz kal"), isOn: $model.quietFullScreen)
            Toggle(L("Cuma namazını hatırlat (45 dk önce)"), isOn: $model.fridayReminder)
            Toggle(L("Dini gün ve bayramları hatırlat"), isOn: $model.holidayReminders)
            Divider()
            soundRow(L("Vakit sesi"), $model.sound)
            soundRow(L("İmsak sesi"), $model.fajrSound, sameAsEntry: true)
            soundRow(L("Hatırlatma"), $model.preSound)
            HStack {
                Text(L("Ses düzeyi"))
                Slider(value: $model.volume, in: 0...100)
            }
            HStack {
                Button(L("Özel ses dosyası seç…") + (model.isPro ? "" : " · Pro")) {
                    if model.isPro { model.chooseCustomSound() } else { openPro() }
                }
                Text(model.customSound.isEmpty ? L("seçilmedi") : URL(fileURLWithPath: model.customSound).lastPathComponent)
                    .font(.caption).foregroundStyle(.secondary).lineLimit(1).truncationMode(.middle)
            }
        }
        .disabled(!model.notify)
    }

    private func soundRow(_ title: String, _ selection: Binding<String>, sameAsEntry: Bool = false) -> some View {
        HStack {
            Picker(title, selection: selection) {
                if sameAsEntry { Text(L("Vakit sesiyle aynı")).tag("same") }
                Text(L("Huzurlu zil")).tag("chime")
                Text(L("Sıcak çan")).tag("bell")
                Text(L("Kısa ezan")).tag("adhan_short")
                Text(L("Mekke ezanı")).tag("adhan_makkah")
                Text(L("Malezya ezanı")).tag("adhan_malaysia")
                Text(L("Özel dosya")).tag("custom")
                Text(L("Sessiz")).tag("none")
            }
            Button(L("Dinle")) { model.play(selection.wrappedValue == "same" ? model.sound : selection.wrappedValue) }
        }
    }
}

struct AppearanceView: View {
    @ObservedObject var model: AppModel
    var openPro: () -> Void = {}

    var body: some View {
        Text(L("Menü çubuğu görünümü")).font(.title3.bold())
        Image(nsImage: model.menuImage(red: false))
            .frame(maxWidth: .infinity).padding(8)
            .background(.quaternary, in: RoundedRectangle(cornerRadius: 8))
        Toggle(L("Menü çubuğunda logoyu göster"), isOn: $model.showLogo)
        Toggle(L("Saniyeyi göster"), isOn: $model.showSeconds)
        Picker(L("Gösterim modu"), selection: $model.displayStyle) {
            Text(L("Sade (tek satır)")).tag(plainStyle)
            ForEach(0..<9, id: \.self) {
                Text(PBCore.styleName($0, language: currentLanguage) + (Pro.isProStyle($0) && !model.isPro ? " · Pro" : "")).tag($0)
            }
        }
        .pickerStyle(.radioGroup)
        if Pro.isProStyle(model.displayStyle) && !model.isPro {
            Button(L("Bu mod Pro'da") + " ›", action: openPro)
        }
        if model.displayStyle == 8 && model.isPro {
            TextField("{kisa}→{kalan_kisa}", text: $model.customTemplate).textFieldStyle(.roundedBorder)
            Text("{vakit} {vakit_e} {kisa} {kalan} {kalan_kisa} {saat} {hhmm} \\n")
                .font(.caption.monospaced()).foregroundStyle(.secondary).textSelection(.enabled)
        }
    }
}

struct ProView: View {
    @ObservedObject var model: AppModel

    var body: some View {
        Text(L("PrayerBar Pro")).font(.title3.bold())
        if model.isPro {
            Label(L("Pro etkin. Teşekkürler!"), systemImage: "checkmark.seal.fill").foregroundStyle(accent)
        } else {
            VStack(alignment: .leading, spacing: 4) {
                Label(L("Kendi ses dosyanız"), systemImage: "music.note")
                Label(L("Ek menü çubuğu modları"), systemImage: "menubar.rectangle")
                Label(L("İmsakiyeyi CSV ve HTML olarak dışa aktarma"), systemImage: "square.and.arrow.up")
            }
            if let pro = model.proProduct {
                Button(L("Satın al (tek sefer)") + " · " + pro.displayPrice) { Task { await model.buy(pro) } }
                    .buttonStyle(.borderedProminent)
            } else {
                Text(L("Mağazaya şu an ulaşılamıyor.")).font(.caption).foregroundStyle(.secondary)
            }
            Button(L("Satın alımları geri yükle")) { Task { await model.restorePurchases() } }
        }
        if !model.tipProducts.isEmpty {
            Divider()
            Text(L("Geliştiriciye destek")).font(.headline)
            Text(L("İsteğe bağlıdır ve hiçbir özellik açmaz.")).font(.caption).foregroundStyle(.secondary)
            HStack {
                ForEach(model.tipProducts, id: \.id) { tip in
                    Button(tip.displayPrice) { Task { await model.buy(tip) } }
                }
            }
        }
        if !model.shopMessage.isEmpty { Text(model.shopMessage).font(.caption) }
        Link(L("Gizlilik politikası"), destination: URL(string: "https://prayerbar.ooemir.com/privacy")!).font(.caption)
    }
}
