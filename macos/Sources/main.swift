import SwiftUI

struct PrayerBarApp: App {
    @StateObject private var model: AppModel = {
        let m = AppModel()
        m.start()
        DispatchQueue.main.async { m.askAboutLaunchAtLogin() }
        return m
    }()

    var body: some Scene {
        MenuBarExtra {
            PanelView(model: model)
        } label: {
            MenuLabel(model: model)
        }
        .menuBarExtraStyle(.window)
    }
}

/// `--snapshot <dir>` renders both panels to PNG files, for checking the layout without clicking.
func snapshot(to directory: String) {
    AppModel.persists = false
    NSApplication.shared.appearance = NSAppearance(named: .aqua)
    for (name, page) in [("panel", Page.times), ("alerts", .alerts), ("settings", .settings), ("appearance", .appearance), ("pro", .pro)] {
        let host = NSHostingView(rootView: PanelView(model: AppModel(), page: page))
        host.frame = NSRect(origin: .zero, size: host.fittingSize)
        let window = NSWindow(contentRect: host.frame, styleMask: .borderless, backing: .buffered, defer: false)
        window.backgroundColor = .windowBackgroundColor
        window.contentView = host
        RunLoop.main.run(until: Date().addingTimeInterval(0.5))
        let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds)!
        host.cacheDisplay(in: host.bounds, to: rep)
        try! rep.representation(using: .png, properties: [:])!
            .write(to: URL(fileURLWithPath: "\(directory)/\(name).png"))
    }
    for (name, tab) in [("imsakiye", ImsakiyeTab.monthly), ("ramazan", .ramadan), ("gunler", .days)] {
        let host = NSHostingView(rootView: ImsakiyeView(model: AppModel(), tab: tab))
        host.frame = NSRect(x: 0, y: 0, width: 780, height: 680)
        let window = NSWindow(contentRect: host.frame, styleMask: .borderless, backing: .buffered, defer: false)
        window.backgroundColor = .windowBackgroundColor
        window.contentView = host
        RunLoop.main.run(until: Date().addingTimeInterval(0.5))
        let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds)!
        host.cacheDisplay(in: host.bounds, to: rep)
        try! rep.representation(using: .png, properties: [:])!
            .write(to: URL(fileURLWithPath: "\(directory)/\(name).png"))
    }
    // Every menu bar style with the logo, plain and reminding, on one sheet.
    let model = AppModel()
    model.isPro = true
    let sheet = NSImage(size: NSSize(width: 420, height: 300), flipped: true) { rect in
        NSColor(white: 0.93, alpha: 1).setFill()
        rect.fill()
        for (row, style) in (-1...8).enumerated() {
            model.displayStyle = style
            for (column, red) in [false, true].enumerated() {
                let image = model.menuImage(red: red)
                image.draw(in: NSRect(x: 10 + CGFloat(column) * 210, y: CGFloat(row) * 29 + 6,
                                      width: image.size.width, height: image.size.height),
                           from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
            }
        }
        return true
    }
    try! NSBitmapImageRep(data: sheet.tiffRepresentation!)!.representation(using: .png, properties: [:])!
        .write(to: URL(fileURLWithPath: "\(directory)/menubar.png"))
    // The menu bar item itself, large enough to be scaled into a store screenshot.
    model.displayStyle = plainStyle
    model.showLogo = true
    model.showSeconds = false
    let item = model.menuImage(red: false)
    let itemRep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(item.size.width * 8),
                                   pixelsHigh: Int(item.size.height * 8), bitsPerSample: 8, samplesPerPixel: 4,
                                   hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                                   bytesPerRow: 0, bitsPerPixel: 0)!
    itemRep.size = item.size
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: itemRep)
    item.draw(in: NSRect(origin: .zero, size: item.size))
    NSGraphicsContext.restoreGraphicsState()
    try! itemRep.representation(using: .png, properties: [:])!
        .write(to: URL(fileURLWithPath: "\(directory)/item.png"))
    let big = NSHostingView(rootView: BigReminderView(
        content: ReminderContent(prayer: Prayer(index: 2, date: Date().addingTimeInterval(899)),
                                 timeText: "13:07", place: "İstanbul", window: 900),
        close: {}).background(Color(white: 0.12)))
    big.frame = NSRect(x: 0, y: 0, width: 960, height: 600)
    let rep = big.bitmapImageRepForCachingDisplay(in: big.bounds)!
    big.cacheDisplay(in: big.bounds, to: rep)
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(directory)/big.png"))
}

let arguments = CommandLine.arguments
if arguments.count == 3 && arguments[1] == "--snapshot" {
    snapshot(to: arguments[2])
} else if arguments.count == 4 && arguments[1] == "--snapshot" {
    // A language given on the command line applies to this run only, without being saved.
    UserDefaults.standard.setVolatileDomain(["language": Int(arguments[3]) ?? 0], forName: UserDefaults.argumentDomain)
    snapshot(to: arguments[2])
} else {
    PrayerBarApp.main()
}
