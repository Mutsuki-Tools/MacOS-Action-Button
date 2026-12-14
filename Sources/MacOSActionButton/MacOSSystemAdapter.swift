import ActionButtonCore
import AppKit
import ApplicationServices
import Darwin
import Foundation
import os
import ServiceManagement

/// 正式執行期使用的 macOS 系統轉接器，實作唯一的 `SystemBridge` 接縫。
final class MacOSSystemAdapter: SystemBridge, @unchecked Sendable {
    /// macOS 私有符號 `CoreDockSendNotification` 的 C ABI 簽章（回傳 0 代表成功）。
    private typealias CoreDockSendNotificationFn = @convention(c) (CFString, UnsafeMutableRawPointer?) -> Int32

    private enum SymbolicHotKeyModifierMask {
        static let shift: UInt64 = 1 << 17
        static let control: UInt64 = 1 << 18
        static let option: UInt64 = 1 << 19
        static let command: UInt64 = 1 << 20
    }

    private let lastExternalAppPID = OSAllocatedUnfairLock<pid_t?>(initialState: nil)
    private var activationObserver: NSObjectProtocol?

    private lazy var coreDockSendNotification: CoreDockSendNotificationFn? = {
        let paths = [
            "/System/Library/Frameworks/ApplicationServices.framework/Frameworks/HIServices.framework/HIServices",
            "/System/Library/Frameworks/ApplicationServices.framework/ApplicationServices",
        ]
        for path in paths {
            guard let handle = dlopen(path, RTLD_LAZY) else { continue }
            if let symbol = dlsym(handle, "CoreDockSendNotification") {
                return unsafeBitCast(symbol, to: CoreDockSendNotificationFn.self)
            }
        }
        return nil
    }()

