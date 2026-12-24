import AppKit
import ApplicationServices

/// 菜单栏应用入口与权限状态展示。
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    private var permissionItem: NSMenuItem?
    private var permissionObserver: NSObjectProtocol?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // 运行时隐藏 Dock 图标（配合打包后的 Info.plist LSUIElement=true）。
        NSApp.setActivationPolicy(.accessory)
        setupMenuBar()

        // 动作执行前若权限被拒，刷新菜单栏提示状态。
        permissionObserver = NotificationCenter.default.addObserver(
            forName: .almondPermissionDenied,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.refreshPermissionUI()
            }
        }

        TouchSource.start()
    }

    private func setupMenuBar() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem = item

        let menu = NSMenu()

        let permissionItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
        permissionItem.isEnabled = false
        self.permissionItem = permissionItem
        menu.addItem(permissionItem)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(
            title: "退出",
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        )
        quitItem.target = NSApp
        menu.addItem(quitItem)

        item.menu = menu

        refreshPermissionUI()
    }

    private func refreshPermissionUI() {
        let trusted = AXIsProcessTrusted()

        // 权限状态决定图标：未授权时用警告三角形提示。
        let symbolName = trusted ? "cursorarrow.motionlines" : "exclamationmark.triangle.fill"
        if let button = statusItem?.button {
            if let image = NSImage(
                systemSymbolName: symbolName,
                accessibilityDescription: "AlmondTrackpadActions"
            ) {
                image.isTemplate = true
                button.image = image
            } else {
                button.title = "🍬"
            }
        }

        permissionItem?.title = trusted
            ? "辅助功能权限：已授权"
            : "辅助功能权限：未授权（请在系统设置中开启）"
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
