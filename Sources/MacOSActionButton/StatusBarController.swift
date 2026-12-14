import ActionButtonCore
import AppKit

/// 負責管理狀態欄圖示與原生繁體中文下拉選單。
@MainActor
final class StatusBarController: NSObject, NSMenuDelegate {
    private let core: ActionButtonCore
    private let onMenuWillOpen: () -> Void
    private let onOpenPreferences: () -> Void
    private let statusItem: NSStatusItem
    private let menu: NSMenu

    init(
        core: ActionButtonCore,
        onMenuWillOpen: @escaping () -> Void = {},
        onOpenPreferences: @escaping () -> Void = {}
    ) {
        self.core = core
        self.onMenuWillOpen = onMenuWillOpen
        self.onOpenPreferences = onOpenPreferences
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        self.menu = NSMenu()
        super.init()

        configureStatusButton()
        menu.delegate = self
        menu.autoenablesItems = false
        statusItem.menu = menu
    }

    private func configureStatusButton() {
        guard let button = statusItem.button else { return }
        let image = NSImage(
            systemSymbolName: "macwindow.on.rectangle",
            accessibilityDescription: "MacOSActionButton"
        )
        image?.isTemplate = true
        button.image = image
        button.toolTip = "MacOSActionButton"
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        onMenuWillOpen()
        rebuildMenu()
    }

    private func rebuildMenu() {
        menu.removeAllItems()
        let model = core.buildMenuModel()

        if let warningTitle = model.accessibilityWarningTitle {
            let warningItem = NSMenuItem(
                title: warningTitle,
                action: #selector(handleOpenAccessibilitySettings),
                keyEquivalent: ""
            )
            warningItem.target = self
            menu.addItem(warningItem)
            menu.addItem(.separator())
        }

        for (index, section) in model.sections.enumerated() {
            if index > 0 {
                menu.addItem(.separator())
            }
            menu.addItem(NSMenuItem.sectionHeader(title: section.title))

            for item in section.items {
                let menuItem = NSMenuItem(
                    title: item.title,
                    action: #selector(handleActionItem(_:)),
                    keyEquivalent: ""
                )
                menuItem.target = self
                menuItem.representedObject = item.id
                menuItem.isEnabled = item.isEnabled
                menuItem.image = makeTemplateSymbolImage(item.symbolName, description: item.title)
                menu.addItem(menuItem)
            }
        }

        if !model.sections.isEmpty {
            menu.addItem(.separator())
        }

        let preferencesItem = NSMenuItem(
            title: "偏好設定…",
            action: #selector(handleOpenPreferences),
            keyEquivalent: ""
        )
        preferencesItem.target = self
        preferencesItem.image = makeTemplateSymbolImage("gearshape", description: "偏好設定")
        menu.addItem(preferencesItem)

        let quitItem = NSMenuItem(
            title: "結束",
            action: #selector(handleQuit),
            keyEquivalent: ""
        )
        quitItem.target = self
        quitItem.image = makeTemplateSymbolImage("power", description: "結束")
        menu.addItem(quitItem)
    }

    private func makeTemplateSymbolImage(_ systemSymbolName: String, description: String) -> NSImage? {
        guard let image = NSImage(systemSymbolName: systemSymbolName, accessibilityDescription: description) else {
            return nil
        }
        image.isTemplate = true
        return image
    }

    @objc private func handleActionItem(_ sender: NSMenuItem) {
        guard let actionID = sender.representedObject as? ActionID else { return }
        core.perform(actionID)
    }

    @objc private func handleOpenAccessibilitySettings() {
        core.openAccessibilitySettings()
    }

    @objc private func handleOpenPreferences() {
        onOpenPreferences()
    }

    @objc private func handleQuit() {
        NSApplication.shared.terminate(nil)
    }
}
