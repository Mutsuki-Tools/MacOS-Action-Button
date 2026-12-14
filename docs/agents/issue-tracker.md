# 問題追蹤工具：本地 Markdown

本專案的問題與規格皆以 Markdown 檔案形式存放在 `.scratch/` 目錄下。

## 檔案慣例

- 每個功能各自一個目錄：`.scratch/<feature-slug>/`
- 功能規格檔案為：`.scratch/<feature-slug>/spec.md`
- 實作票證採「一票一檔」，路徑為 `.scratch/<feature-slug>/issues/<NN>-<slug>.md`，編號從 `01` 開始，切勿合併成單一票證檔案
- 分流狀態記錄在每份票證檔案頂端的 `Status:` 行（角色標籤字串請見 `triage-labels.md`）
- 留言與討論紀錄附加於檔案底部的 `## Comments` 標題之下

## 當技能指示「發布到問題追蹤工具（publish to the issue tracker）」時

在 `.scratch/<feature-slug>/` 下建立新檔案（若目錄不存在則一併建立）。

## 當技能指示「讀取相關票證（fetch the relevant ticket）」時

直接讀取參照路徑的檔案。使用者通常會直接提供檔案路徑或票證編號。

## 領航作業（Wayfinding operations）

供 `/wayfinder` 使用。**地圖（map）** 是一份檔案，並對應每張票證一份**子檔案（child）**。

- **地圖（Map）**：`.scratch/<effort>/map.md`（包含 Notes / Decisions so far / Fog 主體）。
- **子票證（Child ticket）**：`.scratch/<effort>/issues/NN-<slug>.md`，從 `01` 開始編號，內文寫明待解問題。以 `Type:` 行記錄票證類型（`research` / `prototype` / `grilling` / `task`）；以 `Status:` 行記錄狀態（`claimed` / `resolved`）。
- **相依阻擋（Blocking）**：於頂端加入 `Blocked by: NN, NN`。當所列出的所有檔案狀態皆為 `resolved` 時，該票證即解除阻擋。
- **可執行前緣（Frontier）**：掃描 `.scratch/<effort>/issues/` 中處於開啟、未受阻擋且未被認領的檔案；以編號最小者優先。
- **認領（Claim）**：開始作業前先將狀態設為 `Status: claimed` 並存檔。
- **解決（Resolve）**：於 `## Answer` 標題下補上結論，將狀態設為 `Status: resolved`，並在 `map.md` 的 `## Decisions so far` 標題下新增摘要與連結指標。
