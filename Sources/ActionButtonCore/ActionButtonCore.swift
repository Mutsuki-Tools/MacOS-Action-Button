import Foundation

/// 狀態欄下拉選單中的單一動作識別碼。
public enum ActionID: String, CaseIterable, Codable, Sendable {
    // 系統手勢
    case missionControl
    case appExpose
    case showDesktop
    case spaceLeft
    case spaceRight
    case apps

    // 視窗排版
    case maximize
    case leftHalf
    case rightHalf
    case center
    case moveToNextScreen

    // 視窗控制
    case toggleFullScreen
    case minimize
    case hideApp
    case closeWindow

    public var group: MenuGroup {
        switch self {
        case .missionControl, .appExpose, .showDesktop, .spaceLeft, .spaceRight, .apps:
            return .systemGestures
        case .maximize, .leftHalf, .rightHalf, .center, .moveToNextScreen:
            return .windowTiling
        case .toggleFullScreen, .minimize, .hideApp, .closeWindow:
            return .windowControls
        }
    }

    public var title: String {
        switch self {
        case .missionControl:
            return "指揮中心"
        case .appExpose:
            return "應用程式視窗"
        case .showDesktop:
            return "顯示桌面"
        case .spaceLeft:
            return "上一個桌面空間"
        case .spaceRight:
            return "下一個桌面空間"
        case .apps:
            return "應用程式列表"
        case .maximize:
            return "填滿螢幕"
        case .leftHalf:
            return "左半螢幕"
        case .rightHalf:
            return "右半螢幕"
        case .center:
            return "置中視窗"
        case .moveToNextScreen:
            return "移至下一個螢幕"
        case .toggleFullScreen:
            return "切換全螢幕"
        case .minimize:
            return "最小化視窗"
        case .hideApp:
            return "隱藏目前 App"
        case .closeWindow:
            return "關閉視窗"
        }
    }

    public var symbolName: String {
        switch self {
        case .missionControl:
            return "rectangle.3.group"
        case .appExpose:
            return "macwindow.on.rectangle"
        case .showDesktop:
            return "menubar.dock.rectangle"
        case .spaceLeft:
            return "chevron.left.square"
        case .spaceRight:
            return "chevron.right.square"
        case .apps:
            return "square.grid.3x3"
        case .maximize:
            return "arrow.up.left.and.arrow.down.right"
        case .leftHalf:
            return "rectangle.lefthalf.filled"
        case .rightHalf:
            return "rectangle.righthalf.filled"
        case .center:
            return "rectangle.center.inset.filled"
        case .moveToNextScreen:
            return "display.2"
        case .toggleFullScreen:
            return "arrow.up.backward.and.arrow.down.forward.rectangle"
        case .minimize:
            return "minus.rectangle"
        case .hideApp:
            return "eye.slash"
        case .closeWindow:
            return "xmark.rectangle"
        }
    }
}

/// 下拉選單中的選單分組。
public enum MenuGroup: String, CaseIterable, Sendable {
    case systemGestures
    case windowTiling
    case windowControls

    public var title: String {
        switch self {
        case .systemGestures:
            return "系統手勢"
        case .windowTiling:
            return "視窗排版"
        case .windowControls:
            return "視窗控制"
        }
    }
}

/// 單一選單項目的呈現資料。
public struct MenuActionItem: Equatable, Sendable {
    public let id: ActionID
    public let title: String
    public let symbolName: String
    public let isEnabled: Bool

    public init(id: ActionID, title: String, symbolName: String, isEnabled: Bool = true) {
        self.id = id
        self.title = title
        self.symbolName = symbolName
        self.isEnabled = isEnabled
    }
}

/// 選單分組呈現模型。
public struct MenuSection: Equatable, Sendable {
    public let group: MenuGroup
    public let title: String
    public let items: [MenuActionItem]

    public init(group: MenuGroup, title: String, items: [MenuActionItem]) {
        self.group = group
        self.title = title
        self.items = items
    }
}

/// 狀態欄下拉選單完整呈現模型。
public struct MenuModel: Equatable, Sendable {
    public let accessibilityWarningTitle: String?
    public let sections: [MenuSection]

    public init(accessibilityWarningTitle: String? = nil, sections: [MenuSection]) {
        self.accessibilityWarningTitle = accessibilityWarningTitle
        self.sections = sections
    }
}

/// 內建系統應用程式識別碼。
public enum SystemApplication: Equatable, Sendable {
    case missionControl
    case apps
}

