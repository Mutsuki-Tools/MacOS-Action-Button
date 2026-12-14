import Testing
import ActionButtonCore

@Suite("票證 05：偏好設定持久化、分組隱藏過濾與開機啟動")
struct PreferencesTests {
    @Test("預設全部 15 個動作皆顯示，隱藏單一動作會立即反映並跨實例持久化")
    func hidingActionUpdatesMenuAndPersistsAcrossInstances() {
        let system = FakeSystemAdapter()
        let core = ActionButtonCore(system: system)

        let initialCount = core.buildMenuModel().sections.flatMap(\.items).count
        #expect(initialCount == 15)
        #expect(core.isActionVisible(.apps) == true)

        core.setActionVisible(.apps, visible: false)
        #expect(core.isActionVisible(.apps) == false)
        #expect(!core.buildMenuModel().sections.flatMap(\.items).map(\.id).contains(.apps))

        // 模擬應用程式重啟後重新載入偏好設定
        let reloadedCore = ActionButtonCore(system: system)
        #expect(reloadedCore.isActionVisible(.apps) == false)
        #expect(reloadedCore.buildMenuModel().sections.flatMap(\.items).count == 14)

        // 重新開啟後應依原定順序還原
        reloadedCore.setActionVisible(.apps, visible: true)
        let gestureItems = reloadedCore.buildMenuModel().sections
            .first { $0.group == .systemGestures }?
            .items.map(\.id)
        #expect(gestureItems?.last == .apps)
    }

    @Test("當整個選單分組內所有動作皆隱藏時，選單模型自動省略該分組")
    func hidingAllActionsInGroupOmitsSection() {
        let system = FakeSystemAdapter()
        let core = ActionButtonCore(system: system)

        for action in ActionID.allCases where action.group == .windowControls {
            core.setActionVisible(action, visible: false)
        }

        let menu = core.buildMenuModel()
        #expect(menu.sections.map(\.group) == [.systemGestures, .windowTiling])
    }

    @Test("隱藏全部 15 個動作時，選單分組為空")
    func hidingAllActionsLeavesNoSections() {
        let system = FakeSystemAdapter()
        let core = ActionButtonCore(system: system)

        for action in ActionID.allCases {
            core.setActionVisible(action, visible: false)
        }

        #expect(core.buildMenuModel().sections.isEmpty)
    }

    @Test("登入時自動啟動開關與輔助使用權限狀態正確反映系統橋接層")
    func launchAtLoginAndAccessibilityStatusReflectSystemBridge() {
        let system = FakeSystemAdapter()
        system.accessibilityTrusted = true
        system.launchAtLoginEnabled = false
        let core = ActionButtonCore(system: system)

        #expect(core.isAccessibilityTrusted == true)
        #expect(core.isLaunchAtLoginEnabled == false)

        let enabledResult = core.setLaunchAtLogin(true)
        #expect(enabledResult == true)
        #expect(core.isLaunchAtLoginEnabled == true)

        system.launchAtLoginSucceeds = false
        let failedResult = core.setLaunchAtLogin(false)
        #expect(failedResult == false)
        #expect(core.isLaunchAtLoginEnabled == true)

        system.accessibilityTrusted = false
        #expect(core.isAccessibilityTrusted == false)
    }
}
