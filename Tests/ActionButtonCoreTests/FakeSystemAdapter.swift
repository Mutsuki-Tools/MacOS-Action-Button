import ActionButtonCore
import Foundation

final class FakeSystemAdapter: SystemBridge {
    var accessibilityTrusted: Bool = true
    var dockNotificationSucceeds: Bool = true
    var symbolicHotKeys: [SymbolicHotKeyID: KeyChord] = [:]
    var connectedScreens: [ScreenInfo] = [
        ScreenInfo(
            frame: ScreenRect(x: 0, y: 0, width: 1440, height: 900),
            visibleFrame: ScreenRect(x: 0, y: 75, width: 1440, height: 800)
        ),
    ]
    var currentTargetWindow: WindowSnapshot?
    var storedHiddenActionIDs: Set<ActionID> = []
    var launchAtLoginEnabled: Bool = false
    var launchAtLoginSucceeds: Bool = true

    private(set) var openedApps: [SystemApplication] = []
    private(set) var sentDockNotifications: [DockNotification] = []
    private(set) var postedKeyChords: [KeyChord] = []
    private(set) var accessibilitySettingsOpenCount: Int = 0
    private(set) var appliedWindowFrames: [ScreenRect] = []
    private(set) var performedWindowControls: [WindowControlCommand] = []
    private(set) var hideTargetApplicationCount: Int = 0

    func isAccessibilityTrusted() -> Bool {
        accessibilityTrusted
    }

    func requestAccessibilityAndOpenSettings() {
        accessibilitySettingsOpenCount += 1
    }

    func openSystemApplication(_ app: SystemApplication) {
        openedApps.append(app)
    }

    func sendDockNotification(_ notification: DockNotification) -> Bool {
        sentDockNotifications.append(notification)
        return dockNotificationSucceeds
    }

    func symbolicHotKey(for id: SymbolicHotKeyID) -> KeyChord? {
        symbolicHotKeys[id]
    }

    func postKeyChord(_ chord: KeyChord) {
        postedKeyChords.append(chord)
    }

    func screens() -> [ScreenInfo] {
        connectedScreens
    }

    func targetWindow() -> WindowSnapshot? {
        currentTargetWindow
    }

    func setTargetWindowFrame(_ frame: ScreenRect) {
        appliedWindowFrames.append(frame)
        if let existing = currentTargetWindow {
            currentTargetWindow = WindowSnapshot(
                frame: frame,
                isMovable: existing.isMovable,
                isResizable: existing.isResizable
            )
        }
    }

    func performWindowControl(_ command: WindowControlCommand) {
        performedWindowControls.append(command)
    }

    func hideTargetApplication() {
        hideTargetApplicationCount += 1
    }

    func loadHiddenActionIDs() -> Set<ActionID> {
        storedHiddenActionIDs
    }

    func saveHiddenActionIDs(_ ids: Set<ActionID>) {
        storedHiddenActionIDs = ids
    }

    func isLaunchAtLoginEnabled() -> Bool {
        launchAtLoginEnabled
    }

    func setLaunchAtLoginEnabled(_ enabled: Bool) -> Bool {
        guard launchAtLoginSucceeds else { return false }
        launchAtLoginEnabled = enabled
        return true
    }
}
