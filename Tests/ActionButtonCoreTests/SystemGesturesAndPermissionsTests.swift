import Testing
import ActionButtonCore

@Suite("票證 02：完整系統手勢與輔助使用權限引導")
struct SystemGesturesAndPermissionsTests {
    @Test("系統手勢分組包含全部六項動作與正確繁體中文名稱")
    func systemGesturesGroupContainsAllSixActions() throws {
        let system = FakeSystemAdapter()
        let core = ActionButtonCore(system: system)

        let menu = core.buildMenuModel()
        let gestureSection = try #require(menu.sections.first { $0.group == .systemGestures })

        #expect(gestureSection.items.map(\.id) == [
            .missionControl,
            .appExpose,
            .showDesktop,
            .spaceLeft,
            .spaceRight,
            .apps,
        ])
        #expect(gestureSection.items.map(\.title) == [
            "指揮中心",
            "應用程式視窗",
            "顯示桌面",
            "上一個桌面空間",
            "下一個桌面空間",
            "應用程式列表",
        ])
    }

    @Test("未授予輔助使用權限時選單頂部顯示警告，授權後消失")
    func accessibilityWarningBannerReflectsTrustStatus() {
        let system = FakeSystemAdapter()
        system.accessibilityTrusted = false
        let core = ActionButtonCore(system: system)

        #expect(core.buildMenuModel().accessibilityWarningTitle == "⚠️ 需要輔助使用權限（點擊前往設定）")

        system.accessibilityTrusted = true
        #expect(core.buildMenuModel().accessibilityWarningTitle == nil)
    }

    @Test("點擊開啟輔助使用權限設定會觸發系統權限申請")
    func openAccessibilitySettingsForwardsToSystemBridge() {
        let system = FakeSystemAdapter()
        let core = ActionButtonCore(system: system)

        core.openAccessibilitySettings()

        #expect(system.accessibilitySettingsOpenCount == 1)
    }

    @Test("應用程式視窗與顯示桌面優先使用 Dock 通知，成功時不送出鍵盤後備事件")
    func appExposeAndShowDesktopPreferDockNotification() {
        let system = FakeSystemAdapter()
        system.dockNotificationSucceeds = true
        let core = ActionButtonCore(system: system)

        core.perform(.appExpose)
        core.perform(.showDesktop)

        #expect(system.sentDockNotifications == [.appExpose, .showDesktop])
        #expect(system.postedKeyChords.isEmpty)
    }

    @Test("Dock 通知失敗時，應用程式視窗與顯示桌面退回對應鍵盤事件（含 secondaryFn 旗標）")
    func appExposeAndShowDesktopFallbackToKeyEventsWhenDockFails() {
        let system = FakeSystemAdapter()
        system.accessibilityTrusted = true
        system.dockNotificationSucceeds = false
        let core = ActionButtonCore(system: system)

        core.perform(.appExpose)
        core.perform(.showDesktop)

        #expect(system.sentDockNotifications == [.appExpose, .showDesktop])
        #expect(system.postedKeyChords == [
            KeyChord(keyCode: 125, modifiers: [.control, .secondaryFn]),
            KeyChord(keyCode: 103, modifiers: [.secondaryFn]),
        ])
    }

    @Test("切換左右桌面空間優先採用系統符號熱鍵自訂值")
    func spaceSwitchingPrefersConfiguredSymbolicHotKeys() {
        let system = FakeSystemAdapter()
        system.accessibilityTrusted = true
        system.symbolicHotKeys = [
            .moveLeftASpace: KeyChord(keyCode: 45, modifiers: [.option, .command]),
            .moveRightASpace: KeyChord(keyCode: 46, modifiers: [.option, .command]),
        ]
        let core = ActionButtonCore(system: system)

        core.perform(.spaceLeft)
        core.perform(.spaceRight)

        #expect(system.postedKeyChords == [
            KeyChord(keyCode: 45, modifiers: [.option, .command]),
            KeyChord(keyCode: 46, modifiers: [.option, .command]),
        ])
    }

    @Test("未自訂符號熱鍵時，切換左右桌面空間退回預設 Control 加左右方向鍵與 secondaryFn 旗標")
    func spaceSwitchingFallsBackToDefaultControlArrows() {
        let system = FakeSystemAdapter()
        system.accessibilityTrusted = true
        let core = ActionButtonCore(system: system)

        core.perform(.spaceLeft)
        core.perform(.spaceRight)

        #expect(system.postedKeyChords == [
            KeyChord(keyCode: 123, modifiers: [.control, .secondaryFn]),
            KeyChord(keyCode: 124, modifiers: [.control, .secondaryFn]),
        ])
    }

    @Test("未授予輔助使用權限時，免權限手勢仍運作而需權限鍵盤事件靜默忽略")
    func gracefulDegradationWithoutAccessibilityPermission() {
        let system = FakeSystemAdapter()
        system.accessibilityTrusted = false
        system.dockNotificationSucceeds = false
        let core = ActionButtonCore(system: system)

        core.perform(.missionControl)
        core.perform(.apps)
        core.perform(.spaceLeft)
        core.perform(.spaceRight)
        core.perform(.appExpose)

        #expect(system.openedApps == [.missionControl, .apps])
        #expect(system.postedKeyChords.isEmpty)
    }
}
