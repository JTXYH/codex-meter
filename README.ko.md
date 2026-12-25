# AgentMeter

[简体中文](README.md) · [繁體中文](README.zh-Hant.md) · [English](README.en.md) · [日本語](README.ja.md) · 한국어 · [Español](README.es.md)

<img src="Resources/AppIcon.png" alt="AgentMeter 아이콘" width="96">

**Codex**와 **Antigravity**의 남은 할당량, 기기 간 Codex 사용 기록, 이 Mac의 실시간 Token 수, 로컬 Antigravity 활동을 한곳에서 확인하는 네이티브 macOS 메뉴 막대 앱입니다. 메뉴 막대 항목을 클릭하면 패널이 열립니다.

AgentMeter는 Codex Meter에서 발전한 독립 프로젝트이며 OpenAI 및 Google과 제휴하지 않았습니다.

[최신 버전 다운로드](https://github.com/JTXYH/codex-meter/releases/latest) · [v2.2.0 변경 사항](docs/releases/v2.2.0.md) · [모든 릴리스](https://github.com/JTXYH/codex-meter/releases) · [문제 신고](https://github.com/JTXYH/codex-meter/issues)

## 화면

스크린샷에는 데모 데이터를 사용했습니다.

| Codex 패널 | Antigravity 패널 |
| --- | --- |
| <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/panel-codex-dark.png"><img src="docs/images/panel-codex.png" alt="Codex 패널"></picture> | <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/panel-antigravity-dark.png"><img src="docs/images/panel-antigravity.png" alt="Antigravity 패널"></picture> |

<picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/settings-dark.png"><img src="docs/images/settings.png" alt="통합 설정 화면"></picture>

## 기능

- **멀티 Agent 패널과 메뉴 막대** — 상단의 **Codex** 또는 **Antigravity**를 클릭하면 패널이 바뀌고, 이름에 포인터를 올리면 잔여량이 표시됩니다. 패널은 Dock을 가리지 않도록 배치되며 시스템 설정, 라이트 모드, 다크 모드를 지원합니다. 메뉴 막대에는 한 Agent 또는 두 Agent의 잔여량을 막대와 백분율로 표시합니다. Antigravity는 Gemini를 우선 표시합니다. 아이콘 크기는 12~22pt로 조절할 수 있습니다. 잔여량이 30% 미만이면 막대가 빨간색으로 바뀌고, 조회에 실패하면 빨간색 테두리가 나타납니다.
- **Codex 할당량과 초기화 시간** — 5시간 잔여량과 초기화 시간을 먼저 표시하고 아래에 주간 잔여 비율을 표시합니다. 주간 한도만 제공되면 주간 잔여량을 크게 표시합니다. 사용 가능, 잔여량 부족, 초기화 대기 문구를 직접 설정할 수 있습니다. 사용 가능한 크레딧이 있으면 예비 잔액을 표시하고 둘 중 한 한도를 소진하면 잔액과 구독 한도가 회복되는 시간을 강조합니다.
- **Codex 오늘의 상세 정보:** 로컬 Token 카운터를 5초마다 증분으로 읽어 입력, 출력, 캐시 입력, 접고 펼칠 수 있는 ‘오늘의 모델’을 보여 줍니다. ‘오늘 사용량’은 Mac 현지 자정부터 계정별로 기록되며 백분율을 클릭하면 초기화 카드 사용 전후의 사용량을 확인할 수 있습니다.
- **Codex 크레딧, 계정 기록, 활동:** ‘크레딧과 초기화 카드’에서 Credits 잔액(`1 Credit = US$0.04`)과 조회 전용 초기화 카드(사용 가능 수량 및 만료 시각)를 함께 보여 줍니다. ‘계정 기록’은 일·주·월·연간 크로스 디바이스 Token 합계, 모델명, Fast 표시, `credits` 가중치 비율을 제공합니다. ‘계정 활동’은 어제·최근 7일·이번 달 요약, 120일 히트맵, 연속 사용 일수, 누적 Token, 일일 최고치, 최장 단일 작업을 통합 표시합니다.
- **Antigravity 할당량과 오늘 소비량:** 로컬 `agy`를 호출해 **Gemini**(5시간·주간 듀얼 카드)와 **Claude & GPT**(3P 요약 바)의 남은 한도와 초기화 시간을 표시합니다. ‘오늘 사용한 할당량’은 현지 자정부터 추적하며 **주기별 보정**으로 같은 주기 내 동적 반등과 주기 초기화를 처리합니다. 각 풀 행을 클릭하면 창별 주기 상세 내역을 펼칠 수 있습니다.
- **Antigravity 로컬 활동과 최근 대화:** 이 Mac의 Antigravity 데스크톱과 Antigravity CLI 기록을 읽기 전용으로 스캔해 총 대화 수, 누적 단계, 캐시 용량, 데스크톱/CLI 비중, 120일 단계 히트맵, 최근 대화 5건을 보여 줍니다.
- **상단 시계와 통합 설정:** 상단에 선택형 태평양 시간(`PT`) 팝오버(서머타임 자동 적용 + 현지 시간)와 ‘모두 새로 고침’ 버튼을 제공합니다. 설정 화면에서는 Agent별 카드 표시 여부 및 드래그/화살표 정렬, 전체 또는 카드별 글자 크기, 자동 새로 고침 간격(1–1440분), 시작 방식, Antigravity 활성화 및 `agy` 경로 지정, 언어, 로컬 데이터 정리를 관리할 수 있습니다.
- **업데이트와 개인정보:** 릴리스 빌드는 Sparkle을 통한 앱 내 업데이트를 지원합니다. Codex 이메일은 기본적으로 가려지며 클릭하면 15초 동안만 표시되고, 패널을 닫거나 Agent를 전환하면 다시 숨겨집니다.

중국어 간체·번체, 영어, 일본어, 한국어, 스페인어를 지원합니다. 처음 실행할 때 시스템의 선호 언어를 따르며 일치하는 언어가 없으면 영어를 사용합니다.

## 설치와 사용

macOS 14 Sonoma 이상이 필요합니다. Universal 빌드는 Apple Silicon과 Intel Mac을 지원합니다.

- **Codex:** 먼저 [Codex 데스크톱 앱 또는 CLI](https://github.com/openai/codex)를 설치하고 ChatGPT 계정으로 로그인하세요.
- **Antigravity**(선택): Antigravity CLI(`agy`)를 설치하고 로그인하면 할당량을 읽을 수 있습니다. 사용하지 않는다면 ‘설정 → 일반’에서 끄거나 `agy` 경로를 직접 지정할 수 있습니다.

사용 방법:

1. [GitHub Releases](https://github.com/JTXYH/codex-meter/releases/latest)에서 ZIP을 다운로드해 압축을 푼 뒤 `CodexMeter.app`(표시 이름: **AgentMeter**)을 응용 프로그램 폴더로 옮깁니다.
2. 앱을 실행한 뒤 메뉴 막대의 아이콘을 클릭합니다. 패널 상단에서 이름을 클릭해 Codex와 Antigravity 사이를 전환합니다.
3. 오른쪽 위 새로 고침 버튼으로 활성화된 모든 Agent를 업데이트합니다. `PT`를 클릭하면 태평양 시간과 현지 시간을 비교할 수 있습니다. 왼쪽 아래 톱니바퀴로 설정을 열고 오른쪽 아래 전원 버튼으로 앱을 종료합니다.
4. 설정에서 수동 시작, 로그인 시 시작, Codex와 함께 시작·종료를 선택합니다. 마지막 두 방식은 동시에 켤 수 없으며, Codex 연동에는 패키징된 앱이 필요하고 macOS의 ‘로그인 항목 및 확장 프로그램’에서 백그라운드 도우미를 허용해야 할 수 있습니다.

빌드 스크립트는 기본적으로 ad-hoc 서명을 사용하며 Apple 공증을 의미하지 않습니다. 처음 실행할 때 macOS가 차단하면 배포 출처와 Release의 SHA-256 체크섬을 확인한 뒤 ‘시스템 설정 → 개인정보 보호 및 보안’의 허용 옵션을 사용하세요.

릴리스 빌드는 ‘정보 및 업데이트’에서 업데이트를 확인할 수 있고 6시간마다 자동으로 확인합니다. Sparkle이 업데이트 패키지를 검증한 후 설치합니다. 개발 빌드는 자동 확인을 하지 않습니다.

## 데이터 출처와 집계 기준

| 데이터 | 출처와 의미 |
| --- | --- |
| Codex 계정, 한도, 초기화 시간 | 본 기기 Codex CLI의 공식 `app-server`: `account/read`, `account/rateLimits/read`. |
| Codex Token 기록, 히트맵, 계정 요약 | `account/usage/read`가 제공하는 계정 통계. 누락된 날짜를 로컬 기록으로 채우지 않습니다. |
| Codex 과거 모델과 비율 | 공식 계정의 `daily-token-usage-breakdown`. 같은 응답 안에서 각 모델의 `credits` 가중치 합을 전체 가중치 합으로 나눕니다. Token 비율이나 달러 비용이 아니며, 가중치가 불완전하면 모델명만 표시합니다. |
| Codex 오늘의 Token과 모델 내역 | 본 기기 Codex 세션·보관 로그의 당일 카운터 이벤트. 이 Mac만 포함합니다. |
| Codex 초기화 카드와 Credits 잔액 | 초기화 카드는 `account/rateLimits/read`의 `rateLimitResetCredits`(조회 전용, 한도 초기화 미실행). Credits 잔액은 고정 `1 Credit = US$0.04`로 환산 표시하며 Token 기반 API 비용과는 별개입니다. |
| Antigravity 할당량과 초기화 시간 | 로컬 `agy usage --json`을 실행해 Gemini 및 Claude & GPT 풀의 5시간·주간 한도를 파싱합니다. 사용자 지정 경로, `PATH`, `~/.local/bin/agy`, `/opt/homebrew/bin/agy`, `/usr/local/bin/agy` 순으로 자동 탐색합니다. |
| Antigravity 오늘 사용한 할당량 | Mac 현지 자정부터 `agy` 할당량 측정값을 로컬에 기록해 주기별 사용량을 합산하고 같은 주기 내 동적 반등을 보정합니다. |
| Antigravity 로컬 활동과 최근 대화 | `~/.gemini/antigravity/`(데스크톱) 및 `~/.gemini/antigravity-cli/`(CLI)의 `conversation_summaries.db`와 `conversations/` 캐시 크기를 읽기 전용으로 조회합니다. |

Codex의 오늘과 과거 Token 통계는 **UTC 날짜 경계**(주간 통계는 UTC 월~일요일)를 사용해 로컬의 ‘오늘’과 계정의 ‘어제’가 겹치지 않도록 합니다. 과거 통계에 포함되는 오늘 값도 계정 응답만 사용하며 로컬 실시간 수치를 더하지 않습니다. Codex와 Antigravity의 ‘오늘 사용량’ 및 Antigravity 120일 단계 히트맵은 Mac의 **현지 달력과 자정**을 기준으로 하며, 초기화 및 카드 만료 시각은 Mac의 현재 시간대로 표시됩니다.

API 키나 Amazon Bedrock으로 로그인하면 일부 ChatGPT 계정 데이터를 사용할 수 없습니다. Codex에서 잔여량을 받아오면 메뉴 막대와 패널에 표시하고 계정 정보나 기록을 불러오지 못한 경우 패널 하단에 알립니다. 기록 조회에 실패하면 계정과 워크스페이스가 모두 동일한 경우에만 이전 기록을 유지합니다. 잔여량 조회에 실패하면 마지막으로 확인한 값을 유지하며, 첫 조회에 실패한 경우 다시 시도할 수 있습니다.

## 로컬 저장과 개인정보

설정, 로컬 카운터, 로그 읽기 위치, 로컬 할당량 기록은 다음 경로에 저장됩니다.

```text
~/Library/Application Support/CodexMeter/meter.sqlite
```

이전 Codex Meter에서 업그레이드하면 기존 데이터베이스 경로와 설정을 그대로 유지합니다. SQLite는 WAL과 트랜잭션을 사용합니다. Codex의 전체 계정 스냅샷, Token 기록, 모델 결과는 메모리에만 캐시합니다. 대화 본문은 저장하거나 업로드하지 않으며, 닫혀 있는 Antigravity SQLite 데이터베이스는 읽기 전용 불변 모드로 열어 추가 WAL/SHM 파일을 만들지 않습니다.

Codex 모델 기록 요청은 `$CODEX_HOME/auth.json`(기본값 `~/.codex/auth.json`)의 기존 ChatGPT 로그인 정보를 사용합니다. 계정을 확인한 뒤 `chatgpt.com`으로 요청하며 액세스 토큰을 앱 데이터베이스나 로그에 기록하지 않습니다.

‘설정 → 로컬 데이터’에서 보관 기간별로 또는 전체적으로 로컬 통계(Codex 로컬 Token 기록, Codex 및 Antigravity 일일 할당량 기록)를 정리할 수 있습니다. 원본 Codex/Antigravity 로그, 계정 기록, 설정은 보존됩니다. 정리 기준이 유지되므로 재시작해도 과거 이벤트를 다시 가져오지 않습니다.

공개 Issue에 액세스 토큰, `auth.json`, 전체 이메일 주소, 원본 계정 응답을 첨부하지 마세요.

## 소스에서 빌드

Swift 6 도구 모음(Xcode 16 이상)이 필요합니다.

```bash
git clone https://github.com/JTXYH/codex-meter.git
cd codex-meter
./scripts/build-app.sh release
```

결과물은 `dist/CodexMeter.app`(표시 이름: **AgentMeter**)입니다. 빌드할 때마다 프로젝트 `dist/`의 이전 결과물을 먼저 삭제합니다. Codex CLI는 직접 지정한 경로가 우선이며, 자동 탐색은 Codex/ChatGPT 데스크톱 앱에 포함된 CLI를 먼저 확인한 다음 일반 설치 경로를 찾습니다.

```bash
swift run CodexMeter
swift test
```

패키징과 서명 절차는 [릴리스 가이드](docs/releasing.md)를 참고하세요. 이전 1.x 코드는 [V1.0 브랜치](https://github.com/JTXYH/codex-meter/tree/V1.0)에 보존되어 있습니다.

## 라이선스

AgentMeter에는 [MIT + No Capture License (MITNC-1.1)](LICENSE)이 적용됩니다. 소스 코드는 공개되어 있습니다. 라이선스가 적용되지 않는 대상은 제2조에 명시되어 있습니다. 타사 의존성에는 각각의 라이선스가 적용됩니다.
