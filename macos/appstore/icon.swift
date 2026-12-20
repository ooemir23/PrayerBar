// Draws macos/AppIcon.png, the 1024 px icon: the same design as scripts/generate-assets.ps1, on the macOS icon grid.
//   swift macos/appstore/icon.swift macos/AppIcon.png
import AppKit

let size: CGFloat = 1024
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1024, pixelsHigh: 1024, bitsPerSample: 8,
                           samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                           bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
// Top-left origin, like the drawing it copies.
let flip = NSAffineTransform()
flip.translateX(by: 0, yBy: size)
flip.scaleX(by: 1, yBy: -1)
flip.concat()

func color(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 255) -> NSColor {
    NSColor(deviceRed: r / 255, green: g / 255, blue: b / 255, alpha: a / 255)
}
func circle(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) -> NSBezierPath {
    NSBezierPath(ovalIn: NSRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
}

let pad: CGFloat = 100, side = size - pad * 2
let back = NSBezierPath(roundedRect: NSRect(x: pad, y: pad, width: side, height: side),
                        xRadius: side * 0.225, yRadius: side * 0.225)
NSGradient(starting: color(11, 59, 56), ending: color(20, 122, 110))!.draw(in: back, angle: 45)
color(255, 255, 255, 55).setStroke()
back.lineWidth = side * 0.02
NSGraphicsContext.saveGraphicsState()
back.addClip() // only the inner half of the rim, so nothing bleeds onto the transparent margin
back.stroke()
NSGraphicsContext.restoreGraphicsState()

let c = size / 2, unit = side / 0.9
let ring = unit * 0.33, width = unit * 0.06
let gold = color(255, 206, 92)
color(255, 255, 255, 60).setStroke()
let track = circle(c, c, ring)
track.lineWidth = width
track.stroke()
let arc = NSBezierPath()
arc.appendArc(withCenter: NSPoint(x: c, y: c), radius: ring, startAngle: -90, endAngle: 180)
arc.lineWidth = width
arc.lineCapStyle = .round
gold.setStroke()
arc.stroke()
color(255, 248, 214).setFill()
circle(c - ring, c, width * 0.95).fill()

let outer = unit * 0.20, inner = outer * 0.80
NSGraphicsContext.saveGraphicsState()
let cut = NSBezierPath(rect: NSRect(x: 0, y: 0, width: size, height: size))
cut.append(circle(c - outer + outer * 0.48 + inner, c - outer - outer * 0.16 + inner, inner))
cut.windingRule = .evenOdd
cut.addClip()
NSGradient(starting: color(255, 236, 160), ending: color(244, 174, 52))!.draw(in: circle(c, c, outer), angle: 90)
NSGraphicsContext.restoreGraphicsState()

try! rep.representation(using: .png, properties: [:])!
    .write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
