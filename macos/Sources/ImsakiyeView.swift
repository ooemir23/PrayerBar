import AppKit
import SwiftUI
import UniformTypeIdentifiers

enum ImsakiyeTab { case monthly, ramadan, days }

struct ImsakiyeView: View {
    @ObservedObject var model: AppModel
    @State var tab = ImsakiyeTab.monthly
    @State private var yearOffset = 0
    @State private var monthOffset = 0
    @State private var error = ""

    private var ramadan: Bool { tab == .ramadan }

    private var table: Imsakiye {
        Imsakiye(schedule: model.schedule, now: model.now, monthOffset: monthOffset, ramadan: ramadan)
    }

    var body: some View {
        let table = self.table
        VStack(spacing: 12) {
            toolbar(table)
            hero(table)
            if !error.isEmpty { Text(error).foregroundStyle(.orange) }
            if !model.shopMessage.isEmpty { Text(model.shopMessage).font(.caption) }
            if tab == .days { daysList } else { timetable(table) }
        }
        .padding(16)
        .frame(minWidth: 740, minHeight: 540)
        .background(Color(nsColor: .windowBackgroundColor))
        .environment(\.layoutDirection, layoutDirection)
        .onAppear(perform: fetch)
        .onChange(of: monthOffset) { fetch() }
        .onChange(of: tab) { fetch() }
        .onChange(of: model.place) { fetch() }
        .onChange(of: model.method) { fetch() }
        .onChange(of: model.hanafi) { fetch() }
    }

    private var year: Int {
        ReligiousDayRow.currentYear(now: model.now, calendar: model.schedule.calendar) + yearOffset
    }

    private func toolbar(_ table: Imsakiye) -> some View {
        HStack(spacing: 10) {
            Picker("Görünüm", selection: $tab) {
                Text(L("Aylık")).tag(ImsakiyeTab.monthly)
                Text(L("Ramazan")).tag(ImsakiyeTab.ramadan)
                Text(L("Dini günler")).tag(ImsakiyeTab.days)
            }
            .pickerStyle(.segmented).labelsHidden().fixedSize()
            Spacer()
            if tab == .monthly { stepper($monthOffset, L("Bugün")) }
            if tab == .days { stepper($yearOffset, L("Güncel")) }
            if tab != .days {
                Menu {
                    if model.isPro {
                        Button("CSV") { save(table.csv(), table.fileName, .commaSeparatedText) }
                        Button("HTML") { save(table.html(), table.fileName, .html) }
                    } else if let pro = model.proProduct {
                        Button(L("Dışa aktarma Pro'da") + " · " + pro.displayPrice) { Task { await model.buy(pro) } }
                    } else {
                        Text(L("Dışa aktarma Pro'da"))
                    }
                } label: {
                    Image(systemName: "square.and.arrow.up")
                }
                .fixedSize()
            }
        }
    }

    private func stepper(_ offset: Binding<Int>, _ reset: String) -> some View {
        ControlGroup {
            Button { offset.wrappedValue -= 1 } label: { Image(systemName: "chevron.backward") }
            Button(reset) { offset.wrappedValue = 0 }
            Button { offset.wrappedValue += 1 } label: { Image(systemName: "chevron.forward") }
        }
        .fixedSize()
    }

