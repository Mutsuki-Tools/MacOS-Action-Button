import Testing
import ActionButtonCore

@Suite("票證 03：目標視窗捕獲與多螢幕視窗排版操作")
struct WindowTilingTests {
    @Test("視窗排版分組包含五項動作，且單螢幕停用、多螢幕啟用移至下一個螢幕")
    func tilingSectionItemsAndMultiScreenEnablement() throws {
        let system = FakeSystemAdapter()
        let core = ActionButtonCore(system: system)

        // 單螢幕
        let singleMenu = core.buildMenuModel()
        let singleSection = try #require(singleMenu.sections.first { $0.group == .windowTiling })
        #expect(singleSection.items.map(\.id) == [.maximize, .leftHalf, .rightHalf, .center, .moveToNextScreen])
        #expect(singleSection.items.map(\.title) == ["填滿螢幕", "左半螢幕", "右半螢幕", "置中視窗", "移至下一個螢幕"])
        #expect(singleSection.items.first { $0.id == .moveToNextScreen }?.isEnabled == false)

        // 多螢幕
        system.connectedScreens.append(
            ScreenInfo(
                frame: ScreenRect(x: 1440, y: 0, width: 1920, height: 1080),
                visibleFrame: ScreenRect(x: 1440, y: 0, width: 1920, height: 1055)
            )
        )
        let multiMenu = core.buildMenuModel()
        let multiSection = try #require(multiMenu.sections.first { $0.group == .windowTiling })
        #expect(multiSection.items.first { $0.id == .moveToNextScreen }?.isEnabled == true)
    }

    @Test("單螢幕含選單列與底部 Dock 時，填滿、左半、右半與置中精準對齊可見工作區")
    func singleScreenTilingGeometry() {
        let system = FakeSystemAdapter()
        // 主螢幕 1440x900，上方選單列 25px，底部 Dock 75px → AX 可見工作區為 (0, 25, 1440, 800)
        system.connectedScreens = [
            ScreenInfo(
                frame: ScreenRect(x: 0, y: 0, width: 1440, height: 900),
                visibleFrame: ScreenRect(x: 0, y: 75, width: 1440, height: 800)
            ),
        ]
        system.currentTargetWindow = WindowSnapshot(frame: ScreenRect(x: 100, y: 100, width: 600, height: 400))
        let core = ActionButtonCore(system: system)

        core.perform(.maximize)
        #expect(system.appliedWindowFrames.last == ScreenRect(x: 0, y: 25, width: 1440, height: 800))

        core.perform(.leftHalf)
        #expect(system.appliedWindowFrames.last == ScreenRect(x: 0, y: 25, width: 720, height: 800))

        core.perform(.rightHalf)
        #expect(system.appliedWindowFrames.last == ScreenRect(x: 720, y: 25, width: 720, height: 800))

        core.perform(.center)
        // 75% of 1440x800 = 1080x600，置中於 (0, 25, 1440, 800) → x=180, y=125
        #expect(system.appliedWindowFrames.last == ScreenRect(x: 180, y: 125, width: 1080, height: 600))
    }

    @Test("左側 Dock 配置下，視窗排版正確避開左側 Dock")
    func leftDockVisibleFrameOffset() {
        let system = FakeSystemAdapter()
        // 1440x900，左側 Dock 80px，上方選單列 25px → AX 可見工作區為 (80, 25, 1360, 875)
        system.connectedScreens = [
            ScreenInfo(
                frame: ScreenRect(x: 0, y: 0, width: 1440, height: 900),
                visibleFrame: ScreenRect(x: 80, y: 0, width: 1360, height: 875)
            ),
        ]
        system.currentTargetWindow = WindowSnapshot(frame: ScreenRect(x: 200, y: 100, width: 500, height: 400))
        let core = ActionButtonCore(system: system)

        core.perform(.leftHalf)
        #expect(system.appliedWindowFrames.last == ScreenRect(x: 80, y: 25, width: 680, height: 875))

        core.perform(.rightHalf)
        #expect(system.appliedWindowFrames.last == ScreenRect(x: 760, y: 25, width: 680, height: 875))
    }

