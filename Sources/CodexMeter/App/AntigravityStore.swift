import AppKit
import Combine
import Foundation

@MainActor
final class AntigravityStore: ObservableObject, AgentProvider {
    static let shared: AntigravityStore = {
#if DEBUG
        if ProcessInfo.processInfo.environment["CODEX_METER_DEMO"] == "1" {
            return AntigravityStore(quotaLoader: DebugAntigravityQuotaLoader(), activityLoader: DebugAntigravityActivityLoader())
        }
#endif
        return AntigravityStore(database: .shared)
    }()
    let kind: AgentKind = .antigravity

    @Published private(set) var quota: AntigravityQuota?
    @Published private(set) var quotaError: AntigravityQuotaError?
    @Published private(set) var isRefreshing = false
    @Published private(set) var dailyUsage: AntigravityDailyUsage?
    @Published private(set) var activity: AntigravityActivity?

    var lastSuccessfulRefresh: Date? { quota?.fetchedAt }

    private let settings: AppSettings
    private let database: SQLiteStore
    private let quotaLoader: any AntigravityQuotaLoading
    private let activityLoader: any AntigravityActivityLoading
    private var quotaLoop: Task<Void, Never>?
    private var activityLoop: Task<Void, Never>?
    private var midnightTask: Task<Void, Never>?
    private var clockObservers = Set<AnyCancellable>()
    private var quotaRequest: UUID?
    private var activityRequest: UUID?
    private var boundaryRequestedAt: Date?
    private var cacheGeneration = UUID()

    init(settings: AppSettings? = nil, database: SQLiteStore? = nil,
         quotaLoader: any AntigravityQuotaLoading = AntigravityCLI(),
         activityLoader: any AntigravityActivityLoading = AntigravityActivityReader()) {
        self.settings = settings ?? .shared
        self.database = database ?? (try! SQLiteStore())
        self.quotaLoader = quotaLoader
        self.activityLoader = activityLoader
    }

    func startIfNeeded() {
        guard settings.antigravityEnabled, quotaLoop == nil else { return }
        quotaLoop = automaticQuotaTask(immediate: true)
        activityLoop = Task { [weak self] in
            while !Task.isCancelled {
                guard self != nil else { return }
                await self?.refreshActivity()
                do { try await Task.sleep(for: .seconds(30)) }
                catch { return }
            }
        }
        scheduleMidnightRefresh()
        Task { await restoreCache() }

        let notifications = [NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.didWakeNotification),
                             NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange),
                             NotificationCenter.default.publisher(for: .NSSystemClockDidChange)]
        for notification in notifications {
            notification.receive(on: DispatchQueue.main).sink { [weak self] _ in
                guard let self else { return }
                self.scheduleMidnightRefresh()
                Task { await self.refreshForBoundary() }
            }.store(in: &clockObservers)
        }
    }

    func stop() {
        quotaLoop?.cancel()
        activityLoop?.cancel()
        midnightTask?.cancel()
        quotaLoop = nil
        activityLoop = nil
        midnightTask = nil
        clockObservers.removeAll()
        quotaRequest = nil
        activityRequest = nil
        boundaryRequestedAt = nil
        cacheGeneration = UUID()
        isRefreshing = false
    }

    func rescheduleAutomaticRefresh() {
        guard quotaLoop != nil else { return }
        quotaLoop?.cancel()
        quotaLoop = automaticQuotaTask(immediate: false)
    }

    func refresh() async {
        async let remote: Void = refreshQuota()
        async let local: Void = refreshActivity()
        _ = await (remote, local)
    }

    func executablePathDidChange() {
        guard settings.antigravityEnabled else { return }
        quotaRequest = nil
        Task { await refreshQuota() }
    }

    func refreshQuota() async {
        guard settings.antigravityEnabled, quotaRequest == nil else { return }
        let request = UUID()
        quotaRequest = request
        let requestedAt = boundaryRequestedAt ?? Date()
        boundaryRequestedAt = nil
        let executable = settings.agyExecutablePath
        isRefreshing = true
        defer {
            if quotaRequest == request {
                quotaRequest = nil
                isRefreshing = false
                if boundaryRequestedAt != nil { Task { await refreshQuota() } }
            }
        }

        do {
            let next = try await quotaLoader.fetchQuota(executablePath: executable)
            guard quotaRequest == request, settings.antigravityEnabled else { return }
            quota = next
            quotaError = nil
            let generation = cacheGeneration
            let tracked = await Task.detached(priority: .utility) { [database] () -> AntigravityDailyUsage? in
                do { return try database.recordAntigravityQuota(next, requestedAt: requestedAt) }
                catch { database.recordFailure(error); return nil }
            }.value
            guard quotaRequest == request, generation == cacheGeneration,
                  tracked?.day == Calendar.current.startOfDay(for: Date()) else { return }
            dailyUsage = tracked
        } catch {
            guard quotaRequest == request, settings.antigravityEnabled else { return }
            quotaError = error as? AntigravityQuotaError ?? .commandFailed
        }
    }

    func refreshActivityIfNeeded() async {
        guard activity.map({ Date().timeIntervalSince($0.fetchedAt) > 5 }) ?? true else { return }
        await refreshActivity()
    }

    func refreshActivity() async {
        guard settings.antigravityEnabled, activityRequest == nil else { return }
        let request = UUID()
        activityRequest = request
        let next = await activityLoader.fetchActivity()
        guard activityRequest == request else { return }
        activityRequest = nil
        if settings.antigravityEnabled, activity != next { activity = next }
    }

    func didCleanUsage() async {
        cacheGeneration = UUID()
        dailyUsage = nil
        await restoreCache(restoreQuota: false)
    }

    private func restoreCache(restoreQuota: Bool = true) async {
        let generation = cacheGeneration
        let cached = await Task.detached(priority: .utility) { [database] in
            let quota = restoreQuota ? try? database.latestAntigravityQuota() : nil
            let today = try? database.antigravityDailyUsage(at: Date())
            return (quota, today)
        }.value
        guard generation == cacheGeneration, settings.antigravityEnabled else { return }
        if quota == nil { quota = cached.0 }
        if dailyUsage == nil, cached.1?.day == Calendar.current.startOfDay(for: Date()) {
            dailyUsage = cached.1
        }
    }

    private func automaticQuotaTask(immediate: Bool) -> Task<Void, Never> {
        Task { [weak self] in
            if immediate { await self?.refreshQuota() }
            while !Task.isCancelled {
                guard let interval = self?.settings.automaticRefreshIntervalNanoseconds else { return }
                do { try await Task.sleep(nanoseconds: interval) }
                catch { return }
                await self?.refreshQuota()
            }
        }
    }

    private func scheduleMidnightRefresh() {
        midnightTask?.cancel()
        midnightTask = Task { [weak self] in
            while !Task.isCancelled {
                let now = Date()
                guard let midnight = Calendar.current.dateInterval(of: .day, for: now)?.end else { return }
                do { try await Task.sleep(for: .seconds(midnight.timeIntervalSince(now)), tolerance: .milliseconds(100)) }
                catch { return }
                guard !Task.isCancelled else { return }
                await self?.refreshForBoundary()
            }
        }
    }

    private func refreshForBoundary() async {
        let now = Date()
        if dailyUsage?.day != Calendar.current.startOfDay(for: now) { dailyUsage = nil }
        boundaryRequestedAt = now
        await refresh()
    }
}
