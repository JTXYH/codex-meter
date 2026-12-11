# AgentMeter

[简体中文](README.md) · [繁體中文](README.zh-Hant.md) · English · [日本語](README.ja.md) · [한국어](README.ko.md) · [Español](README.es.md)

<img src="Resources/AppIcon.png" alt="AgentMeter icon" width="96">

A native macOS menu bar app for monitoring **Codex** and **Antigravity** quotas, cross-device Codex usage, live local token counts, and local Antigravity activity. Click the menu bar item to open the panel.

AgentMeter evolved from Codex Meter and is an independent open-source project, unaffiliated with OpenAI or Google.

[Download latest release](https://github.com/JTXYH/codex-meter/releases/latest) · [All releases](https://github.com/JTXYH/codex-meter/releases) · [Report an issue](https://github.com/JTXYH/codex-meter/issues)

## Screenshots

Screenshots use demo data.

| Codex panel | Antigravity panel |
| --- | --- |
| ![Codex panel](docs/images/panel-codex.png) | ![Antigravity panel](docs/images/panel-antigravity.png) |

![Unified settings center](docs/images/settings.png)

## Features

- **Multi-agent panel and menu bar:** switch between **Codex** (emerald) and **Antigravity** (cobalt) from the top Agent Dock. The header wash, active card border, progress bars, and settings center follow the active agent, with system, light, and dark appearance support. The menu bar displays horizontal progress capsules and remaining percentages for **Codex only**, **Antigravity only**, or **Codex + AGY (Gemini first)**, with adjustable icon size (12–22 pt) and red alerts below 30% or on error.
- **Codex quota and reset times:** shows the remaining 5-hour allowance and reset time, falling back to the weekly window when needed, along with a weekly remaining strip. Customize the available, low-quota, and waiting-for-reset status messages. The card lists available credits in reserve. If you reach either quota limit and still have credits, it highlights your balance and shows when your subscription quota resets.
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
2. Open the app, click the menu bar capsules to open the panel, and switch between Codex and Antigravity using the top Agent Dock.
3. Use the top-right button to refresh all enabled agents, the `PT` pill to check Pacific and local time, the bottom-left gear for settings, and the bottom-right power button to quit.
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

API key or Amazon Bedrock sign-ins may not expose ChatGPT account limits, model history, or reset cards. Account responses may arrive late or omit fields. Failed refreshes retain the last successful data; an initial failure offers a retry.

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

[MIT License](LICENSE)