/// macOS Dock 原生手勢通知識別碼。
public enum DockNotification: Equatable, Sendable {
    case appExpose
    case showDesktop
}

/// macOS 系統符號熱鍵識別碼。
public enum SymbolicHotKeyID: Int, Equatable, Sendable {
    case moveLeftASpace = 79
    case moveRightASpace = 81
}

/// 鍵盤事件修飾鍵組合。
public struct KeyModifiers: OptionSet, Equatable, Sendable {
    public let rawValue: UInt64

    public init(rawValue: UInt64) {
        self.rawValue = rawValue
    }

    public static let control = KeyModifiers(rawValue: 1 << 0)
    public static let option = KeyModifiers(rawValue: 1 << 1)
    public static let shift = KeyModifiers(rawValue: 1 << 2)
    public static let command = KeyModifiers(rawValue: 1 << 3)
    public static let numericPad = KeyModifiers(rawValue: 1 << 4)
    public static let secondaryFn = KeyModifiers(rawValue: 1 << 5)
}

/// 鍵盤事件組合（虛擬按鍵碼與修飾鍵）。
public struct KeyChord: Equatable, Sendable {
    public let keyCode: UInt16
    public let modifiers: KeyModifiers

    public init(keyCode: UInt16, modifiers: KeyModifiers) {
        self.keyCode = keyCode
        self.modifiers = modifiers
    }
}

/// 與平台無關的二維矩形值型別。
public struct ScreenRect: Equatable, Sendable {
    public let x: Double
    public let y: Double
    public let width: Double
    public let height: Double

    public init(x: Double, y: Double, width: Double, height: Double) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }

    public var maxX: Double { x + width }
    public var maxY: Double { y + height }
    public var midX: Double { x + width / 2 }
    public var midY: Double { y + height / 2 }

    public func intersectionArea(with other: ScreenRect) -> Double {
        let overlapWidth = min(maxX, other.maxX) - max(x, other.x)
        let overlapHeight = min(maxY, other.maxY) - max(y, other.y)
        guard overlapWidth > 0, overlapHeight > 0 else { return 0 }
        return overlapWidth * overlapHeight
    }
}

/// 顯示器資訊（採用 AppKit 座標系：主螢幕左下為原點，Y 軸向上）。
public struct ScreenInfo: Equatable, Sendable {
    public let frame: ScreenRect
    public let visibleFrame: ScreenRect

    public init(frame: ScreenRect, visibleFrame: ScreenRect) {
        self.frame = frame
        self.visibleFrame = visibleFrame
    }
}

/// 目標視窗快照（採用 macOS Accessibility 座標系：主螢幕左上為原點，Y 軸向下）。
public struct WindowSnapshot: Equatable, Sendable {
    public let frame: ScreenRect
    public let isMovable: Bool
    public let isResizable: Bool

    public init(frame: ScreenRect, isMovable: Bool = true, isResizable: Bool = true) {
        self.frame = frame
        self.isMovable = isMovable
        self.isResizable = isResizable
    }
}

/// 目標視窗控制指令。
public enum WindowControlCommand: Equatable, Sendable {
    case toggleFullScreen
    case minimize
    case close
}

/// 核心模組與 macOS 系統框架之間唯一的橋接接縫。
public protocol SystemBridge: AnyObject {
    func isAccessibilityTrusted() -> Bool
    func requestAccessibilityAndOpenSettings()
    func openSystemApplication(_ app: SystemApplication)
    func sendDockNotification(_ notification: DockNotification) -> Bool
    func symbolicHotKey(for id: SymbolicHotKeyID) -> KeyChord?
    func postKeyChord(_ chord: KeyChord)
    func screens() -> [ScreenInfo]
    func targetWindow() -> WindowSnapshot?
    func setTargetWindowFrame(_ frame: ScreenRect)
    func performWindowControl(_ command: WindowControlCommand)
    func hideTargetApplication()
    func loadHiddenActionIDs() -> Set<ActionID>
    func saveHiddenActionIDs(_ ids: Set<ActionID>)
    func isLaunchAtLoginEnabled() -> Bool
    func setLaunchAtLoginEnabled(_ enabled: Bool) -> Bool
}

/// 系統手勢鍵盤後備與預設切換使用的 macOS 虛擬按鍵碼。
private enum VirtualKeyCode {
    static let f11: UInt16 = 103
    static let leftArrow: UInt16 = 123
    static let rightArrow: UInt16 = 124
    static let downArrow: UInt16 = 125
}

