import ActionButtonCore
import AppKit
import SwiftUI

/// 偏好設定視窗的觀察狀態模型，橋接 SwiftUI 與核心模組。
@MainActor
final class PreferencesViewModel: ObservableObject {
    @Published var isLaunchAtLogin: Bool
    @Published var isAccessibilityTrusted: Bool
    @Published var launchAtLoginError: String?
    @Published private(set) var visibilityRevision: Int = 0

    private let core: ActionButtonCore

    init(core: ActionButtonCore) {
        self.core = core
        self.isLaunchAtLogin = core.isLaunchAtLoginEnabled
        self.isAccessibilityTrusted = core.isAccessibilityTrusted
    }

    func refreshSystemStatus() {
        isLaunchAtLogin = core.isLaunchAtLoginEnabled
        isAccessibilityTrusted = core.isAccessibilityTrusted
    }

    func updateLaunchAtLogin(_ enabled: Bool) {
        launchAtLoginError = nil
        let succeeded = core.setLaunchAtLogin(enabled)
        isLaunchAtLogin = core.isLaunchAtLoginEnabled
        if !succeeded {
            launchAtLoginError = "無法更新登入項目，請確認已將 MacOSActionButton.app 安裝至應用程式目錄後再試。"
        }
    }

    func isVisible(_ action: ActionID) -> Bool {
        _ = visibilityRevision
        return core.isActionVisible(action)
    }

    func setVisible(_ action: ActionID, _ visible: Bool) {
        core.setActionVisible(action, visible: visible)
        visibilityRevision += 1
    }

    func openAccessibilitySettings() {
        core.openAccessibilitySettings()
    }
}

/// 繁體中文 SwiftUI 偏好設定介面。
struct PreferencesView: View {
    @ObservedObject var viewModel: PreferencesViewModel

    var body: some View {
        Form {
            Section("一般設定") {
                Toggle(
                    "登入時自動啟動",
                    isOn: Binding(
                        get: { viewModel.isLaunchAtLogin },
                        set: { viewModel.updateLaunchAtLogin($0) }
                    )
                )
                if let error = viewModel.launchAtLoginError {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Section("輔助使用權限") {
                HStack {
                    Label(
                        viewModel.isAccessibilityTrusted ? "已授予輔助使用權限" : "尚未授予輔助使用權限",
                        systemImage: viewModel.isAccessibilityTrusted
                            ? "checkmark.circle.fill"
                            : "exclamationmark.triangle.fill"
                    )
                    .foregroundStyle(viewModel.isAccessibilityTrusted ? .green : .orange)
                    Spacer()
                    Button("重新檢查") {
                        viewModel.refreshSystemStatus()
                    }
                    Button("前往系統設定") {
                        viewModel.openAccessibilitySettings()
                    }
                }
            }

            ForEach(MenuGroup.allCases, id: \.rawValue) { group in
                Section("顯示動作：\(group.title)") {
                    ForEach(ActionID.allCases.filter { $0.group == group }, id: \.rawValue) { action in
                        Toggle(
                            isOn: Binding(
                                get: { viewModel.isVisible(action) },
                                set: { viewModel.setVisible(action, $0) }
                            )
                        ) {
                            Label(action.title, systemImage: action.symbolName)
                        }
                    }
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 460, height: 560)
        .onAppear {
            viewModel.refreshSystemStatus()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            viewModel.refreshSystemStatus()
        }
    }
}
