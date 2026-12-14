import ActionButtonCore
import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusBarController: StatusBarController?
    private var preferencesWindowController: PreferencesWindowController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let system = MacOSSystemAdapter()
        let core = ActionButtonCore(system: system)
        let preferences = PreferencesWindowController(core: core)
        self.preferencesWindowController = preferences

        statusBarController = StatusBarController(
            core: core,
            onMenuWillOpen: { system.captureFrontmostAppBeforeMenuOpen() },
            onOpenPreferences: { preferences.show() }
        )
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
