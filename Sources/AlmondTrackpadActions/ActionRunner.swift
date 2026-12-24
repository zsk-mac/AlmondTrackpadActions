import ApplicationServices
import AppKit
import CoreGraphics
import Darwin
import Foundation

extension Notification.Name {
    static let almondPermissionDenied = Notification.Name("AlmondTrackpadPermissionDenied")
}

/// 动作执行：合成快捷键（关闭窗口）或通过辅助功能点击绿色按钮（切换全屏）。
/// 执行前检查辅助功能权限；未授权时只刷新菜单栏提示，不静默失败。
enum ActionRunner {
    // HID 虚拟键码：kVK_ANSI_W = 0x0D，kVK_ANSI_F = 0x03
    private static let keyW: CGKeyCode = 0x0D
    private static let keyF: CGKeyCode = 0x03
    // 修饰键：kVK_Control = 0x3B，kVK_Shift = 0x38，kVK_Option = 0x3A，kVK_Command = 0x37
    private static let keyControl: CGKeyCode = 0x3B
    private static let keyShift: CGKeyCode = 0x38
    private static let keyOption: CGKeyCode = 0x3A
    private static let keyCommand: CGKeyCode = 0x37

    static func run(_ action: Action) {
        guard AXIsProcessTrusted() else {
            // 菜单栏已显示未授权提示，这里只负责刷新状态。
            NotificationCenter.default.post(name: .almondPermissionDenied, object: nil)
            return
        }

        switch action {
        case .closeWindow:
            postKey(code: keyW, flags: .maskCommand)
        case .toggleFullScreen:
            if !toggleFullScreenViaAX() {
                postKey(code: keyF, flags: [.maskCommand, .maskControl])
            }
        }
    }

    /// 通过辅助功能 API 点击最前窗口的绿色全屏按钮，不依赖 App 的快捷键
    /// （⌃⌘F 在微信等 App 里被占用或不生效）。
    private static func toggleFullScreenViaAX() -> Bool {
        guard let front = NSWorkspace.shared.frontmostApplication else { return false }

        let app = AXUIElementCreateApplication(front.processIdentifier)

        var windowRef: CFTypeRef?
        guard AXUIElementCopyAttributeValue(app, "AXFocusedWindow" as CFString, &windowRef) == .success,
              let windowRef else { return false }
        let window = windowRef as! AXUIElement

        var buttonRef: CFTypeRef?
        var button: AXUIElement?
        if AXUIElementCopyAttributeValue(window, "AXFullScreenButton" as CFString, &buttonRef) == .success,
           let buttonRef {
            button = (buttonRef as! AXUIElement)
        } else if AXUIElementCopyAttributeValue(window, "AXZoomButton" as CFString, &buttonRef) == .success,
                  let buttonRef {
            button = (buttonRef as! AXUIElement)
        }

        guard let button else { return false }

        return AXUIElementPerformAction(button, "AXPress" as CFString) == .success
    }

    /// 从 flags 提取需显式按住的修饰键，按 Control → Shift → Option → Command 顺序。
    private static func heldModifiers(for flags: CGEventFlags) -> [(key: CGKeyCode, flag: CGEventFlags)] {
        var mods: [(key: CGKeyCode, flag: CGEventFlags)] = []
        if flags.contains(.maskControl) { mods.append((keyControl, .maskControl)) }
        if flags.contains(.maskShift) { mods.append((keyShift, .maskShift)) }
        if flags.contains(.maskAlternate) { mods.append((keyOption, .maskAlternate)) }
        if flags.contains(.maskCommand) { mods.append((keyCommand, .maskCommand)) }
        return mods
    }

    private static func postKey(code: CGKeyCode, flags: CGEventFlags) {
        guard let source = CGEventSource(stateID: .hidSystemState) else { return }

        let mods = heldModifiers(for: flags)

        // 依次按下修饰键，flags 逐级累加，保证后续事件能看到已按下的修饰键。
        var pressed: CGEventFlags = []
        for mod in mods {
            pressed.insert(mod.flag)
            if let down = CGEvent(keyboardEventSource: source, virtualKey: mod.key, keyDown: true) {
                down.flags = pressed
                down.post(tap: .cghidEventTap)
            }
        }

        // 主键 keyDown / keyUp
        if let down = CGEvent(keyboardEventSource: source, virtualKey: code, keyDown: true),
           let up = CGEvent(keyboardEventSource: source, virtualKey: code, keyDown: false) {
            down.flags = flags
            up.flags = flags
            down.post(tap: .cghidEventTap)
            usleep(20000)
            up.post(tap: .cghidEventTap)
        }

        // 逆序抬起修饰键
        for mod in mods.reversed() {
            pressed.remove(mod.flag)
            if let up = CGEvent(keyboardEventSource: source, virtualKey: mod.key, keyDown: false) {
                up.flags = pressed
                up.post(tap: .cghidEventTap)
            }
        }
    }
}
