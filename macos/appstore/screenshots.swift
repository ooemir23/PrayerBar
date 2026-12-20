// Composes the 2880x1800 Mac App Store screenshots from the app's own --snapshot PNGs.
//   swift macos/appstore/screenshots.swift <snapshot dir> <en|tr> <output dir>
import AppKit

let args = Array(CommandLine.arguments.dropFirst())
let (source, language, output) = (args[0], args[1], args[2])
let turkish = language == "tr"
let width: CGFloat = 2880, height: CGFloat = 1800

func text(_ string: String, size: CGFloat, weight: NSFont.Weight, color: NSColor, in rect: NSRect) {
    let style = NSMutableParagraphStyle()
    style.alignment = .center
    (string as NSString).draw(in: rect, withAttributes: [
        .font: NSFont.systemFont(ofSize: size, weight: weight), .foregroundColor: color, .paragraphStyle: style,
    ])
}

/// A snapshot on a rounded window-like card, scaled into `area` and centred there.
func card(_ name: String, in area: NSRect, padding: CGFloat) {
    let image = NSImage(contentsOfFile: "\(source)/\(name).png")!
    let pixels = image.representations[0]
    let w = CGFloat(pixels.pixelsWide), h = CGFloat(pixels.pixelsHigh)
    let scale = min((area.width - padding * 2) / w, (area.height - padding * 2) / h)
    let box = NSRect(x: area.midX - (w * scale) / 2 - padding, y: area.minY,
                     width: w * scale + padding * 2, height: h * scale + padding * 2)
    let shape = NSBezierPath(roundedRect: box, xRadius: 36, yRadius: 36)
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.35)
    shadow.shadowBlurRadius = 60
    shadow.shadowOffset = NSSize(width: 0, height: -24)
    shadow.set()
    NSColor(white: 0.97, alpha: 1).setFill()
    shape.fill()
    NSGraphicsContext.restoreGraphicsState()
    NSGraphicsContext.saveGraphicsState()
    shape.addClip()
    image.draw(in: box.insetBy(dx: padding, dy: padding), from: .zero, operation: .sourceOver,
               fraction: 1, respectFlipped: true, hints: [.interpolation: NSImageInterpolation.high.rawValue])
    NSGraphicsContext.restoreGraphicsState()
}

func shot(_ file: String, title: (String, String), subtitle: (String, String), body: () -> Void) {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(width), pixelsHigh: Int(height),
                               bitsPerSample: 8, samplesPerPixel: 3, hasAlpha: false, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 32)!
    let context = NSGraphicsContext(bitmapImageRep: rep)!.cgContext
    // Top-left origin for the whole layout.
    context.translateBy(x: 0, y: height)
    context.scaleBy(x: 1, y: -1)
    NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: true)
    NSGradient(starting: NSColor(deviceRed: 0.04, green: 0.23, blue: 0.22, alpha: 1),
               ending: NSColor(deviceRed: 0.08, green: 0.48, blue: 0.43, alpha: 1))!
        .draw(in: NSRect(x: 0, y: 0, width: width, height: height), angle: 45)
    text(turkish ? title.1 : title.0, size: 104, weight: .bold, color: .white,
         in: NSRect(x: 0, y: 100, width: width, height: 140))
    text(turkish ? subtitle.1 : subtitle.0, size: 52, weight: .regular, color: NSColor.white.withAlphaComponent(0.8),
         in: NSRect(x: 0, y: 248, width: width, height: 80))
    body()
    try! rep.representation(using: .png, properties: [:])!
        .write(to: URL(fileURLWithPath: "\(output)/\(file).png"))
}

/// A light Mac menu bar with the app's own item, highlighted as it is while its panel is open.
func menuBar(y: CGFloat) {
    let bar = NSRect(x: 0, y: y, width: width, height: 104)
    NSColor(white: 0.96, alpha: 1).setFill()
    bar.fill()
    func draw(_ image: NSImage, x: CGFloat, height h: CGFloat) -> CGFloat {
        let w = image.size.width / image.size.height * h
        image.draw(in: NSRect(x: x, y: bar.midY - h / 2, width: w, height: h), from: .zero, operation: .sourceOver,
                   fraction: 1, respectFlipped: true, hints: [.interpolation: NSImageInterpolation.high.rawValue])
        return w
    }
    let item = NSImage(contentsOfFile: "\(source)/item.png")!
    let itemWidth = item.size.width / item.size.height * 88
    let itemX = width / 2 - 20
    NSColor(white: 0, alpha: 0.1).setFill()
    NSBezierPath(roundedRect: NSRect(x: itemX - 24, y: y + 8, width: itemWidth + 48, height: 88),
                 xRadius: 20, yRadius: 20).fill()
    _ = draw(item, x: itemX, height: 88)
    var x = itemX + itemWidth + 90
    for name in ["wifi", "battery.75percent", "magnifyingglass", "switch.2"] {
        let symbol = NSImage(systemSymbolName: name, accessibilityDescription: nil)!
            .withSymbolConfiguration(.init(pointSize: 48, weight: .medium)
                .applying(.init(paletteColors: [NSColor(white: 0.12, alpha: 1)])))!
        x += draw(symbol, x: x, height: symbol.size.height) + 56
    }
    let clock = DateFormatter()
    clock.locale = Locale(identifier: turkish ? "tr_TR" : "en_US")
    clock.dateFormat = turkish ? "d MMM EEE  HH:mm" : "EEE d MMM  HH:mm"
    (clock.string(from: Date()) as NSString).draw(at: NSPoint(x: x, y: bar.midY - 31), withAttributes: [
        .font: NSFont.systemFont(ofSize: 50, weight: .medium), .foregroundColor: NSColor(white: 0.12, alpha: 1),
    ])
}

let below = NSRect(x: 120, y: 420, width: width - 240, height: height - 420 - 90)
let half = (width - 360) / 2
let left = NSRect(x: 120, y: below.minY, width: half, height: below.height)
let right = NSRect(x: 240 + half, y: below.minY, width: half, height: below.height)

shot("1-menubar", title: ("The next prayer, always in sight", "Sıradaki vakit hep göz önünde"),
     subtitle: ("Countdown in your Mac's menu bar. No ads.", "Kalan süre Mac'inizin menü çubuğunda. Reklamsız.")) {
    menuBar(y: 380)
    card("panel", in: NSRect(x: below.minX, y: 500, width: below.width, height: height - 500 - 60), padding: 24)
}
shot("2-timetable", title: ("Monthly and Ramadan timetable", "Aylık ve Ramazan imsakiyesi"),
     subtitle: ("Calculated on your Mac, also offline", "Mac'inizde hesaplanır, internet olmadan da çalışır")) {
    card("imsakiye", in: below, padding: 0)
}
shot("3-holydays", title: ("Islamic holy days", "Dini günler ve kandiller"),
     subtitle: ("See how many days are left", "Kaç gün kaldığını görün")) {
    card("gunler", in: below, padding: 0)
}
shot("4-reminder", title: ("Don't miss a prayer", "Vakti kaçırmayın"),
     subtitle: ("Optional full-screen reminder before the time", "İsteğe bağlı tam ekran hatırlatma")) {
    card("big", in: below, padding: 0)
}
shot("5-settings", title: ("Make it yours", "Size göre ayarlayın"),
     subtitle: ("Adhan, pre-alerts and menu bar styles · items marked Pro need a one-time purchase",
                "Ezan, ön uyarı ve görünümler · Pro işaretliler tek seferlik satın alma ister")) {
    card("alerts", in: left, padding: 24)
    card("appearance", in: right, padding: 24)
}
