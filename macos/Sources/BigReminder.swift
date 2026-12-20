import AppKit
import SwiftUI

/// Full screen reminder on every display. A click, Esc or one minute closes it.
final class BigReminder {
    private var windows: [NSWindow] = []
    private var timeout: Timer?

    private final class Panel: NSPanel {
        var dismiss: () -> Void = {}
        override var canBecomeKey: Bool { true }
        override func cancelOperation(_ sender: Any?) { dismiss() }
    }

    func show(_ content: ReminderContent, onClose: @escaping () -> Void) {
        close()
        let dismiss = { [weak self] in self?.close(); onClose() }
        for screen in NSScreen.screens {
            // Non activating, so the app in use keeps its place.
            let panel = Panel(contentRect: screen.frame, styleMask: [.borderless, .nonactivatingPanel],
                              backing: .buffered, defer: false)
            panel.dismiss = dismiss
            panel.level = .screenSaver
            panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
            panel.isOpaque = false
            panel.backgroundColor = .clear
            panel.isReleasedWhenClosed = false
            panel.hidesOnDeactivate = false
            // Frosted glass: the desktop stays faintly visible behind the reminder.
            let blur = NSVisualEffectView(frame: NSRect(origin: .zero, size: screen.frame.size))
            blur.material = .fullScreenUI
            blur.blendingMode = .behindWindow
            blur.state = .active
            blur.appearance = NSAppearance(named: .darkAqua)
            let host = NSHostingView(rootView: BigReminderView(content: content, close: dismiss))
            host.frame = blur.bounds
            host.autoresizingMask = [.width, .height]
            blur.addSubview(host)
            panel.contentView = blur
            panel.setFrame(screen.frame, display: true)
            panel.alphaValue = 0
            panel.orderFrontRegardless()
            NSAnimationContext.runAnimationGroup { $0.duration = 0.35; panel.animator().alphaValue = 1 }
            windows.append(panel)
        }
        windows.first?.makeKey()
        // Closing by itself leaves the sound playing.
        timeout = Timer.scheduledTimer(withTimeInterval: max(5, min(60, content.prayer.date.timeIntervalSinceNow)), repeats: false) { [weak self] _ in self?.close() }
    }

    func close() {
        timeout?.invalidate()
        windows.forEach { $0.close() }
        windows = []
    }
}

struct ReminderContent {
    let prayer: Prayer
    let timeText: String
    let place: String
    /// Length of the reminder window; the ring empties over it.
    let window: TimeInterval
}

struct BigReminderView: View {
    let content: ReminderContent
    let close: () -> Void

    /// Same colors per prayer as the Windows app (GetPrayerAccentArgb in models.h).
    private var accent: Color {
        let hex = [0x64B5F6, 0xFFB74D, 0xFFD54F, 0xFF9E40, 0xFF7043, 0x9575CD][content.prayer.index]
        return Color(red: Double(hex >> 16) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }

    private var symbol: String {
        ["moon.stars.fill", "sunrise.fill", "sun.max.fill", "sun.min.fill", "sunset.fill", "moon.fill"][content.prayer.index]
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.35)
            RadialGradient(colors: [accent.opacity(0.28), .clear], center: .center, startRadius: 0, endRadius: 620)
            card
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: close)
        .environment(\.colorScheme, .dark)
        .environment(\.layoutDirection, layoutDirection)
    }

    private var card: some View {
        VStack(spacing: 28) {
            Label(content.place, systemImage: "location.fill")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.secondary)
            TimelineView(.periodic(from: .now, by: 1)) { timeline in
                ring(left: max(0, content.prayer.date.timeIntervalSince(timeline.date)))
            }
            VStack(spacing: 6) {
                Text(String(format: L("%@ vakti yaklaşıyor"), prayerNames[content.prayer.index]))
                    .font(.system(size: 30, weight: .semibold, design: .rounded))
                Text(String(format: L("Vakit %@"), content.timeText))
                    .font(.system(size: 17))
                    .foregroundStyle(.secondary)
            }
            Button(action: close) {
                Text(L("Tamam"))
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.black.opacity(0.85))
                    .frame(width: 220, height: 44)
                    .background(accent, in: Capsule())
            }
            .buttonStyle(.plain)
            Text(L("Esc ile de kapatabilirsiniz")).font(.system(size: 12)).foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 56).padding(.vertical, 40)
        .frame(width: 480)
        .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 32, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 32, style: .continuous).strokeBorder(.white.opacity(0.14)))
        .shadow(color: .black.opacity(0.4), radius: 40, y: 20)
    }

    private func ring(left: TimeInterval) -> some View {
        let seconds = Int(left.rounded(.up))
        return ZStack {
            Circle().stroke(.white.opacity(0.1), lineWidth: 10)
            Circle()
                .trim(from: 0, to: min(1, left / max(1, content.window)))
                .stroke(accent, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                .rotationEffect(.degrees(-90))
            VStack(spacing: 8) {
                Image(systemName: symbol).font(.system(size: 30)).foregroundStyle(accent)
                Text(seconds < 3600 ? String(format: "%02d:%02d", seconds / 60, seconds % 60)
                     : String(format: "%d:%02d:%02d", seconds / 3600, seconds / 60 % 60, seconds % 60))
                    .font(.system(size: 52, weight: .light, design: .rounded).monospacedDigit())
                Text(L("kaldı")).font(.system(size: 14)).foregroundStyle(.secondary)
            }
        }
        .frame(width: 240, height: 240)
    }
}