    init() {
        recordFrontmostExternalApp()
        activationObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication else {
                return
            }
            self?.recordIfExternal(app)
        }
    }

    deinit {
        if let observer = activationObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(observer)
        }
    }

    func captureFrontmostAppBeforeMenuOpen() {
        recordFrontmostExternalApp()
    }

    func isAccessibilityTrusted() -> Bool {
        AXIsProcessTrusted()
    }

    func requestAccessibilityAndOpenSettings() {
        let promptKey = "AXTrustedCheckOptionPrompt" as CFString
        let options = [promptKey: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)

        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    func openSystemApplication(_ app: SystemApplication) {
        let candidatePaths: [String]
        switch app {
        case .missionControl:
            candidatePaths = ["/System/Applications/Mission Control.app"]
        case .apps:
            candidatePaths = [
                "/System/Applications/Apps.app",
                "/System/Applications/Launchpad.app",
            ]
        }

        guard let existingPath = candidatePaths.first(where: { FileManager.default.fileExists(atPath: $0) }) else {
            return
        }

        let url = URL(fileURLWithPath: existingPath)
        let configuration = NSWorkspace.OpenConfiguration()
        NSWorkspace.shared.openApplication(at: url, configuration: configuration)
    }

    func sendDockNotification(_ notification: DockNotification) -> Bool {
        guard let send = coreDockSendNotification else { return false }
        let name: CFString
        switch notification {
        case .appExpose:
            name = "com.apple.expose.front.awake" as CFString
        case .showDesktop:
            name = "com.apple.showdesktop.awake" as CFString
        }
        return send(name, nil) == 0
    }

    func symbolicHotKey(for id: SymbolicHotKeyID) -> KeyChord? {
        guard let domain = UserDefaults.standard.persistentDomain(forName: "com.apple.symbolichotkeys"),
              let hotKeys = domain["AppleSymbolicHotKeys"] as? [String: Any],
              let entry = hotKeys[String(id.rawValue)] as? [String: Any],
              let enabled = entry["enabled"] as? Bool,
              enabled,
              let value = entry["value"] as? [String: Any],
              let parameters = value["parameters"] as? [Int],
              parameters.count >= 3
        else {
            return nil
        }

        let virtualKeyCode = parameters[1]
        let modifierMask = UInt64(parameters[2])
        guard virtualKeyCode >= 0, virtualKeyCode <= Int(UInt16.max) else {
            return nil
        }

        var modifiers: KeyModifiers = []
        if modifierMask & SymbolicHotKeyModifierMask.shift != 0 { modifiers.insert(.shift) }
        if modifierMask & SymbolicHotKeyModifierMask.control != 0 { modifiers.insert(.control) }
        if modifierMask & SymbolicHotKeyModifierMask.option != 0 { modifiers.insert(.option) }
        if modifierMask & SymbolicHotKeyModifierMask.command != 0 { modifiers.insert(.command) }

        return KeyChord(keyCode: UInt16(virtualKeyCode), modifiers: modifiers)
    }

    func postKeyChord(_ chord: KeyChord) {
        guard let source = CGEventSource(stateID: .hidSystemState),
              let keyDown = CGEvent(keyboardEventSource: source, virtualKey: chord.keyCode, keyDown: true),
              let keyUp = CGEvent(keyboardEventSource: source, virtualKey: chord.keyCode, keyDown: false)
        else {
            return
        }

        var flags: CGEventFlags = []
        if chord.modifiers.contains(.control) { flags.insert(.maskControl) }
        if chord.modifiers.contains(.option) { flags.insert(.maskAlternate) }
        if chord.modifiers.contains(.shift) { flags.insert(.maskShift) }
        if chord.modifiers.contains(.command) { flags.insert(.maskCommand) }

        keyDown.flags = flags
        keyUp.flags = flags
        keyDown.post(tap: .cghidEventTap)
        keyUp.post(tap: .cghidEventTap)
    }

    func screens() -> [ScreenInfo] {
        NSScreen.screens.map { screen in
            ScreenInfo(
                frame: ScreenRect(
                    x: Double(screen.frame.origin.x),
                    y: Double(screen.frame.origin.y),
                    width: Double(screen.frame.size.width),
                    height: Double(screen.frame.size.height)
                ),
                visibleFrame: ScreenRect(
                    x: Double(screen.visibleFrame.origin.x),
                    y: Double(screen.visibleFrame.origin.y),
                    width: Double(screen.visibleFrame.size.width),
                    height: Double(screen.visibleFrame.size.height)
                )
            )
        }
    }

    func targetWindow() -> WindowSnapshot? {
        guard let window = resolveTargetAXWindow(),
              let position = readPointAttribute(kAXPositionAttribute as CFString, on: window),
              let size = readSizeAttribute(kAXSizeAttribute as CFString, on: window)
        else {
            return nil
        }

        var positionSettable: DarwinBoolean = false
        var sizeSettable: DarwinBoolean = false
        AXUIElementIsAttributeSettable(window, kAXPositionAttribute as CFString, &positionSettable)
        AXUIElementIsAttributeSettable(window, kAXSizeAttribute as CFString, &sizeSettable)

        return WindowSnapshot(
            frame: ScreenRect(
                x: Double(position.x),
                y: Double(position.y),
                width: Double(size.width),
                height: Double(size.height)
            ),
            isMovable: positionSettable.boolValue,
            isResizable: sizeSettable.boolValue
        )
    }

    func setTargetWindowFrame(_ frame: ScreenRect) {
        guard let window = resolveTargetAXWindow() else { return }

        var position = CGPoint(x: frame.x, y: frame.y)
        var size = CGSize(width: frame.width, height: frame.height)

        // 先設定位置再設尺寸，接著重套位置，可處理跨異質螢幕或視窗最小尺寸限制的系統夾緊行為
        if let posValue = AXValueCreate(.cgPoint, &position) {
            AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, posValue)
        }
        if let sizeValue = AXValueCreate(.cgSize, &size) {
            AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, sizeValue)
        }
        if let posValue = AXValueCreate(.cgPoint, &position) {
            AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, posValue)
        }
    }

    func performWindowControl(_ command: WindowControlCommand) {
        guard let window = resolveTargetAXWindow() else { return }
        switch command {
        case .toggleFullScreen:
            toggleFullScreen(on: window)
        case .minimize:
            minimizeWindow(on: window)
        case .close:
            pressButtonAttribute(kAXCloseButtonAttribute as CFString, on: window)
        }
    }

    func hideTargetApplication() {
        resolveTargetRunningApplication()?.hide()
    }

    private static let hiddenActionsDefaultsKey = "MacOSActionButton.hiddenActionIDs"

    func loadHiddenActionIDs() -> Set<ActionID> {
        let saved = UserDefaults.standard.stringArray(forKey: Self.hiddenActionsDefaultsKey) ?? []
        return Set(saved.compactMap(ActionID.init(rawValue:)))
    }

    func saveHiddenActionIDs(_ ids: Set<ActionID>) {
        UserDefaults.standard.set(ids.map(\.rawValue).sorted(), forKey: Self.hiddenActionsDefaultsKey)
    }

    func isLaunchAtLoginEnabled() -> Bool {
        SMAppService.mainApp.status == .enabled
    }

    func setLaunchAtLoginEnabled(_ enabled: Bool) -> Bool {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            return SMAppService.mainApp.status == (enabled ? .enabled : .notRegistered)
                || (!enabled && SMAppService.mainApp.status != .enabled)
        } catch {
            return false
        }
    }

    private func toggleFullScreen(on window: AXUIElement) {
        let fullScreenAttr = "AXFullScreen" as CFString
        var rawValue: CFTypeRef?
        var settable: DarwinBoolean = false
        if AXUIElementCopyAttributeValue(window, fullScreenAttr, &rawValue) == .success,
           let isFullScreen = rawValue as? Bool,
           AXUIElementIsAttributeSettable(window, fullScreenAttr, &settable) == .success,
           settable.boolValue
        {
            let nextValue: CFBoolean = isFullScreen ? kCFBooleanFalse : kCFBooleanTrue
            if AXUIElementSetAttributeValue(window, fullScreenAttr, nextValue) == .success {
                return
            }
        }
        pressButtonAttribute("AXFullScreenButton" as CFString, on: window)
    }

    private func minimizeWindow(on window: AXUIElement) {
        let minimizedAttr = kAXMinimizedAttribute as CFString
        var settable: DarwinBoolean = false
        if AXUIElementIsAttributeSettable(window, minimizedAttr, &settable) == .success,
           settable.boolValue,
           AXUIElementSetAttributeValue(window, minimizedAttr, kCFBooleanTrue) == .success
        {
            return
        }
        pressButtonAttribute(kAXMinimizeButtonAttribute as CFString, on: window)
    }

    private func pressButtonAttribute(_ attribute: CFString, on window: AXUIElement) {
        var rawButton: CFTypeRef?
        guard AXUIElementCopyAttributeValue(window, attribute, &rawButton) == .success,
              let button = rawButton,
              CFGetTypeID(button) == AXUIElementGetTypeID()
        else { return }
        AXUIElementPerformAction(button as! AXUIElement, kAXPressAction as CFString)
    }

    // MARK: - 目標應用程式與目標視窗解析

    private func recordFrontmostExternalApp() {
        if let frontmost = NSWorkspace.shared.frontmostApplication {
            recordIfExternal(frontmost)
        }
    }

    private func recordIfExternal(_ app: NSRunningApplication) {
        guard app.processIdentifier != ProcessInfo.processInfo.processIdentifier else { return }
        lastExternalAppPID.withLock { $0 = app.processIdentifier }
    }

    func resolveTargetRunningApplication() -> NSRunningApplication? {
        let selfPID = ProcessInfo.processInfo.processIdentifier
        if let frontmost = NSWorkspace.shared.frontmostApplication,
           frontmost.processIdentifier != selfPID
        {
            lastExternalAppPID.withLock { $0 = frontmost.processIdentifier }
            return frontmost
        }
        let cachedPID = lastExternalAppPID.withLock { $0 }
        if let pid = cachedPID,
           let app = NSRunningApplication(processIdentifier: pid),
           !app.isTerminated
        {
            return app
        }
        return nil
    }

    func resolveTargetAXWindow() -> AXUIElement? {
        guard let app = resolveTargetRunningApplication() else { return nil }
        let axApp = AXUIElementCreateApplication(app.processIdentifier)

        var focusedValue: CFTypeRef?
        if AXUIElementCopyAttributeValue(axApp, kAXFocusedWindowAttribute as CFString, &focusedValue) == .success,
           let focused = focusedValue,
           CFGetTypeID(focused) == AXUIElementGetTypeID()
        {
            return (focused as! AXUIElement)
        }

        var mainValue: CFTypeRef?
        if AXUIElementCopyAttributeValue(axApp, kAXMainWindowAttribute as CFString, &mainValue) == .success,
           let main = mainValue,
           CFGetTypeID(main) == AXUIElementGetTypeID()
        {
            return (main as! AXUIElement)
        }

        return nil
    }

    private func readPointAttribute(_ attribute: CFString, on element: AXUIElement) -> CGPoint? {
        var rawValue: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute, &rawValue) == .success,
              let value = rawValue,
              CFGetTypeID(value) == AXValueGetTypeID()
        else { return nil }
        var point = CGPoint.zero
        guard AXValueGetValue(value as! AXValue, .cgPoint, &point) else { return nil }
        return point
    }

    private func readSizeAttribute(_ attribute: CFString, on element: AXUIElement) -> CGSize? {
        var rawValue: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute, &rawValue) == .success,
              let value = rawValue,
              CFGetTypeID(value) == AXValueGetTypeID()
        else { return nil }
        var size = CGSize.zero
        guard AXValueGetValue(value as! AXValue, .cgSize, &size) else { return nil }
        return size
    }
}