/// MacOSActionButton 的核心深模組。
public final class ActionButtonCore {
    public static let accessibilityWarningMessage = "⚠️ 需要輔助使用權限（點擊前往設定）"

    private let system: SystemBridge
    private var hiddenActionIDs: Set<ActionID>

    public init(system: SystemBridge) {
        self.system = system
        self.hiddenActionIDs = system.loadHiddenActionIDs()
    }

    public func buildMenuModel() -> MenuModel {
        let warning = system.isAccessibilityTrusted() ? nil : Self.accessibilityWarningMessage
        let hasMultipleScreens = system.screens().count >= 2

        let sections = MenuGroup.allCases.compactMap { group -> MenuSection? in
            let items = ActionID.allCases
                .filter { $0.group == group && !hiddenActionIDs.contains($0) }
                .map { action in
                    let isEnabled = action == .moveToNextScreen ? hasMultipleScreens : true
                    return MenuActionItem(
                        id: action,
                        title: action.title,
                        symbolName: action.symbolName,
                        isEnabled: isEnabled
                    )
                }
            guard !items.isEmpty else { return nil }
            return MenuSection(group: group, title: group.title, items: items)
        }
        return MenuModel(accessibilityWarningTitle: warning, sections: sections)
    }

    public func perform(_ action: ActionID) {
        switch action {
        case .missionControl:
            system.openSystemApplication(.missionControl)
        case .apps:
            system.openSystemApplication(.apps)
        case .appExpose:
            if !system.sendDockNotification(.appExpose) {
                postKeyIfTrusted(KeyChord(keyCode: VirtualKeyCode.downArrow, modifiers: [.control, .secondaryFn]))
            }
        case .showDesktop:
            if !system.sendDockNotification(.showDesktop) {
                postKeyIfTrusted(KeyChord(keyCode: VirtualKeyCode.f11, modifiers: [.secondaryFn]))
            }
        case .spaceLeft:
            let chord = system.symbolicHotKey(for: .moveLeftASpace)
                ?? KeyChord(keyCode: VirtualKeyCode.leftArrow, modifiers: [.control, .secondaryFn])
            postKeyIfTrusted(chord)
        case .spaceRight:
            let chord = system.symbolicHotKey(for: .moveRightASpace)
                ?? KeyChord(keyCode: VirtualKeyCode.rightArrow, modifiers: [.control, .secondaryFn])
            postKeyIfTrusted(chord)
        case .maximize:
            applyTiling { visible in visible }
        case .leftHalf:
            applyTiling { visible in
                let halfWidth = floor(visible.width / 2)
                return ScreenRect(x: visible.x, y: visible.y, width: halfWidth, height: visible.height)
            }
        case .rightHalf:
            applyTiling { visible in
                let leftWidth = floor(visible.width / 2)
                return ScreenRect(
                    x: visible.x + leftWidth,
                    y: visible.y,
                    width: visible.width - leftWidth,
                    height: visible.height
                )
            }
        case .center:
            applyTiling { visible in
                let width = round(visible.width * 0.75)
                let height = round(visible.height * 0.75)
                let x = round(visible.x + (visible.width - width) / 2)
                let y = round(visible.y + (visible.height - height) / 2)
                return ScreenRect(x: x, y: y, width: width, height: height)
            }
        case .moveToNextScreen:
            moveTargetWindowToNextScreen()
        case .toggleFullScreen:
            performWindowControlIfAvailable(.toggleFullScreen)
        case .minimize:
            performWindowControlIfAvailable(.minimize)
        case .hideApp:
            system.hideTargetApplication()
        case .closeWindow:
            performWindowControlIfAvailable(.close)
        }
    }

    private func performWindowControlIfAvailable(_ command: WindowControlCommand) {
        guard system.isAccessibilityTrusted(),
              system.targetWindow() != nil
        else { return }
        system.performWindowControl(command)
    }

    public func openAccessibilitySettings() {
        system.requestAccessibilityAndOpenSettings()
    }

    public var isAccessibilityTrusted: Bool {
        system.isAccessibilityTrusted()
    }

    public func isActionVisible(_ action: ActionID) -> Bool {
        !hiddenActionIDs.contains(action)
    }

    public func setActionVisible(_ action: ActionID, visible: Bool) {
        if visible {
            hiddenActionIDs.remove(action)
        } else {
            hiddenActionIDs.insert(action)
        }
        system.saveHiddenActionIDs(hiddenActionIDs)
    }

