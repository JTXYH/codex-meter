# AgentMeter

[简体中文](README.md) · [繁體中文](README.zh-Hant.md) · English · [日本語](README.ja.md) · [한국어](README.ko.md) · [Español](README.es.md)

<img src="Resources/AppIcon.png" alt="AgentMeter icon" width="96">

A native macOS menu bar app for monitoring **Codex** and **Antigravity** quotas, cross-device Codex usage, live local token counts, and local Antigravity activity. Click the menu bar item to open the panel.

AgentMeter evolved from Codex Meter and is an independent project, unaffiliated with OpenAI or Google.

[Download latest release](https://github.com/JTXYH/codex-meter/releases/latest) · [What's new in v2.2.0](docs/releases/v2.2.0.md) · [All releases](https://github.com/JTXYH/codex-meter/releases) · [Report an issue](https://github.com/JTXYH/codex-meter/issues)

## Screenshots

Screenshots use demo data.

| Codex panel | Antigravity panel |
| --- | --- |
| <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/panel-codex-dark.png"><img src="docs/images/panel-codex.png" alt="Codex panel"></picture> | <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/panel-antigravity-dark.png"><img src="docs/images/panel-antigravity.png" alt="Antigravity panel"></picture> |

<picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/settings-dark.png"><img src="docs/images/settings.png" alt="Unified settings center"></picture>

## Features

- **Multi-agent panel and menu bar** — Click **Codex** or **Antigravity** in the header to switch panels, or hover over either name to preview its quota. The panel stays clear of the Dock and supports system, light and dark appearances. The menu bar can show progress bars and percentages for one or both agents, with Gemini first for Antigravity. Adjust the icon size from 12 to 22 pt. A red fill means less than 30% remains. A red outline indicates a failed reading.
- **Codex quota and reset times** — The main percentage shows how much of your five-hour quota remains, with the weekly percentage below. If only the weekly quota is available, it takes the main spot. You can customize the status messages for available, low and exhausted quota. The card lists any reserve credits. When you reach either limit, it highlights the available balance and the time your subscription quota resets.
- **Codex today’s details:** reads local token counters incrementally every 5 seconds with input, output, cached input, and collapsible *Today’s models*. *Used today* tracks quota from local midnight on your Mac per account; click the percentage to see usage before and after a reset card.
- **Codex credits, history, and activity:** *Credits & reset cards* combines extra Credits (`1 Credit = US$0.04`) with read-only reset cards and per-card expiries. *Account history* covers daily, weekly, monthly, and yearly cross-device token totals with model names, Fast labels, and `credits`-weight shares. *Account activity* combines yesterday, last 7 days, and this month totals, a 120-day heatmap, current streak, lifetime tokens, peak day, and longest single task.
- **Antigravity quota and daily consumption:** runs `agy usage --json` to display **Gemini** (5-hour and weekly tiles) and **Claude & GPT** (3P compact strip) remaining quotas and reset times. *Quota used today* tracks local consumption from midnight and **smooths by cycle** to handle mid-cycle dynamic rebounds and cycle resets; click a pool row to inspect per-window cycle details.
- **Antigravity local activity and recent conversations:** reads Antigravity Desktop and Antigravity CLI records locally (read-only) to show total conversations, total steps, cache size, desktop vs. CLI breakdown, a 120-day steps heatmap, and the 5 most recent conversations.
- **Header clock and unified settings:** optional Pacific Time (`PT`) popover (automatic DST + local time) and one-click *Refresh all*. Configure per-agent card visibility and drag/arrow ordering, global or per-card text sizes, automatic refresh intervals (1–1,440 min), startup behavior, Antigravity toggle and custom `agy` path, language, and local data cleanup.
- **Updates and privacy:** in-app updates via Sparkle; Codex email addresses are masked by default, revealed for 15 seconds on click, and hidden again when closing the panel or switching agents.

The interface supports Simplified Chinese, Traditional Chinese, English, Japanese, Korean, and Spanish. The first launch matches your preferred system language, falling back to English.

## Install and use

Requires macOS 14 Sonoma or later. Universal builds support Apple Silicon and Intel Macs.

- **Codex:** install the [Codex desktop app or CLI](https://github.com/openai/codex) and sign in with a ChatGPT account.
- **Antigravity** (optional): install and sign in to the Antigravity CLI (`agy`) to read quotas, or disable Antigravity / set a custom `agy` path in Settings → General.

Steps:

1. Download the ZIP from [GitHub Releases](https://github.com/JTXYH/codex-meter/releases/latest), extract it, and move `CodexMeter.app` (displayed as **AgentMeter**) to Applications.
2. Open the app and click the menu bar indicator. Click a name in the panel header to switch between Codex and Antigravity.
3. Click the refresh button at the top right to update all enabled agents, or click `PT` to compare Pacific and local time. The gear at the bottom left opens Settings. The power button at the bottom right quits the app.
4. Choose manual startup, launch at login, or follow Codex in settings. The last two options are mutually exclusive. Following Codex requires the packaged app and may require allowing its background helper in macOS Login Items & Extensions.

The build script uses ad-hoc signing by default; this does not imply Apple notarization. If macOS blocks the first launch, verify the release source and SHA-256 checksum before using Open Anyway in System Settings → Privacy & Security.

Release builds offer Check for Updates under About & Updates and check automatically every 6 hours. Sparkle verifies update packages before installation. Development builds do not check automatically.

## Data sources

| Data | Source and meaning |
| --- | --- |
| Codex account, limits, reset times | Local Codex CLI’s official `app-server`: `account/read` and `account/rateLimits/read`. |
| Codex historical tokens, heatmap, summary | Account statistics from `account/usage/read`. Missing dates stay missing; local history does not fill gaps. |
| Codex historical models and shares | Official `daily-token-usage-breakdown` endpoint. Each share is the model’s summed `credits` weights divided by all weights in the same response—not a token share or dollar cost. Missing weights leave model names visible without shares. |
| Codex today’s tokens and model details | Today’s counter events in local Codex session and archive logs, covering this Mac only. |
| Codex reset cards and Credits | Reset cards come from `rateLimitResetCredits` in `account/rateLimits/read` (read-only; the app does not redeem cards). Credits use a fixed `1 Credit = US$0.04` display conversion and are separate from token-based API costs. |
| Antigravity quotas and reset times | Runs `agy usage --json` locally to parse 5-hour and weekly buckets for Gemini and Claude & GPT pools. Locates `agy` via custom path, `PATH`, `~/.local/bin/agy`, `/opt/homebrew/bin/agy`, and `/usr/local/bin/agy`. |
| Antigravity quota used today | Locally recorded `agy` quota readings since Mac local midnight, summed across cycles with dynamic rebound smoothing. |
| Antigravity local activity and recent conversations | Read-only reads of `conversation_summaries.db` and `conversations/` cache sizes under `~/.gemini/antigravity/` (desktop) and `~/.gemini/antigravity-cli/` (CLI). |

Codex today’s token counts and account token history share **UTC day boundaries** (weeks run Monday through Sunday in UTC) to avoid overlapping local “today” with account “yesterday.” Historical totals use only the account response and never add local live counts. Codex and Antigravity *Quota used today* and the Antigravity 120-day steps heatmap use your Mac’s **local calendar and midnight**. Reset and expiry times use your Mac’s current time zone.

Some ChatGPT account data may be unavailable when you sign in with an API key or Amazon Bedrock. The menu bar and panel show the latest quota whenever Codex returns a valid reading. The footer flags missing account details or history. If a history request fails, the previous history stays visible only when AgentMeter can confirm the same account and workspace. If the quota request fails, the app keeps the last reading or offers a retry on first load.

## Local storage and privacy

Settings, local counters, log read positions, and local quota readings are stored in:

```text
~/Library/Application Support/CodexMeter/meter.sqlite
```

Upgrades from earlier Codex Meter builds keep this database path and existing preferences automatically. SQLite uses WAL and transactions. Full Codex account snapshots, token history, and model results stay in memory only. The app extracts usage counters and conversation metadata without storing or uploading conversation text, and opens closed Antigravity WAL databases in read-only immutable mode so no extra sidecar files are created.

Codex model-history requests use the existing ChatGPT sign-in from `$CODEX_HOME/auth.json` (default: `~/.codex/auth.json`). After verifying the account identity, requests go to `chatgpt.com`. Access tokens are never written to the app database or logs.

Settings → Local Data can remove saved local statistics (Codex local token records, Codex daily quota readings, and Antigravity quota readings) by age or clear them all, while preserving original Codex and Antigravity logs, account history, and settings. The cleanup boundary persists so old events are not re-imported after a restart.

Do not attach access tokens, `auth.json`, full email addresses, or raw account responses to public issues.

## Build from source

Requires a Swift 6 toolchain (Xcode 16 or later).

```bash
git clone https://github.com/JTXYH/codex-meter.git
cd codex-meter
./scripts/build-app.sh release
```

The app is written to `dist/CodexMeter.app` (displayed as **AgentMeter**). Each build clears old products from the project’s `dist/` first. A manually selected Codex CLI takes priority; automatic discovery prefers the CLI bundled with the Codex/ChatGPT desktop app, then checks common installation paths.

```bash
swift run CodexMeter
swift test
```

See the [release guide](docs/releasing.md) for packaging and signing. Earlier 1.x releases are preserved on the [V1.0 branch](https://github.com/JTXYH/codex-meter/tree/V1.0).

## License

AgentMeter is licensed under the [MIT + No Capture License (MITNC-1.1)](LICENSE). The source code is public. Section 2 defines which parties are excluded from the license. Third-party dependencies retain their respective licenses.