    @Test("異質多螢幕（左側副螢幕與上方副螢幕）依最大重疊面積判定目標螢幕")
    func heterogeneousMultiMonitorSelectsTargetScreenByMaxOverlap() {
        let system = FakeSystemAdapter()
        // 主螢幕: 1440x900 (AX: 0, 0, 1440, 900)
        // 左側副螢幕: 1920x1080 頂部對齊主螢幕 → AppKit frame (-1920, -180, 1920, 1080), visible (-1920, -180, 1920, 1055)
        //   AX visible = (-1920, 25, 1920, 1055)
        // 上方副螢幕: 1920x1080 在主螢幕上方 → AppKit frame (-240, 900, 1920, 1080), visible (-240, 900, 1920, 1055)
        //   AX visible = (-240, -1055, 1920, 1055)
        system.connectedScreens = [
            ScreenInfo(
                frame: ScreenRect(x: 0, y: 0, width: 1440, height: 900),
                visibleFrame: ScreenRect(x: 0, y: 75, width: 1440, height: 800)
            ),
            ScreenInfo(
                frame: ScreenRect(x: -1920, y: -180, width: 1920, height: 1080),
                visibleFrame: ScreenRect(x: -1920, y: -180, width: 1920, height: 1055)
            ),
            ScreenInfo(
                frame: ScreenRect(x: -240, y: 900, width: 1920, height: 1080),
                visibleFrame: ScreenRect(x: -240, y: 900, width: 1920, height: 1055)
            ),
        ]
        let core = ActionButtonCore(system: system)

        // 視窗橫跨主螢幕與左側副螢幕，但 80% 在左側副螢幕
        system.currentTargetWindow = WindowSnapshot(frame: ScreenRect(x: -800, y: 100, width: 1000, height: 600))
        core.perform(.maximize)
        #expect(system.appliedWindowFrames.last == ScreenRect(x: -1920, y: 25, width: 1920, height: 1055))

        // 視窗位於上方副螢幕
        system.currentTargetWindow = WindowSnapshot(frame: ScreenRect(x: 0, y: -800, width: 800, height: 500))
        core.perform(.rightHalf)
        #expect(system.appliedWindowFrames.last == ScreenRect(x: 720, y: -1055, width: 960, height: 1055))
    }

    @Test("移至下一個螢幕會循環切換並將超大視窗夾緊於目標螢幕可見工作區內")
    func moveToNextScreenCyclesAndClampsWindow() throws {
        let system = FakeSystemAdapter()
        // 螢幕 0（大）: AX visible (0, 25, 2560, 1415)
        // 螢幕 1（小）: AppKit frame (2560, 0, 1440, 900), visible (2560, 0, 1440, 875)
        //   primaryHeight = 1440 → AX visible = (2560, 1440 - 875 = 565, 1440, 875)
        system.connectedScreens = [
            ScreenInfo(
                frame: ScreenRect(x: 0, y: 0, width: 2560, height: 1440),
                visibleFrame: ScreenRect(x: 0, y: 0, width: 2560, height: 1415)
            ),
            ScreenInfo(
                frame: ScreenRect(x: 2560, y: 0, width: 1440, height: 900),
                visibleFrame: ScreenRect(x: 2560, y: 0, width: 1440, height: 875)
            ),
        ]
        // 視窗比螢幕 1 更大（2000x1200）
        system.currentTargetWindow = WindowSnapshot(frame: ScreenRect(x: 200, y: 100, width: 2000, height: 1200))
        let core = ActionButtonCore(system: system)

        core.perform(.moveToNextScreen)
        let movedToSmall = try #require(system.appliedWindowFrames.last)
        #expect(movedToSmall.width == 1440)
        #expect(movedToSmall.height == 875)
        #expect(movedToSmall.x == 2560)
        #expect(movedToSmall.y == 565)

        // 再次執行循環回螢幕 0
        core.perform(.moveToNextScreen)
        let movedBackToLarge = try #require(system.appliedWindowFrames.last)
        #expect(movedBackToLarge.x >= 0 && movedBackToLarge.maxX <= 2560)
        #expect(movedBackToLarge.y >= 25 && movedBackToLarge.maxY <= 1440)
    }

    @Test("單螢幕、無目標視窗、無權限或不可縮放視窗皆靜默忽略")
    func edgeCasesAreSilentlyIgnored() {
        let system = FakeSystemAdapter()
        let core = ActionButtonCore(system: system)

        // 無目標視窗
        system.currentTargetWindow = nil
        core.perform(.maximize)
        #expect(system.appliedWindowFrames.isEmpty)

        // 無權限
        system.accessibilityTrusted = false
        system.currentTargetWindow = WindowSnapshot(frame: ScreenRect(x: 100, y: 100, width: 500, height: 400))
        core.perform(.leftHalf)
        #expect(system.appliedWindowFrames.isEmpty)

        // 不可縮放視窗
        system.accessibilityTrusted = true
        system.currentTargetWindow = WindowSnapshot(
            frame: ScreenRect(x: 100, y: 100, width: 500, height: 400),
            isMovable: true,
            isResizable: false
        )
        core.perform(.maximize)
        core.perform(.center)
        #expect(system.appliedWindowFrames.isEmpty)

        // 單螢幕執行移至下一個螢幕
        system.currentTargetWindow = WindowSnapshot(frame: ScreenRect(x: 100, y: 100, width: 500, height: 400))
        core.perform(.moveToNextScreen)
        #expect(system.appliedWindowFrames.isEmpty)
    }
}
