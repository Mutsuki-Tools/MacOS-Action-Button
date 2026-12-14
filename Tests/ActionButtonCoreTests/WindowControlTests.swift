import Testing
import ActionButtonCore

@Suite("票證 04：視窗控制動作（全螢幕、最小化、隱藏、關閉）")
struct WindowControlTests {
    @Test("視窗控制分組依序呈現四項動作與繁體中文名稱")
    func windowControlsSectionHasAllFourActions() throws {
        let system = FakeSystemAdapter()
        let core = ActionButtonCore(system: system)

        let menu = core.buildMenuModel()
        let controlSection = try #require(menu.sections.first { $0.group == .windowControls })

        #expect(controlSection.title == "視窗控制")
        #expect(controlSection.items.map(\.id) == [.toggleFullScreen, .minimize, .hideApp, .closeWindow])
        #expect(controlSection.items.map(\.title) == ["切換全螢幕", "最小化視窗", "隱藏目前 App", "關閉視窗"])
    }

    @Test("具備權限與目標視窗時，正確派發全螢幕、最小化、關閉視窗與隱藏目前 App")
    func windowControlsDispatchCorrectly() {
        let system = FakeSystemAdapter()
        system.accessibilityTrusted = true
        system.currentTargetWindow = WindowSnapshot(frame: ScreenRect(x: 100, y: 100, width: 800, height: 600))
        let core = ActionButtonCore(system: system)

        core.perform(.toggleFullScreen)
        core.perform(.minimize)
        core.perform(.closeWindow)
        core.perform(.hideApp)

        #expect(system.performedWindowControls == [.toggleFullScreen, .minimize, .close])
        #expect(system.hideTargetApplicationCount == 1)
    }

    @Test("缺少輔助使用權限或無目標視窗時，視窗控制動作靜默忽略")
    func windowControlsSilentlyIgnoreWhenUntrustedOrMissingWindow() {
        let system = FakeSystemAdapter()
        let core = ActionButtonCore(system: system)

        // 未授權
        system.accessibilityTrusted = false
        system.currentTargetWindow = WindowSnapshot(frame: ScreenRect(x: 100, y: 100, width: 800, height: 600))
        core.perform(.toggleFullScreen)
        core.perform(.minimize)
        core.perform(.closeWindow)
        #expect(system.performedWindowControls.isEmpty)

        // 已授權但無目標視窗
        system.accessibilityTrusted = true
        system.currentTargetWindow = nil
        core.perform(.toggleFullScreen)
        core.perform(.minimize)
        core.perform(.closeWindow)
        #expect(system.performedWindowControls.isEmpty)

        // 隱藏目前 App 不依賴特定目標視窗，仍可對前景 App 執行
        core.perform(.hideApp)
        #expect(system.hideTargetApplicationCount == 1)
    }
}
