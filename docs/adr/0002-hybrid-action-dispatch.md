# 混合式動作觸發機制（系統原生通知、應用程式啟動、事件合成與輔助使用 API）

不同類型的動作在 macOS 上採用各自最穩定的原生觸發途徑：指揮中心與應用程式列表透過 `NSWorkspace` 啟動系統內建 App（`Mission Control.app` 與取代 Launchpad 的 `Apps.app`）；App Exposé 與顯示桌面透過動態載入 Dock 系統通知（`CoreDockSendNotification`）並以鍵盤事件作為後備；切換左右桌面空間則讀取系統 `com.apple.symbolichotkeys` 設定後透過 `CGEvent` 送出對應事件；所有視窗排版與控制皆透過 `AXUIElement`（輔助使用 API）與 `NSRunningApplication` 執行。

## Considered Options

- **全部改用 `CGEvent` 模擬鍵盤快捷鍵**：若使用者系統未啟用或修改過指揮中心／App Exposé／顯示桌面的預設快捷鍵會直接失效，且視窗排版無法靠純快捷鍵達成一致的精準幾何計算。
- **透過 AppleScript / `osascript` 操作 System Events**：執行延遲明顯（百毫秒級）、容易觸發額外的 Automation 權限彈窗，且跨 App 選單名稱隨語系變動極不穩定。

## Consequences

- 即使未授予輔助使用權限，指揮中心、應用程式列表等不依賴 `AXUIElement`／`CGEvent` 的系統手勢仍可正常運作（漸進降級）。
- `CoreDockSendNotification` 屬 macOS 私有符號，需以 `dlopen`／`dlsym` 動態解析並提供鍵盤事件後備路徑，避免未來系統更新造成啟動崩潰。