    /// Title on the left, what comes next on the right.
    private func hero(_ table: Imsakiye) -> some View {
        let next = model.schedule.state(at: model.now).next
        let holy = tab == .days
            ? [year, year + 1].lazy.flatMap {
                ReligiousDayRow.list(year: $0, now: model.now, calendar: model.schedule.calendar)
            }.first { !$0.isPast }
            : nil
        return HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Label(model.place.name, systemImage: "location.fill").font(.callout).opacity(0.85)
                Text(tab == .days ? String(format: L("Dini Günler %@"), String(year)) : table.period)
                    .font(.system(size: 24, weight: .bold, design: .rounded))
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 4) {
                if tab == .days {
                    if let holy {
                        Text(holy.name).font(.callout).opacity(0.85)
                        Text(holy.daysLeft).font(.system(size: 28, weight: .bold, design: .rounded))
                    }
                } else {
                    Text(PBCore.untilLine(next.index, language: currentLanguage,
                                          ramadan: model.ramadanMode && model.schedule.isRamadan(model.now)))
                        .font(.callout).opacity(0.85)
                    Text(countdown(next.date.timeIntervalSince(model.now)))
                        .font(.system(size: 28, weight: .bold, design: .rounded).monospacedDigit())
                }
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 20).padding(.vertical, 14)
        .background {
            // The ring is an overlay, so it cannot make the card taller than its text.
            LinearGradient(colors: [Color(red: 0.05, green: 0.36, blue: 0.36), Color(red: 0.04, green: 0.22, blue: 0.30)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
                .overlay(alignment: .topTrailing) {
                    Circle().stroke(Color(red: 0.95, green: 0.78, blue: 0.35).opacity(0.25), lineWidth: 18)
                        .frame(width: 150, height: 150).offset(x: -190, y: -60)
                }
                .clipShape(RoundedRectangle(cornerRadius: 14))
        }
    }

    private func countdown(_ interval: TimeInterval) -> String {
        let s = max(0, Int(interval.rounded(.up)))
        return String(format: "%02d:%02d:%02d", s / 3600, s / 60 % 60, s % 60)
    }

    private func timetable(_ table: Imsakiye) -> some View {
        card {
            VStack(spacing: 0) {
                line([L("Tarih"), L("Hicri")] + prayerNames)
                    .font(.caption.weight(.semibold)).foregroundStyle(.secondary).textCase(.uppercase).environment(\.locale, appLocale)
                    .padding(.vertical, 9)
                Divider()
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 1) {
                            ForEach(table.rows) { row in dayRow(row).id(row.id) }
                        }
                        .padding(4)
                    }
                    .onAppear {
                        if let today = table.rows.first(where: \.isToday) { proxy.scrollTo(today.id, anchor: .center) }
                    }
                }
            }
        }
    }

    private func dayRow(_ row: Imsakiye.Row) -> some View {
        line([row.date, row.hijri] + row.times, highlight: !row.isToday)
            .fontWeight(row.isToday ? .bold : .regular)
            .foregroundStyle(row.isToday ? AnyShapeStyle(.white)
                             : row.isPast ? AnyShapeStyle(.secondary) : AnyShapeStyle(.primary))
            .padding(.vertical, 6)
            .background(row.isToday ? Color.teal : row.isFriday ? gold.opacity(0.14) : .clear,
                        in: RoundedRectangle(cornerRadius: 8))
    }

    private let gold = Color(red: 0.82, green: 0.62, blue: 0.16)

    private func card(@ViewBuilder _ content: () -> some View) -> some View {
        content()
            .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.primary.opacity(0.08)))
    }

    private var daysList: some View {
        let rows = ReligiousDayRow.list(year: year, now: model.now, calendar: model.schedule.calendar)
        let months = rows.reduce(into: [[ReligiousDayRow]]()) { groups, row in
            if groups.last?.last?.month == row.month { groups[groups.count - 1].append(row) } else { groups.append([row]) }
        }
        return ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 8) {
                    ForEach(months, id: \.first!.month) { group in
                        Text(group[0].month).font(.headline).foregroundStyle(.secondary).padding(.top, 4)
                        ForEach(group) { holyCard($0).id($0.id) }
                    }
                }
            }
            .onAppear {
                if let next = rows.first(where: \.isNext) { proxy.scrollTo(next.id, anchor: .center) }
            }
        }
    }

    private func holyCard(_ row: ReligiousDayRow) -> some View {
        card {
            HStack(spacing: 14) {
                VStack(spacing: 0) {
                    Text(row.day).font(.system(size: 19, weight: .bold, design: .rounded).monospacedDigit())
                    Text(row.weekday).font(.caption2)
                }
                .lineLimit(1).minimumScaleFactor(0.7)
                .frame(width: 66, height: 46)
                .foregroundStyle(row.isNext ? .white : .teal)
                .background(row.isNext ? Color.teal : Color.teal.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
                VStack(alignment: .leading, spacing: 3) {
                    Text(row.name).font(.system(size: 15, weight: .semibold))
                    Text(row.hijri).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                if row.isNight { Image(systemName: "moon.stars.fill").foregroundStyle(gold) }
                if !row.daysLeft.isEmpty {
                    Text(row.daysLeft).font(.callout.weight(.semibold).monospacedDigit())
                        .padding(.horizontal, 10).padding(.vertical, 4)
                        .foregroundStyle(row.isNext ? .white : .primary)
                        .background(row.isNext ? Color.teal : Color.primary.opacity(0.07), in: Capsule())
                }
            }
            .padding(8)
        }
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(row.isNext ? Color.teal : .clear, lineWidth: 1.5))
        .opacity(row.isPast ? 0.5 : 1)
    }

    /// `highlight` tints sunset, the time of iftar.
    private func line(_ values: [String], highlight: Bool = false) -> some View {
        HStack(spacing: 4) {
            ForEach(Array(values.enumerated()), id: \.offset) { i, value in
                Group {
                    if highlight && i == 6 { Text(value).foregroundStyle(.teal).fontWeight(.semibold) } else { Text(value) }
                }
                .monospacedDigit().lineLimit(1).minimumScaleFactor(0.8)
                .frame(width: i == 0 ? 112 : i == 1 ? 156 : nil, alignment: .leading)
                .frame(maxWidth: i > 1 ? .infinity : nil)
            }
        }
        .padding(.horizontal, 10)
    }

    /// Online times for the months on screen.
    private func fetch() {
        let rows = table.rows
        for date in [rows.first?.id, rows.last?.id].compactMap({ $0 }) { model.fetch(date) }
    }

    private func save(_ text: String, _ name: String, _ type: UTType) {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [type]
        panel.nameFieldStringValue = name
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try text.write(to: url, atomically: true, encoding: .utf8)
            error = ""
        } catch {
            self.error = String(format: L("Dosya kaydedilemedi: %@"), error.localizedDescription)
        }
    }
}

/// The window exists only while it is open, so a closed one costs no memory.
final class ImsakiyeWindow: NSObject, NSWindowDelegate {
    private var window: NSWindow?

    func windowWillClose(_ notification: Notification) {
        window?.contentViewController = nil
        window = nil
    }

    func show(_ model: AppModel) {
        if window == nil {
            let w = NSWindow(contentViewController: NSHostingController(rootView: ImsakiyeView(model: model)))
            w.title = L("İmsakiye")
            w.isReleasedWhenClosed = false
            w.delegate = self
            w.setContentSize(NSSize(width: 780, height: 680))
            w.center()
            window = w
        }
        window?.title = L("İmsakiye")
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
}
