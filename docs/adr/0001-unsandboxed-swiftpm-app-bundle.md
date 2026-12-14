# 採用非沙盒原生 Swift（SwiftPM 打包 `.app`）

本專案採用純原生 Swift（AppKit／SwiftUI）並以 Swift Package Manager 建置，再透過腳本封裝成非沙盒（Unsandboxed）的標準 `.app` 套件，而不建立 `.xcodeproj` 或啟用 App Sandbox。核心原因為跨應用程式視窗控制與系統手勢仰賴 macOS 輔助使用權限（Accessibility），App Sandbox 會封鎖這些能力；同時開發環境具備 Swift Command Line Tools 但未安裝完整 Xcode IDE，採用 SwiftPM 可維持零 IDE 依賴且極速建置。

## Considered Options

- **Xcode 專案 + Mac App Store（App Sandbox）**：無法合法透過 Accessibility API 操作其他 App 視窗，且需要完整 Xcode IDE。
- **Electron / Tauri**：常駐狀態欄的記憶體占用與封裝體積過大，且呼叫 macOS 原生 Accessibility／AppKit API 仍需額外橋接層。
- **Hammerspoon 腳本**：需依賴外部執行環境，無法作為獨立雙擊啟動的 `.app` 交付。

## Consequences

- 本應用程式無法上架 Mac App Store，僅透過本機建置或直接分發 `.app`／`.dmg` 安裝。
- 使用者首次執行時須在「系統設定 → 隱私權與安全性 → 輔助使用」手動授權本應用程式。
