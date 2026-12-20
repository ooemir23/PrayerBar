import AppKit

/// -1 is the Mac's own plain line; 0...8 are the Windows taskbar styles.
let plainStyle = -1

extension Schedule {
    /// The text of the menu bar item in the chosen style.
    func menuDisplay(style: Int, template: String, seconds: Bool, ramadan: Bool, at now: Date) -> PBDisplay {
        let next = state(at: now).next
        let left = next.date.timeIntervalSince(now)
        if style == plainStyle {
            let display = PBDisplay()
            let total = Int(left.rounded(.up))
            let time = seconds ? String(format: "%d:%02d:%02d", total / 3600, total / 60 % 60, total % 60)
                               : shortRemaining(left)
            display.line1 = "\(countdownTitle(for: next.index, at: now, ramadanMode: ramadan).short) \(time)"
            display.line2 = ""
            return display
        }
        let today = calendar.dateComponents([.year, .month, .day], from: now)
        let at = calendar.dateComponents([.hour, .minute], from: next.date)
        return PBCore.display(withStyle: style, template: template, language: currentLanguage, prayer: next.index,
                              remaining: Int(left.rounded(.up)), showSeconds: seconds, ramadan: ramadan,
                              year: Int32(today.year!), month: Int32(today.month!), day: Int32(today.day!),
                              hour: Int32(at.hour!), minute: Int32(at.minute!))
    }
}

func shortRemaining(_ seconds: TimeInterval) -> String {
    let minutes = Int((max(0, seconds) / 60).rounded(.up))
    return String(format: "%d:%02d", minutes / 60, minutes % 60)
}

let phaseSymbols = ["moon.stars.fill", "sunrise.fill", "sun.max.fill", "sun.min.fill", "sunset.fill", "moon.fill"]

/// The menu bar item as one picture: logo, phase symbol or dot, then one or two lines. Red while reminding.
func menuBarImage(_ display: PBDisplay, prayer: Int, logo: NSImage?, red: Bool) -> NSImage {
    let twoLines = !display.line2.isEmpty
    // Without color in it, the picture can be a template that macOS tints to match the menu bar.
    let template = !red && logo == nil && !display.showDot
    let color: NSColor = red ? .white : template ? .black : .labelColor
    func line(_ text: String, _ size: CGFloat, _ weight: NSFont.Weight) -> NSAttributedString {
        NSAttributedString(string: text, attributes: [
            .font: NSFont.monospacedDigitSystemFont(ofSize: size, weight: weight), .foregroundColor: color,
        ])
    }
    let top = line(display.line1, twoLines ? 9 : 13, twoLines ? .medium : .semibold)
    let bottom = twoLines ? line(display.line2, 11, .bold) : nil
    let textWidth = ceil(max(top.size().width, bottom?.size().width ?? 0))

    let symbol = display.showPhaseIcon
        ? NSImage(systemSymbolName: phaseSymbols[prayer], accessibilityDescription: nil)?
            .withSymbolConfiguration(.init(pointSize: 12, weight: .semibold).applying(.init(paletteColors: [color])))
        : nil
    let padding: CGFloat = red ? 6 : 0
    let logoWidth: CGFloat = logo == nil ? 0 : 23
    let glyphWidth: CGFloat = symbol != nil ? symbol!.size.width + 4 : display.showDot ? 11 : 0

    let size = NSSize(width: padding * 2 + logoWidth + glyphWidth + textWidth, height: 22)
    let image = NSImage(size: size, flipped: false) { rect in
        if red {
            NSColor.systemRed.setFill()
            NSBezierPath(roundedRect: rect, xRadius: 5, yRadius: 5).fill()
        }
        var x = padding
        if let logo {
            logo.draw(in: NSRect(x: x, y: 2, width: 18, height: 18))
            x += logoWidth
        }
        if let symbol {
            symbol.draw(in: NSRect(x: x, y: (rect.height - symbol.size.height) / 2,
                                   width: symbol.size.width, height: symbol.size.height))
        } else if display.showDot {
            (red ? NSColor.white : NSColor.systemTeal).setFill()
            NSBezierPath(ovalIn: NSRect(x: x, y: rect.midY - 3.5, width: 7, height: 7)).fill()
        }
        x += glyphWidth
        if let bottom {
            top.draw(at: NSPoint(x: x + (textWidth - top.size().width) / 2, y: 11))
            bottom.draw(at: NSPoint(x: x + (textWidth - bottom.size().width) / 2, y: -1))
        } else {
            top.draw(at: NSPoint(x: x, y: (rect.height - top.size().height) / 2))
        }
        return true
    }
    image.isTemplate = template
    return image
}
