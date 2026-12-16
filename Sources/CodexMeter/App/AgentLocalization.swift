import Foundation

enum AgentL10n {
    enum Key {
        case codexQuota, antigravityQuota, geminiQuota, assets, history, activity, localActivity, sessions, consumption
        case fiveHours, fiveHourRemaining, weekly, twoPools, available, full, low, untouched, refreshAll, lastUpdated
        case cliMissing, cliFailed, timedOut, invalidQuota, readingQuota, localMissing, localFailed, partialLocal
        case accountNotUpdated, historyNotUpdated, quotaOnly
        case tracking, midnight, localReadOnly, totalSessions, totalSteps, cacheSize, desktop, steps, untitled, noSessions
        case menuSource, onlyCodex, onlyAntigravity, both, antigravityEnabled, agyPath, autoDetect
        case todayModels, acrossDevices, noReading, missingDay, updating, yesterday, save
        case hoverTokens, hoverSteps, days120
        case cycleSmoothing, cycleReset, unknownCycleReset, cycleLow, cycleUntil, cycleRebounds
    }

    static func text(_ key: Key, _ language: AppLanguage) -> String {
        func line(_ zh: String, _ tw: String, _ en: String, _ ja: String, _ ko: String, _ es: String) -> String {
            switch language {
            case .simplifiedChinese: zh
            case .traditionalChinese: tw
            case .english: en
            case .japanese: ja
            case .korean: ko
            case .spanish: es
            }
        }
        switch key {
        case .codexQuota: return line("Codex 当前额度", "Codex 目前額度", "Codex quota", "Codex の残量", "Codex 할당량", "Cuota de Codex")
        case .antigravityQuota: return line("Antigravity 当前额度", "Antigravity 目前額度", "Antigravity quota", "Antigravity の残量", "Antigravity 할당량", "Cuota de Antigravity")
        case .geminiQuota: return line("Gemini 额度", "Gemini 額度", "Gemini quota", "Gemini の残量", "Gemini 할당량", "Cuota de Gemini")
        case .assets: return line("额度资产", "額度資產", "Credits & reset cards", "クレジットとリセットカード", "크레딧과 초기화 카드", "Créditos y tarjetas de reinicio")
        case .history: return line("账号历史", "帳號歷史", "Account history", "アカウント履歴", "계정 기록", "Historial de la cuenta")
        case .activity: return line("账号活跃度", "帳號活動", "Account activity", "アカウントの活動", "계정 활동", "Actividad de la cuenta")
        case .localActivity: return line("本机活跃度", "本機活動", "Local activity", "この Mac での活動", "이 Mac의 활동", "Actividad local")
        case .sessions: return line("最近会话", "最近的對話", "Recent conversations", "最近の会話", "최근 대화", "Conversaciones recientes")
        case .consumption: return line("今日额度消耗", "今日額度消耗", "Quota used today", "今日の消費量", "오늘 사용한 할당량", "Cuota consumida hoy")
        case .fiveHours: return line("5 小时", "5 小時", "5 hours", "5 時間", "5시간", "5 horas")
        case .fiveHourRemaining: return line("5 小时剩余", "5 小時剩餘", "5-hour quota left", "5 時間の残り", "5시간 잔여량", "Restante (5 h)")
        case .weekly: return line("本周", "本週", "Weekly", "今週", "이번 주", "Semanal")
        case .twoPools: return line("2 池", "2 池", "2 pools", "2 枠", "2개 그룹", "2 grupos")
        case .available: return line("可用", "可用", "Available", "利用可能", "사용 가능", "Disponible")
        case .full: return line("5h 满额", "5h 滿額", "5h full", "5h 満タン", "5h 한도 가득", "5h al 100 %")
        case .low: return line("额度紧张", "額度偏低", "Low quota", "残りわずか", "할당량 부족", "Cuota baja")
        case .untouched: return line("未消耗", "未消耗", "Unused", "未使用", "사용 전", "Sin uso")
        case .refreshAll: return line("刷新全部", "重新整理全部", "Refresh all", "すべて更新", "모두 새로 고침", "Actualizar todo")
        case .lastUpdated: return line("更新于", "更新於", "Updated", "更新", "업데이트", "Actualizado")
        case .accountNotUpdated: return line("额度已更新 · 账号信息暂缺", "額度已更新 · 帳號資訊暫缺", "Quota updated · Account unavailable", "残量を更新 · アカウント情報なし", "할당량 업데이트됨 · 계정 정보 없음", "Cuota actualizada · Cuenta no disponible")
        case .historyNotUpdated: return line("额度已更新 · 历史未更新", "額度已更新 · 歷史未更新", "Quota updated · History not updated", "残量を更新 · 履歴は未更新", "할당량 업데이트됨 · 기록 미갱신", "Cuota actualizada · Historial sin actualizar")
        case .quotaOnly: return line("仅更新了额度", "僅更新額度", "Only quota updated", "残量のみ更新", "할당량만 업데이트됨", "Solo se actualizó la cuota")
        case .cliMissing: return line("找不到 agy。请安装 Antigravity CLI，或在设置中指定路径。", "找不到 agy。請安裝 Antigravity CLI，或在設定中指定路徑。", "Install the Antigravity CLI or set the path to agy in Settings.", "Antigravity CLI をインストールするか、設定で agy のパスを指定してください。", "Antigravity CLI를 설치하거나 설정에서 agy 경로를 지정하세요.", "Instala la CLI de Antigravity o indica la ruta de agy en Ajustes.")
        case .cliFailed: return line("读取额度失败。请确认 agy 已登录，再重试。", "讀取額度失敗。請確認 agy 已登入，再試一次。", "Couldn’t read quotas. Check that you’re signed in to agy and try again.", "残量を取得できません。agy にログインしてから再試行してください。", "할당량을 가져오지 못했습니다. agy 로그인 상태를 확인한 후 다시 시도하세요.", "No se pudo leer la cuota. Comprueba que has iniciado sesión en agy y vuelve a intentarlo.")
        case .timedOut: return line("读取 Antigravity 额度超时。", "讀取 Antigravity 額度逾時。", "The Antigravity quota request timed out.", "Antigravity の残量取得がタイムアウトしました。", "Antigravity 할당량 요청 시간이 초과됐습니다.", "Se agotó el tiempo de espera de la cuota de Antigravity.")
        case .invalidQuota: return line("agy 返回的额度数据无法读取。", "無法讀取 agy 傳回的額度資料。", "Couldn’t read the quota data returned by agy.", "agy が返した残量データを読み取れません。", "agy가 반환한 할당량 데이터를 읽을 수 없습니다.", "No se pudieron leer los datos de cuota devueltos por agy.")
        case .readingQuota: return line("正在读取 Antigravity 额度…", "正在讀取 Antigravity 額度…", "Reading Antigravity quotas…", "Antigravity の残量を取得中…", "Antigravity 할당량을 읽는 중…", "Leyendo la cuota de Antigravity…")
        case .localMissing: return line("本机还没有 Antigravity 会话记录。", "本機尚無 Antigravity 對話紀錄。", "No Antigravity conversations found on this Mac.", "この Mac に Antigravity の会話記録がありません。", "이 Mac에 Antigravity 대화 기록이 없습니다.", "No hay conversaciones de Antigravity en este Mac.")
        case .localFailed: return line("暂时读不到本机会话。", "暫時無法讀取本機對話。", "Couldn’t read local conversations.", "ローカルの会話を読み取れません。", "로컬 대화를 읽을 수 없습니다.", "No se pudieron leer las conversaciones locales.")
        case .partialLocal: return line("部分会话来源暂时无法读取", "部分對話來源暫時無法讀取", "Some conversations are unavailable", "一部の会話を取得できません", "일부 대화를 읽을 수 없습니다", "Algunas conversaciones no están disponibles")
        case .tracking: return line("本机追踪", "本機追蹤", "Tracked locally", "ローカル計測", "로컬 추적", "Registro local")
        case .midnight: return line("本地零点起", "自本地午夜起", "Since local midnight", "現地時間の午前 0 時から", "현지 자정부터", "Desde la medianoche local")
        case .localReadOnly: return line("本地只读", "本機唯讀", "Local · Read only", "ローカル・読み取り専用", "로컬 · 읽기 전용", "Local · Solo lectura")
        case .totalSessions: return line("总会话", "總對話", "Conversations", "会話数", "대화 수", "Conversaciones")
        case .totalSteps: return line("累计步数", "累計步數", "Total steps", "累計ステップ", "누적 단계", "Pasos totales")
        case .cacheSize: return line("缓存占用", "快取用量", "Cache size", "キャッシュ容量", "캐시 용량", "Tamaño de caché")
        case .desktop: return line("Antigravity 桌面版", "Antigravity 桌面版", "Antigravity desktop", "Antigravity デスクトップ", "Antigravity 데스크톱", "Antigravity de escritorio")
        case .steps: return line("步", "步", "steps", "ステップ", "단계", "pasos")
        case .untitled: return line("无标题会话", "未命名對話", "Untitled conversation", "無題の会話", "제목 없는 대화", "Conversación sin título")
        case .noSessions: return line("暂无会话", "尚無對話", "No conversations yet", "会話はまだありません", "아직 대화가 없습니다", "Todavía no hay conversaciones")
        case .menuSource: return line("显示来源", "顯示來源", "Show in menu bar", "メニューバーに表示", "메뉴 막대에 표시", "Mostrar en la barra de menús")
        case .onlyCodex: return line("仅 Codex", "僅 Codex", "Codex only", "Codex のみ", "Codex만", "Solo Codex")
        case .onlyAntigravity: return line("仅 Antigravity", "僅 Antigravity", "Antigravity only", "Antigravity のみ", "Antigravity만", "Solo Antigravity")
        case .both: return line("Codex + AGY（优先 Gemini）", "Codex + AGY（優先 Gemini）", "Codex + AGY (Gemini first)", "Codex ＋ AGY（Gemini 優先）", "Codex + AGY (Gemini 우선)", "Codex + AGY (Gemini primero)")
        case .antigravityEnabled: return line("启用 Antigravity", "啟用 Antigravity", "Enable Antigravity", "Antigravity を有効にする", "Antigravity 활성화", "Activar Antigravity")
        case .agyPath: return line("agy 可执行文件", "agy 執行檔", "agy executable", "agy 実行ファイル", "agy 실행 파일", "Ejecutable de agy")
        case .autoDetect: return line("自动检测", "自動偵測", "Detect automatically", "自動検出", "자동 감지", "Detectar automáticamente")
        case .todayModels: return line("今日模型明细", "今日模型明細", "Today’s models", "今日のモデル", "오늘의 모델", "Modelos de hoy")
        case .acrossDevices: return line("跨设备", "跨裝置", "All devices", "全デバイス", "모든 기기", "Todos los dispositivos")
        case .noReading: return line("等待读取", "等候讀取", "Waiting for data", "データ待ち", "데이터 대기 중", "A la espera de datos")
        case .missingDay: return line("无记录", "無紀錄", "No data", "データなし", "기록 없음", "Sin datos")
        case .updating: return line("读取中…", "讀取中…", "Reading…", "取得中…", "읽는 중…", "Leyendo…")
        case .save: return line("保存", "儲存", "Save", "保存", "저장", "Guardar")
        case .yesterday: return line("昨日", "昨日", "Yesterday", "昨日", "어제", "Ayer")
        case .hoverTokens: return line("悬停查看 Token", "懸停查看 Token", "Hover for tokens", "ホバーで Token 数", "가리켜서 토큰 보기", "Pasa el cursor para ver tokens")
        case .hoverSteps: return line("悬停查看步数", "懸停查看步數", "Hover for steps", "ホバーでステップ数", "가리켜서 단계 수 보기", "Pasa el cursor para ver pasos")
        case .days120: return line("120 天", "120 天", "120 days", "120 日間", "120일", "120 días")
        case .cycleSmoothing: return line("按周期平滑", "依週期平滑", "Smoothed by cycle", "周期ごとに平滑化", "주기별 보정", "Suavizado por ciclo")
        case .cycleReset: return line("周期重置", "週期重設", "Cycle reset", "周期リセット", "주기 초기화", "Reinicio del ciclo")
        case .unknownCycleReset: return line("重置原因未知", "重設原因不明", "Reset cause unknown", "リセット理由不明", "초기화 원인 미확인", "Reinicio de causa desconocida")
        case .cycleLow: return line("最低 %@", "最低 %@", "Low %@", "最低 %@", "최저 %@", "Mín. %@")
        case .cycleUntil: return line("周期至 %@", "週期至 %@", "Cycle ends %@", "周期終了 %@", "주기 종료 %@", "Fin del ciclo %@")
        case .cycleRebounds:
            return line("已平滑同周期 %@ 次动态回弹", "已平滑同週期 %@ 次回升", "Smoothed rebounds (%@)",
                        "同じ周期内の回復を %@ 回平滑化", "같은 주기 내 반등 %@회 보정", "Rebotes suavizados (%@)")
        }
    }