    public var isLaunchAtLoginEnabled: Bool {
        system.isLaunchAtLoginEnabled()
    }

    @discardableResult
    public func setLaunchAtLogin(_ enabled: Bool) -> Bool {
        system.setLaunchAtLoginEnabled(enabled)
    }

    private func postKeyIfTrusted(_ chord: KeyChord) {
        guard system.isAccessibilityTrusted() else { return }
        system.postKeyChord(chord)
    }

    private struct AXScreen {
        let frame: ScreenRect
        let visibleFrame: ScreenRect
    }

    private func axScreens() -> [AXScreen] {
        let rawScreens = system.screens()
        guard let primaryHeight = rawScreens.first?.frame.height else { return [] }
        return rawScreens.map { screen in
            AXScreen(
                frame: appKitToAX(screen.frame, primaryHeight: primaryHeight),
                visibleFrame: appKitToAX(screen.visibleFrame, primaryHeight: primaryHeight)
            )
        }
    }

    private func appKitToAX(_ rect: ScreenRect, primaryHeight: Double) -> ScreenRect {
        ScreenRect(
            x: rect.x,
            y: primaryHeight - (rect.y + rect.height),
            width: rect.width,
            height: rect.height
        )
    }

    private func targetScreenIndex(for windowFrame: ScreenRect, in screens: [AXScreen]) -> Int? {
        guard !screens.isEmpty else { return nil }
        var bestIndex = 0
        var bestArea = -1.0

        for (index, screen) in screens.enumerated() {
            let area = windowFrame.intersectionArea(with: screen.visibleFrame)
            if area > bestArea {
                bestArea = area
                bestIndex = index
            }
        }

        if bestArea > 0 {
            return bestIndex
        }

        // 若目標視窗未與可見工作區重疊（例如僅接觸選單列或位於螢幕外），依序以完整顯示器重疊與最近中心點判定
        for (index, screen) in screens.enumerated() {
            let area = windowFrame.intersectionArea(with: screen.frame)
            if area > bestArea {
                bestArea = area
                bestIndex = index
            }
        }

        if bestArea > 0 {
            return bestIndex
        }

        var nearestIndex = 0
        var nearestDistance = Double.greatestFiniteMagnitude
        for (index, screen) in screens.enumerated() {
            let dx = windowFrame.midX - screen.visibleFrame.midX
            let dy = windowFrame.midY - screen.visibleFrame.midY
            let dist = dx * dx + dy * dy
            if dist < nearestDistance {
                nearestDistance = dist
                nearestIndex = index
            }
        }
        return nearestIndex
    }

    private func applyTiling(_ compute: (ScreenRect) -> ScreenRect) {
        guard system.isAccessibilityTrusted(),
              let window = system.targetWindow(),
              window.isMovable,
              window.isResizable
        else { return }

        let screens = axScreens()
        guard let screenIndex = targetScreenIndex(for: window.frame, in: screens) else { return }

        let targetFrame = compute(screens[screenIndex].visibleFrame)
        system.setTargetWindowFrame(targetFrame)
    }

    private func moveTargetWindowToNextScreen() {
        guard system.isAccessibilityTrusted(),
              let window = system.targetWindow(),
              window.isMovable
        else { return }

        let screens = axScreens()
        guard screens.count >= 2,
              let currentIndex = targetScreenIndex(for: window.frame, in: screens)
        else { return }

        let src = screens[currentIndex].visibleFrame
        let dest = screens[(currentIndex + 1) % screens.count].visibleFrame

        let newWidth = window.isResizable ? min(window.frame.width, dest.width) : window.frame.width
        let newHeight = window.isResizable ? min(window.frame.height, dest.height) : window.frame.height

        let offsetX = src.width > 0 ? (window.frame.x - src.x) / src.width : 0
        let offsetY = src.height > 0 ? (window.frame.y - src.y) / src.height : 0

        let rawX = dest.x + offsetX * dest.width
        let rawY = dest.y + offsetY * dest.height

        let maxX = max(dest.x, dest.maxX - newWidth)
        let maxY = max(dest.y, dest.maxY - newHeight)

        let clampedX = round(min(max(rawX, dest.x), maxX))
        let clampedY = round(min(max(rawY, dest.y), maxY))

        system.setTargetWindowFrame(
            ScreenRect(x: clampedX, y: clampedY, width: round(newWidth), height: round(newHeight))
        )
    }
}
