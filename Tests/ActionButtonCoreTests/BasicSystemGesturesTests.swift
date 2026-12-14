import Testing
import ActionButtonCore

@Suite("票證 01：基礎系統手勢與選單模型")
struct BasicSystemGesturesTests {
    @Test("執行指揮中心動作會開啟系統指揮中心應用程式")
    func performMissionControlOpensSystemApp() {
        let system = FakeSystemAdapter()
        let core = ActionButtonCore(system: system)

        core.perform(.missionControl)

        #expect(system.openedApps == [.missionControl])
    }

    @Test("執行應用程式列表動作會開啟系統應用程式列表")
    func performAppsOpensSystemApp() {
        let system = FakeSystemAdapter()
        let core = ActionButtonCore(system: system)

        core.perform(.apps)

        #expect(system.openedApps == [.apps])
    }
}
