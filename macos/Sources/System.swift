import AppKit
import Carbon.HIToolbox

enum FullScreen {
    /// True if a window of this size is a full screen one. With a notch, native full screen starts below it;
    /// a merely zoomed window is at least a point shorter because the menu bar is taller than the notch.
    static func covers(window: CGSize, screen: CGSize, notch: CGFloat) -> Bool {
        window.width >= screen.width - 0.5 && window.height >= screen.height - notch - 0.5
    }

    /// Whether the app in front shows a game, video or presentation full screen. Needs no permission.
    static var isActive: Bool {
        guard let front = NSWorkspace.shared.frontmostApplication, front.bundleIdentifier != "com.apple.finder",
              let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements],
                                                    kCGNullWindowID) as? [[String: Any]] else { return false }
        return list.contains { info in
            guard info[kCGWindowOwnerPID as String] as? pid_t == front.processIdentifier,
                  let bounds = (info[kCGWindowBounds as String] as? NSDictionary).flatMap({ CGRect(dictionaryRepresentation: $0) })
            else { return false }
            return NSScreen.screens.contains { covers(window: bounds.size, screen: $0.frame.size, notch: $0.safeAreaInsets.top) }
        }
    }
}

/// Global Option-Command-P, the Mac counterpart of Win+Alt+P.
final class Hotkey {
    private var key: EventHotKeyRef?
    private var handlerInstalled = false
    private static var action: () -> Void = {}

    /// False if the combination could not be registered.
    @discardableResult
    func set(_ on: Bool, action: @escaping () -> Void) -> Bool {
        if let key { UnregisterEventHotKey(key); self.key = nil }
        guard on else { return true }
        Hotkey.action = action
        if !handlerInstalled {
            var type = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
            InstallEventHandler(GetApplicationEventTarget(), { _, _, _ in Hotkey.action(); return noErr }, 1, &type, nil, nil)
            handlerInstalled = true
        }
        let id = EventHotKeyID(signature: OSType(0x50424152), id: 1)
        return RegisterEventHotKey(UInt32(kVK_ANSI_P), UInt32(optionKey | cmdKey), id,
                                   GetApplicationEventTarget(), 0, &key) == noErr
    }

    /// Clicks our menu bar item. SwiftUI has no call to open a MenuBarExtra.
    static func togglePanel() {
        for window in NSApp.windows where window.className.contains("NSStatusBarWindow") {
            (window.value(forKey: "statusItem") as? NSStatusItem)?.button?.performClick(nil)
        }
    }
}
