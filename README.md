# AgentMeter

简体中文 · [繁體中文](README.zh-Hant.md) · [English](README.en.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [Español](README.es.md)

<img src="Resources/AppIcon.png" alt="AgentMeter 图标" width="96">

原生 macOS 菜单栏工具，统一查看 **Codex** 与 **Antigravity** 账号额度、跨设备用量、本机实时 Token 与本地会话活跃度。点击菜单栏即可打开面板。

AgentMeter 由 Codex Meter 升级演进而来，是独立项目，与 OpenAI 及 Google 均无隶属关系。

[下载最新版本](https://github.com/JTXYH/codex-meter/releases/latest) · [v2.2.0 更新说明](docs/releases/v2.2.0.md) · [所有版本](https://github.com/JTXYH/codex-meter/releases) · [反馈问题](https://github.com/JTXYH/codex-meter/issues)

## 界面

截图使用演示数据。

| Codex 面板 | Antigravity 面板 |
| --- | --- |
| <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/panel-codex-dark.png"><img src="docs/images/panel-codex.png" alt="Codex 面板"></picture> | <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/panel-antigravity-dark.png"><img src="docs/images/panel-antigravity.png" alt="Antigravity 面板"></picture> |

<picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/settings-dark.png"><img src="docs/images/settings.png" alt="统一设置中心"></picture>

## 功能

- **多 Agent 面板与菜单栏** — 点击顶栏的 **Codex** 或 **Antigravity** 切换面板，悬停可预览剩余额度。面板自动避开 Dock，支持跟随系统、浅色和深色外观。菜单栏可显示一个或两个 Agent 的进度条和剩余百分比，Antigravity 优先显示 Gemini。图标大小可调至 12–22 pt。红色填充表示余量低于 30%，红色边框表示读取失败。
- **Codex 当前额度与重置时间** — 优先显示 5 小时剩余额度和重置时间，下方列出本周剩余百分比。只有周额度时，主数字显示本周剩余。你可以自定义可用、余量不足和等待恢复的提示。有可用 Credits 时，卡片会列出备用余额。任一额度用尽后，卡片会突出显示余额和订阅额度的恢复时间。
- **Codex 今日明细**：每 5 秒增量读取本机当天的 Token 计数，展示输入、输出、缓存输入及可折叠的「今日模型明细」。「今日消耗」从 Mac 本地零点起按账号记录，点开可查看使用充值卡前后各消耗了多少。
- **Codex 额度资产、账号历史与活跃度**：「额度资产」合并展示 Credits 余额与只读充值卡（官方可用数量与逐张到期时间）；「账号历史」按日、周、月、年查看跨设备与云端任务 Token 总量、所用模型、Fast 标记与 `credits` 权重占比；「账号活跃度」整合昨日/近 7 天/本月概览、120 天热力图、连续使用天数、累计 Token、单日峰值与最长单次任务。
- **Antigravity 额度与今日消耗**：调用本机 `agy` 读取 **Gemini**（5 小时与本周双卡片）及 **Claude & GPT**（3P 紧凑状态条）余量与重置时间。「今日额度消耗」从本地零点起追踪并**按周期平滑**处理同周期内的动态回弹与周期重置，点开池行可展开查看各窗口的周期详情。
- **Antigravity 本机活跃度与最近会话**：以只读方式统计本机 Antigravity 桌面版与 Antigravity CLI 的总会话数、累计步数、缓存占用、来源占比与 120 天步数热力图，并列出最近 5 条会话。
- **顶栏时钟与统一设置**：顶栏提供可选的太平洋时间（`PT`）弹出时钟（自动切换夏令时并对照本地时间）与一键「刷新全部」。设置中心支持按 Agent 独立配置卡片显隐与拖动/箭头排序、整体或分模块字号、自动更新频率（1–1440 分钟）、启动方式、启用/关闭 Antigravity 与指定 `agy` 路径、语言及本机数据清理。
- **更新与隐私**：正式包支持 Sparkle 应用内更新；Codex 邮箱默认脱敏，点击可临时显示 15 秒，关闭面板或切换 Agent 后自动重新隐藏。

界面支持简体中文、繁體中文、English、日本語、한국어 和 Español。首次启动匹配系统首选语言，未匹配时使用英文。

## 安装与使用

需要 macOS 14 Sonoma 或更高版本，支持 Apple Silicon 和 Intel Mac。

- **Codex**：请先安装 [Codex 桌面应用或 CLI](https://github.com/openai/codex)，并使用 ChatGPT 账号登录。
- **Antigravity**（可选）：安装并登录 Antigravity CLI（`agy`）即可读取额度；也可在「设置 → 通用」中关闭 Antigravity 或手动指定 `agy` 路径。

安装与操作步骤：

1. 从 [GitHub Releases](https://github.com/JTXYH/codex-meter/releases/latest) 下载 ZIP，解压并将 `CodexMeter.app`（应用显示名为 **AgentMeter**）拖入“应用程序”。
2. 启动应用，点击菜单栏的进度条打开面板。点击顶栏的名称可在 Codex 和 Antigravity 之间切换。
3. 点击右上角的刷新按钮更新所有已启用的 Agent，点击 `PT` 对照太平洋时间和本地时间。左下角的齿轮打开设置，右下角的电源按钮退出应用。
4. 在设置中选择手动启动、登录后启动或跟随 Codex 启停。后两种方式互斥；跟随启停需要打包后的应用，并可能需要在 macOS“登录项与扩展”中允许后台助手。

构建脚本默认使用 ad-hoc 签名，不代表经过 Apple 公证。若 macOS 阻止首次打开，请先核对下载来源与 Release 中的 SHA-256 校验文件，再通过“系统设置 → 隐私与安全性”中的“仍要打开”处理。

正式包支持在“关于与更新”中检查更新，也会按配置每 6 小时自动检查。更新包由 Sparkle 校验后安装；开发模式不自动检查更新。

## 数据从哪里来

| 内容 | 来源与口径 |
| --- | --- |
| Codex 账号、额度、重置时间 | 本机 Codex CLI 的官方 `app-server` 接口：`account/read`、`account/rateLimits/read`。 |
| Codex 历史 Token、热力图、账号摘要 | `account/usage/read` 返回的账号统计。未返回的日期保持缺失，不用本机记录补齐。 |
| Codex 历史模型与占比 | 官方账号的 `daily-token-usage-breakdown` 接口。占比是同一次请求中各模型 `credits` 权重之和除以总权重，不是 Token 占比或美元费用；权重缺失时只显示模型。 |
| Codex 今日 Token 与模型明细 | 本机 Codex 会话及归档日志中的当天计数事件，只覆盖这台 Mac。 |
| Codex 充值卡与 Credits 余额 | 充值卡取自 `account/rateLimits/read` 的 `rateLimitResetCredits`（仅查看，不执行重置）；Credits 余额按固定 `1 Credit = US$0.04` 换算显示，不是按 Token 计算的 API 费用。 |
| Antigravity 额度与重置时间 | 调用本机 `agy usage --json`，解析 Gemini 与 Claude & GPT 两个池的 5 小时及本周余量。自动依次查找自定义路径、`PATH`、`~/.local/bin/agy`、`/opt/homebrew/bin/agy`、`/usr/local/bin/agy`。 |
| Antigravity 今日额度消耗 | 从 Mac 本地零点起记录每次 `agy` 额度读数，按周期汇总扣减并平滑同周期内的动态回弹。 |
| Antigravity 本机活跃度与最近会话 | 只读扫描 `~/.gemini/antigravity/`（桌面版）与 `~/.gemini/antigravity-cli/`（CLI）下的 `conversation_summaries.db` 及 `conversations/` 缓存大小。 |

Codex 的今日与历史 Token 统计统一使用 **UTC 日界线**，避免把本地“今天”与接口“昨天”重复计入，每周按 UTC 周一至周日计算；历史中的今日数据完全以接口为准，不叠加本机实时数值。Codex 与 Antigravity 的「今日消耗」、Antigravity 的 120 天步数热力图均使用 Mac **本地日历与零点**；额度重置和卡片到期时间按 Mac 当前时区显示。

通过 API Key 或 Amazon Bedrock 登录时，部分 ChatGPT 账号数据可能不可用。只要 Codex 返回了可用额度，菜单栏和面板就会更新余量。面板底部会提示账号信息或历史记录是否缺失。历史查询失败时，只有确认是同一账号和工作区，才会保留上次的历史记录。额度读取失败时会保留上次的读数，首次读取失败可点击重试。

## 本地数据与隐私

设置、本机计数、日志读取位置与本地额度读数保存在：

```text
~/Library/Application Support/CodexMeter/meter.sqlite
```

升级自旧版 Codex Meter 时会直接沿用该数据库路径与偏好设置。SQLite 使用 WAL 和事务。Codex 完整账号快照、历史 Token 统计和模型结果只缓存在内存中；应用仅提取用量计数与会话摘要元数据，不保存或上传会话正文。读取已关闭的 Antigravity SQLite 数据库时使用只读不可变模式，不会产生额外的 WAL/SHM 边车文件。

Codex 历史模型请求使用 `$CODEX_HOME/auth.json`（默认 `~/.codex/auth.json`）中已有的 ChatGPT 登录信息，核对账号后向 `chatgpt.com` 发送请求。访问令牌不写入应用数据库或日志。

“设置 → 本机数据”可按保留天数或全部清理已保存的本机统计（包含 Codex 本机 Token 记录、Codex 与 Antigravity 的每日额度读数），不删除 Codex / Antigravity 原始日志、账号历史或应用设置。清理界限会保存，已清理的旧事件不会因重启再次导入。

请勿在公开 Issue 中附上访问令牌、`auth.json`、完整邮箱或原始账号响应。

## 从源码构建

需要 Swift 6 工具链（Xcode 16 或更高版本）。

```bash
git clone https://github.com/JTXYH/codex-meter.git
cd codex-meter
./scripts/build-app.sh release
```

产物为 `dist/CodexMeter.app`（应用内显示为 **AgentMeter**）。每次构建会先清空项目 `dist/` 内的旧产物。Codex CLI 优先使用用户指定路径，自动查找时优先使用 Codex/ChatGPT 桌面应用内置版本，再查找常见安装位置。

```bash
swift run CodexMeter
swift test
```

发布和签名步骤见 [发布指南](docs/releasing.md)。旧版 1.x 代码保存在 [V1.0 分支](https://github.com/JTXYH/codex-meter/tree/V1.0)。

## 协议

本项目采用 [MIT + No Capture License (MITNC-1.1)](LICENSE)。源码公开，协议第 2 条列明了哪些主体不在授权范围内。第三方依赖遵循各自的许可证。
