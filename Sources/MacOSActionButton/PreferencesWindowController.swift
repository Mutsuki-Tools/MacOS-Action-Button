import ActionButtonCore
import AppKit
import SwiftUI

/// 管理單一偏好設定視窗實例；開啟時置於前景，關閉後維持純背景狀態欄常駐。
@MainActor
final class PreferencesWindowController {
    private let viewModel: PreferencesViewModel
    private var window: NSWindow?

    init(core: ActionButtonCore) {
        self.viewModel = PreferencesViewModel(core: core)
    }

    func show() {
        viewModel.refreshSystemStatus()

        if let existing = window {
            existing.makeKeyAndOrderFront(nil)
            NSApplication.shared.activate(ignoringOtherApps: true)
            return
        }

        let hostingController = NSHostingController(rootView: PreferencesView(viewModel: viewModel))
        let newWindow = NSWindow(contentViewController: hostingController)
        newWindow.title = "MacOSActionButton 偏好設定"
        newWindow.styleMask = [.titled, .closable, .miniaturizable]
        newWindow.isReleasedWhenClosed = false
        newWindow.center()
        newWindow.makeKeyAndOrderFront(nil)
        NSApplication.shared.activate(ignoringOtherApps: true)

        self.window = newWindow
    }
}
