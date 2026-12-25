# AgentMeter

[简体中文](README.md) · 繁體中文 · [English](README.en.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [Español](README.es.md)

<img src="Resources/AppIcon.png" alt="AgentMeter 圖示" width="96">

原生 macOS 選單列工具，統一查看 **Codex** 與 **Antigravity** 帳號額度、跨裝置用量、本機即時 Token 與本機對話活躍度。點選選單列項目即可開啟面板。

AgentMeter 由 Codex Meter 升級演進而來，是獨立專案，與 OpenAI 及 Google 均無隸屬關係。

[下載最新版本](https://github.com/JTXYH/codex-meter/releases/latest) · [v2.2.0 更新說明](docs/releases/v2.2.0.md) · [所有版本](https://github.com/JTXYH/codex-meter/releases) · [回報問題](https://github.com/JTXYH/codex-meter/issues)

## 畫面

截圖使用示範資料。

| Codex 面板 | Antigravity 面板 |
| --- | --- |
| <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/panel-codex-dark.png"><img src="docs/images/panel-codex.png" alt="Codex 面板"></picture> | <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/panel-antigravity-dark.png"><img src="docs/images/panel-antigravity.png" alt="Antigravity 面板"></picture> |

<picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/settings-dark.png"><img src="docs/images/settings.png" alt="統一設定中心"></picture>

## 功能

- **多 Agent 面板與選單列** — 點選頂端的 **Codex** 或 **Antigravity** 切換面板，將游標移到名稱上可預覽剩餘額度。面板自動避開 Dock，支援跟隨系統、淺色與深色外觀。選單列可顯示一個或兩個 Agent 的進度條與剩餘百分比，Antigravity 優先顯示 Gemini。圖示大小可調為 12–22 pt。紅色填滿表示餘量低於 30%，紅色外框表示讀取失敗。
- **Codex 目前額度與重設時間** — 優先顯示 5 小時剩餘額度與重設時間，下方列出本週剩餘百分比。只有每週額度時，主要數字會顯示本週剩餘。可自訂可用、餘量不足與等待恢復的提示。有可用的 Credits 時，卡片會列出備用餘額。任一額度用盡後，卡片會醒目顯示餘額及訂閱額度的恢復時間。
- **Codex 今日明細**：每 5 秒增量讀取本機當天的 Token 計數，顯示輸入、輸出、快取輸入及可折疊的「今日模型明細」。「今日消耗」從 Mac 本地零點起依帳號記錄，點開可查看使用充值卡前後各消耗多少。
- **Codex 額度資產、帳號歷史與活躍度**：「額度資產」合併顯示 Credits 餘額與唯讀充值卡（官方可用數量與每張到期時間）；「帳號歷史」依日、週、月、年查看跨裝置與雲端任務 Token 總量、使用模型、Fast 標記與 `credits` 權重比例；「帳號活動」整合昨日／近 7 天／本月概覽、120 天熱圖、連續使用天數、累計 Token、單日峰值與最長單次任務。
- **Antigravity 額度與今日消耗**：呼叫本機 `agy` 讀取 **Gemini**（5 小時與本週雙卡片）及 **Claude & GPT**（3P 精簡狀態列）餘量與重設時間。「今日額度消耗」自本地午夜起追蹤，並**依週期平滑**處理同週期內的動態回升與週期重設，點選各池列即可展開查看每個視窗的週期明細。
- **Antigravity 本機活躍度與最近對話**：以唯讀方式統計本機 Antigravity 桌面版與 Antigravity CLI 的總對話數、累計步數、快取容量、來源比例與 120 天步數熱圖，並列出最近 5 筆對話紀錄。
- **頂欄時鐘與統一設定**：頂欄提供可選的太平洋時間（`PT`）彈出時鐘（自動切換夏令時間並對照本地時間）與一鍵「重新整理全部」。設定中心支援依 Agent 獨立調整卡片顯示與拖曳／箭頭排序、整體或分模組字級、自動更新頻率（1–1440 分鐘）、啟動方式、啟用／停用 Antigravity 與指定 `agy` 路徑、語言及本機資料清理。
- **更新與隱私**：正式版透過 Sparkle 在 App 內更新；Codex 電子郵件預設遮蔽，點選可暫時顯示 15 秒，關閉面板或切換 Agent 後自動重新隱藏。

介面支援簡體中文、繁體中文、English、日本語、한국어 與 Español。首次啟動會比對系統偏好語言，無相符項目時使用英文。

## 安裝與使用

需要 macOS 14 Sonoma 或更新版本，支援 Apple Silicon 與 Intel Mac。

- **Codex**：請先安裝 [Codex 桌面 App 或 CLI](https://github.com/openai/codex)，並以 ChatGPT 帳號登入。
- **Antigravity**（選用）：安裝並登入 Antigravity CLI（`agy`）即可讀取額度；亦可在「設定 → 通用」關閉 Antigravity 或手動指定 `agy` 路徑。

安裝與操作步驟：

1. 從 [GitHub Releases](https://github.com/JTXYH/codex-meter/releases/latest) 下載 ZIP，解壓縮後將 `CodexMeter.app`（App 顯示名稱為 **AgentMeter**）拖入「應用程式」。
2. 啟動 App，點選選單列的進度條開啟面板。點選頂端的名稱即可在 Codex 與 Antigravity 之間切換。
3. 點選右上角的重新整理按鈕更新所有已啟用的 Agent，點選 `PT` 對照太平洋時間與本地時間。左下角的齒輪可開啟設定，右下角的電源按鈕可結束 App。
4. 在設定中選擇手動啟動、登入後啟動或跟隨 Codex 啟停。後兩種方式不能同時開啟；跟隨啟停需要封裝後的 App，並可能需要在 macOS「登入項目與延伸功能」允許背景輔助程式。

建置腳本預設採用 ad-hoc 簽章，不代表經過 Apple 公證。若 macOS 阻止首次開啟，請先確認下載來源與 Release 的 SHA-256 校驗檔，再透過「系統設定 → 隱私權與安全性」中的「強制打開」處理。

正式版本可在「關於與更新」檢查更新，也會每 6 小時自動檢查。更新套件通過 Sparkle 驗證後才安裝；開發模式不會自動檢查更新。

## 資料來源

| 內容 | 來源與計算方式 |
| --- | --- |
| Codex 帳號、額度、重設時間 | 本機 Codex CLI 的官方 `app-server` 介面：`account/read`、`account/rateLimits/read`。 |
| Codex 歷史 Token、熱圖、帳號摘要 | `account/usage/read` 傳回的帳號統計。未傳回的日期保留為缺漏，不以本機紀錄補齊。 |
| Codex 歷史模型與比例 | 官方帳號的 `daily-token-usage-breakdown` 介面。比例為同一次回應中各模型 `credits` 權重總和除以全部權重，並非 Token 比例或美元費用；權重缺漏時只顯示模型。 |
| Codex 今日 Token 與模型明細 | 本機 Codex 工作階段與封存日誌中的當天計數事件，僅涵蓋這台 Mac。 |
| Codex 充值卡與 Credits 餘額 | 充值卡取自 `account/rateLimits/read` 的 `rateLimitResetCredits`（僅供查看，不會重設額度）；Credits 餘額以固定 `1 Credit = US$0.04` 換算顯示，並非依 Token 計算的 API 費用。 |
| Antigravity 額度與重設時間 | 呼叫本機 `agy usage --json`，解析 Gemini 與 Claude & GPT 兩池的 5 小時及本週餘量。自動依序尋找自訂路徑、`PATH`、`~/.local/bin/agy`、`/opt/homebrew/bin/agy`、`/usr/local/bin/agy`。 |
| Antigravity 今日額度消耗 | 自 Mac 本地午夜起記錄每次 `agy` 額度讀數，依週期彙整消耗並平滑同週期內的動態回升。 |
| Antigravity 本機活躍度與最近對話 | 唯讀掃描 `~/.gemini/antigravity/`（桌面版）與 `~/.gemini/antigravity-cli/`（CLI）下的 `conversation_summaries.db` 與 `conversations/` 快取大小。 |

Codex 的今日與歷史 Token 統計統一使用 **UTC 日期邊界**，避免本地「今天」與介面「昨天」重複計入，每週以 UTC 週一至週日計算；歷史中的今日資料完全以介面回應為準，不加入本機即時計數。Codex 與 Antigravity 的「今日消耗」、Antigravity 的 120 天步數熱圖皆採用 Mac **本地日曆與午夜**；額度重設與卡片到期時間則依 Mac 目前時區顯示。

透過 API Key 或 Amazon Bedrock 登入時，部分 ChatGPT 帳號資料可能無法取得。只要 Codex 傳回可用額度，選單列和面板就會更新餘量。面板底部會提示帳號資訊或歷史紀錄是否缺漏。歷史查詢失敗時，只有確認為同一帳號及工作區，才會保留上次的歷史紀錄。讀取額度失敗時會保留上次的讀數，首次讀取失敗可點選重試。

## 本機資料與隱私

設定、本機計數、日誌讀取位置與本機額度讀數保存在：

```text
~/Library/Application Support/CodexMeter/meter.sqlite
```

從舊版 Codex Meter 升級時會直接沿用此資料庫路徑與偏好設定。SQLite 使用 WAL 與交易。Codex 完整帳號快照、歷史 Token 統計與模型結果僅快取於記憶體；App 僅擷取用量計數與對話摘要中繼資料，不保存或上傳對話正文。讀取已關閉的 Antigravity SQLite 資料庫時會採用唯讀不可變模式，不會產生額外的 WAL/SHM 附檔。

Codex 模型歷史請求使用 `$CODEX_HOME/auth.json`（預設 `~/.codex/auth.json`）中既有的 ChatGPT 登入資訊，核對帳號後向 `chatgpt.com` 發送請求。存取權杖不會寫入 App 資料庫或日誌。

「設定 → 本機資料」可依保留天數或全部清除已儲存的本機統計（包含 Codex 本機 Token 紀錄、Codex 與 Antigravity 的每日額度讀數），不刪除 Codex / Antigravity 原始日誌、帳號歷史或設定。清理邊界會保留，已清除的舊事件不會在重新啟動後再次匯入。

請勿在公開 Issue 中附上存取權杖、`auth.json`、完整電子郵件地址或原始帳號回應。

## 從原始碼建置

需要 Swift 6 工具鏈（Xcode 16 或更新版本）。

```bash
git clone https://github.com/JTXYH/codex-meter.git
cd codex-meter
./scripts/build-app.sh release
```

產物位於 `dist/CodexMeter.app`（App 內顯示為 **AgentMeter**）。每次建置會先清空專案 `dist/` 內的舊產物。Codex CLI 優先使用手動指定的路徑；自動搜尋時優先使用 Codex/ChatGPT 桌面 App 內建版本，再搜尋常見安裝位置。

```bash
swift run CodexMeter
swift test
```

封裝與簽章步驟請參考[發布指南](docs/releasing.md)。舊版 1.x 程式碼保存在 [V1.0 分支](https://github.com/JTXYH/codex-meter/tree/V1.0)。

## 授權

本專案採用 [MIT + No Capture License (MITNC-1.1)](LICENSE)。原始碼公開，授權條款第 2 條列明了哪些對象不在授權範圍內。第三方相依套件遵循各自的授權條款。
