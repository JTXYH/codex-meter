# AgentMeter

[简体中文](README.md) · [繁體中文](README.zh-Hant.md) · [English](README.en.md) · 日本語 · [한국어](README.ko.md) · [Español](README.es.md)

<img src="Resources/AppIcon.png" alt="AgentMeter のアイコン" width="96">

**Codex** と **Antigravity** の残り枠、デバイスをまたいだ Codex の使用履歴、この Mac のリアルタイム Token 数、ローカルでの Antigravity 活動をまとめて確認できるネイティブ macOS メニューバーアプリです。メニューバーをクリックするとパネルが開きます。

AgentMeter は Codex Meter から発展した独立したプロジェクトであり、OpenAI および Google との提携関係はありません。

[最新版をダウンロード](https://github.com/JTXYH/codex-meter/releases/latest) · [v2.2.0 の変更点](docs/releases/v2.2.0.md) · [すべてのリリース](https://github.com/JTXYH/codex-meter/releases) · [問題を報告](https://github.com/JTXYH/codex-meter/issues)

## スクリーンショット

画像にはデモデータを使用しています。

| Codex パネル | Antigravity パネル |
| --- | --- |
| <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/panel-codex-dark.png"><img src="docs/images/panel-codex.png" alt="Codex パネル"></picture> | <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/panel-antigravity-dark.png"><img src="docs/images/panel-antigravity.png" alt="Antigravity パネル"></picture> |

<picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/settings-dark.png"><img src="docs/images/settings.png" alt="共通の設定画面"></picture>

## 機能

- **マルチ Agent パネルとメニューバー** — 上部の **Codex** または **Antigravity** をクリックしてパネルを切り替えます。名前にポインタを合わせると残量を確認できます。パネルは Dock と重ならないように表示され、外観は自動、ライト、ダークから選べます。メニューバーには片方または両方の残量をバーとパーセントで表示します。Antigravity では Gemini を優先します。アイコンサイズは 12〜22 pt です。残量が 30% を下回るとバーが赤くなり、取得に失敗すると枠が赤くなります。
- **Codex の残量とリセット時刻** — 5 時間枠の残量とリセット時刻を大きく表示し、その下に週間の残量をパーセントで表示します。週間枠しかない場合はその残量を大きく表示します。利用可能、残量わずか、リセット待ちのメッセージは変更できます。予備のクレジットがある場合、どちらかの枠を使い切ると残高と枠の回復時刻が強調されます。
- **Codex 今日の詳細**：本機の Token カウンターを 5 秒ごとに差分読み込みし、入力、出力、キャッシュ入力、折りたたみ可能な「今日のモデル」を表示します。「今日の消費」は Mac の現地午前 0 時からアカウントごとに記録され、割合をクリックするとリセットカード使用前後の消費量を確認できます。
- **Codex クレジット、アカウント履歴、アクティビティ**：「クレジットとリセットカード」に Credits 残高（`1 Credit = US$0.04`）と閲覧専用のリセットカード（利用可能枚数と有効期限）をまとめて表示。「アカウント履歴」では日・週・月・年別のクロスデバイス Token 合計、モデル名、Fast 表示、`credits` の重みに基づく比率を確認できます。「アカウントの活動」は昨日・直近 7 日・今月の概要、120 日間ヒートマップ、連続利用日数、累計 Token、最高日次量、最長の単一タスクを集約します。
- **Antigravity の残量と今日の消費量**：ローカルの `agy` を呼び出して **Gemini**（5 時間・週間の 2 タイル）と **Claude & GPT**（3P コンパクトバー）の残量・リセット時刻を表示します。「今日の消費量」は現地午前 0 時からローカル計測し、**周期ごとに平滑化**して同一周期内の動的回復や周期リセットを処理します。プール行をクリックするとウィンドウ別の周期詳細を展開できます。
- **Antigravity この Mac での活動と最近の会話**：本機の Antigravity デスクトップ版と Antigravity CLI の記録を読み取り専用で集計し、会話数、累計ステップ、キャッシュ容量、デスクトップ／CLI 別の内訳、120 日間ステップヒートマップ、最近の会話 5 件を表示します。
- **上部クロックと共通設定**：上部に任意の太平洋時間（`PT`）ポップオーバー（夏時間自動切替＋現地時刻）と一括「すべて更新」ボタンを配置。設定画面では Agent ごとのカード表示切替とドラッグ／矢印による並べ替え、全体または項目別の文字サイズ、自動更新間隔（1〜1440 分）、起動方法、Antigravity の有効化と `agy` パス指定、言語、本機データ削除を行えます。
- **更新とプライバシー**：リリース版は Sparkle によるアプリ内更新に対応。Codex のメールアドレスは通常非表示で、クリックすると 15 秒間だけ表示され、パネルを閉じるか Agent を切り替えると再び隠れます。

簡体字中国語、繁体字中国語、英語、日本語、韓国語、スペイン語に対応しています。初回起動時はシステムの優先言語に合わせ、該当する言語がない場合は英語を使用します。

## インストールと使い方

macOS 14 Sonoma 以降が必要です。Universal ビルドは Apple Silicon と Intel Mac に対応します。

- **Codex**：先に [Codex デスクトップアプリまたは CLI](https://github.com/openai/codex) をインストールし、ChatGPT アカウントでログインしてください。
- **Antigravity**（任意）：Antigravity CLI（`agy`）をインストールしてログインすると残量を取得できます。不要な場合は「設定 → 一般」でオフにしたり、`agy` のパスを直接指定したりできます。

手順：

1. [GitHub Releases](https://github.com/JTXYH/codex-meter/releases/latest) から ZIP をダウンロードして展開し、`CodexMeter.app`（表示名は **AgentMeter**）を「アプリケーション」に移動します。
2. アプリを起動し、メニューバーのアイコンをクリックします。パネル上部の名前をクリックして Codex と Antigravity を切り替えます。
3. 右上の更新ボタンで有効なすべての Agent を更新します。`PT` をクリックすると太平洋時間と現地時刻を比較できます。左下の歯車で設定を開き、右下の電源ボタンで終了します。
4. 設定で手動起動、ログイン時に起動、Codex と連動する起動を選べます。後ろの 2 つは同時には使えません。Codex 連動にはパッケージ化されたアプリが必要で、macOS の「ログイン項目と機能拡張」でバックグラウンドヘルパーの許可が必要な場合があります。

ビルドスクリプトは標準で ad-hoc 署名を使います。Apple の公証済みであることを意味しません。初回起動がブロックされた場合は、配布元と Release の SHA-256 チェックサムを確認してから、「システム設定 → プライバシーとセキュリティ」の「このまま開く」を使用してください。

リリース版は「情報とアップデート」で更新を確認でき、6 時間ごとの自動確認にも対応します。Sparkle が更新パッケージを検証してからインストールします。開発ビルドでは自動確認を行いません。

## データの出所と集計方法

| データ | 出所と意味 |
| --- | --- |
| Codex アカウント、利用枠、リセット時刻 | 本機 Codex CLI の公式 `app-server`：`account/read`、`account/rateLimits/read`。 |
| Codex Token 履歴、ヒートマップ、概要 | `account/usage/read` のアカウント統計。取得できない日付をローカル履歴で補完しません。 |
| Codex 過去のモデルと比率 | 公式アカウントの `daily-token-usage-breakdown`。同じ応答内で各モデルの `credits` の重みを合計し、全体の重みで割った比率です。Token 比率やドル料金ではありません。重みが不完全な場合はモデル名のみ表示します。 |
| Codex 今日の Token とモデル詳細 | 本機 Codex のセッション・アーカイブログにある当日のカウンターイベント。この Mac のみが対象です。 |
| Codex リセットカードと Credits 残高 | リセットカードは `account/rateLimits/read` の `rateLimitResetCredits`（閲覧専用でリセットは実行しません）。Credits 残高は固定 `1 Credit = US$0.04` で換算表示し、Token ベースの API 料金とは別です。 |
| Antigravity 残量とリセット時刻 | ローカルの `agy usage --json` を実行し、Gemini および Claude & GPT の 5 時間・週間枠を解析します。指定パス、`PATH`、`~/.local/bin/agy`、`/opt/homebrew/bin/agy`、`/usr/local/bin/agy` の順に自動検出します。 |
| Antigravity 今日の消費量 | Mac の現地午前 0 時から `agy` の残量取得値をローカルに記録し、周期ごとの消費量を合算して同一周期内の動的回復を平滑化します。 |
| Antigravity この Mac での活動と最近の会話 | `~/.gemini/antigravity/`（デスクトップ版）と `~/.gemini/antigravity-cli/`（CLI）の `conversation_summaries.db` および `conversations/` キャッシュ容量を読み取り専用で参照します。 |

Codex の今日と過去の Token 統計は **UTC の日付境界**（週は UTC の月曜〜日曜）を共有し、本機の「今日」とアカウントの「昨日」が重複するのを防ぎます。履歴の今日分にも API 応答のみを使い、本機のリアルタイム値は加算しません。Codex・Antigravity の「今日の消費量」および Antigravity の 120 日間ステップヒートマップは Mac の**現地カレンダーと午前 0 時**を基準とし、リセット時刻とカード期限は Mac の現在タイムゾーンで表示します。

API キーや Amazon Bedrock でログインすると、ChatGPT のアカウント情報を一部取得できない場合があります。Codex の残量を取得できた場合はメニューバーとパネルに反映し、アカウント情報や履歴の取得に失敗した場合はパネル下部にその旨を表示します。履歴の取得に失敗したときは、同じアカウントとワークスペースであることを確認できた場合に限り前回の履歴を表示します。残量の取得に失敗したときは前回の値を保持し、初回は再試行ボタンを表示します。

## ローカル保存とプライバシー

設定、本機カウンター、ログ読み取り位置、ローカル残量記録は次の場所に保存されます。

```text
~/Library/Application Support/CodexMeter/meter.sqlite
```

旧版 Codex Meter からアップグレードする場合も、このデータベースと設定をそのまま引き継ぎます。SQLite は WAL とトランザクションを使用します。Codex の完全なアカウントスナップショット、Token 履歴、モデル結果はメモリ内にのみ保持されます。会話本文の保存やアップロードは一切行わず、閉じられた Antigravity SQLite データベースは読み取り専用の不可変モードで開くため、不要な WAL/SHM ファイルも生成しません。

Codex のモデル履歴取得には `$CODEX_HOME/auth.json`（既定値は `~/.codex/auth.json`）の既存 ChatGPT ログイン情報を使用し、アカウントを照合してから `chatgpt.com` にリクエストします。アクセストークンをアプリのデータベースやログに書き込むことはありません。

「設定 → ローカルデータ」から、保存期間を指定してローカル統計（Codex の本機 Token 記録、Codex・Antigravity の日次残量記録）を削除するか、すべて消去できます。元の Codex / Antigravity ログ、アカウント履歴、設定は残ります。削除の境界を保存するため、再起動後に古いイベントが再取り込みされません。

公開 Issue にアクセストークン、`auth.json`、完全なメールアドレス、加工前のアカウント応答を添付しないでください。

## ソースからビルド

Swift 6 ツールチェーン（Xcode 16 以降）が必要です。

```bash
git clone https://github.com/JTXYH/codex-meter.git
cd codex-meter
./scripts/build-app.sh release
```

出力先は `dist/CodexMeter.app`（表示名は **AgentMeter**）です。ビルドのたびにプロジェクトの `dist/` 内の古い成果物を削除します。Codex CLI は手動指定を優先し、自動検出では Codex/ChatGPT デスクトップアプリ内蔵 CLI、一般的なインストール先の順に探します。

```bash
swift run CodexMeter
swift test
```

パッケージ化と署名は[リリースガイド](docs/releasing.md)を参照してください。旧 1.x のコードは [V1.0 ブランチ](https://github.com/JTXYH/codex-meter/tree/V1.0)に保存しています。

## ライセンス

AgentMeter には [MIT + No Capture License (MITNC-1.1)](LICENSE) が適用されます。ソースコードは公開されています。ライセンスの対象外となる個人や組織については、第 2 条をご覧ください。サードパーティの依存ライブラリにはそれぞれのライセンスが適用されます。