    static func card(_ card: AgentPanelCard, _ language: AppLanguage) -> String {
        switch card {
        case .codexQuota: text(.codexQuota, language)
        case .codexToday: L10n.text(.todayDetails, language: language)
        case .codexAssets: text(.assets, language)
        case .codexHistory: text(.history, language)
        case .codexActivity: text(.activity, language)
        case .antigravityQuota: text(.antigravityQuota, language)
        case .antigravitySpent: text(.consumption, language)
        case .antigravityActivity: text(.localActivity, language)
        case .antigravitySessions: text(.sessions, language)
        }
    }

    static func menuBar(_ source: MenuBarSource, _ language: AppLanguage) -> String {
        switch source {
        case .codex: text(.onlyCodex, language)
        case .antigravity: text(.onlyAntigravity, language)
        case .both: text(.both, language)
        }
    }

    static func window(_ window: AntigravityWindow, _ language: AppLanguage) -> String {
        text(window == .fiveHours ? .fiveHours : .weekly, language)
    }

    static func quotaError(_ error: AntigravityQuotaError, _ language: AppLanguage) -> String {
        switch error {
        case .executableMissing: text(.cliMissing, language)
        case .commandFailed: text(.cliFailed, language)
        case .timeout: text(.timedOut, language)
        case .invalidResponse: text(.invalidQuota, language)
        }
    }
}
