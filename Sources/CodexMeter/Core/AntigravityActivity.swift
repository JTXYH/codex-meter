import Foundation
import SQLite3

enum AntigravitySource: String, CaseIterable, Identifiable, Sendable {
    case app = "App"
    case cli = "CLI"

    var id: String { rawValue }
    var folder: String { self == .app ? "antigravity" : "antigravity-cli" }
}

struct AntigravityConversation: Identifiable, Equatable, Sendable {
    let id: String
    let title: String
    let source: AntigravitySource
    let stepCount: Int64
    let modifiedAt: Date
    let status: String
    var bytes: Int64?
}

struct AntigravityActivity: Equatable, Sendable {
    struct SourceTotal: Equatable, Sendable {
        var conversations = 0
        var steps: Int64 = 0
    }

    let fetchedAt: Date
    var sourceTotals: [AntigravitySource: SourceTotal] = [:]
    var cacheBytes: Int64 = 0
    var stepsByDay: [DailyTokenUsage] = []
    var recent: [AntigravityConversation] = []
    var failedSources: Set<AntigravitySource> = []

    var conversationCount: Int { sourceTotals.values.reduce(0) { $0 + $1.conversations } }
    var stepCount: Int64 { sourceTotals.values.reduce(0) { addCount($0, $1.steps) } }
}

protocol AntigravityActivityLoading: Sendable {
    func fetchActivity() async -> AntigravityActivity
}

struct AntigravityActivityReader: AntigravityActivityLoading {
    var directory = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".gemini", isDirectory: true)

    func fetchActivity() async -> AntigravityActivity {
        await Task.detached(priority: .utility) { read() }.value
    }

    func read(at now: Date = Date(), calendar: Calendar = .current) -> AntigravityActivity {
        let files = FileManager.default
        var activity = AntigravityActivity(fetchedAt: now)
        var conversations: [String: AntigravityConversation] = [:]
        for source in AntigravitySource.allCases {
            let folder = directory.appendingPathComponent(source.folder, isDirectory: true)
            let cache = cacheSizes(at: folder.appendingPathComponent("conversations", isDirectory: true))
            activity.cacheBytes = addCount(activity.cacheBytes, cache.total)
            let database = folder.appendingPathComponent("conversation_summaries.db")
            guard files.fileExists(atPath: database.path) else { continue }
            do {
                let rows = try readConversations(database, source: source, now: now)
                activity.sourceTotals[source] = AntigravityActivity.SourceTotal()
                for var row in rows {
                    if let previous = conversations[row.id],
                       previous.modifiedAt > row.modifiedAt ||
                        (previous.modifiedAt == row.modifiedAt && previous.stepCount >= row.stepCount) { continue }
                    row.bytes = cache.byID[row.id]
                    conversations[row.id] = row
                }
            } catch {
                activity.failedSources.insert(source)
            }
        }

        var days: [Date: Int64] = [:]
        let oldest = calendar.date(byAdding: .day, value: -119, to: calendar.startOfDay(for: now)) ?? .distantPast
        for conversation in conversations.values {
            activity.sourceTotals[conversation.source, default: .init()].conversations += 1
            let steps = activity.sourceTotals[conversation.source, default: .init()].steps
            activity.sourceTotals[conversation.source, default: .init()].steps = addCount(steps, conversation.stepCount)
            let day = calendar.startOfDay(for: conversation.modifiedAt)
            if day >= oldest { days[day] = addCount(days[day, default: 0], conversation.stepCount) }
        }
        activity.stepsByDay = days.map { DailyTokenUsage(date: $0.key, tokens: $0.value) }.sorted { $0.date < $1.date }
        activity.recent = Array(conversations.values.sorted {
            $0.modifiedAt == $1.modifiedAt ? $0.id < $1.id : $0.modifiedAt > $1.modifiedAt
        }.prefix(5))
        return activity
    }

    private func readConversations(_ url: URL, source: AntigravitySource, now: Date) throws -> [AntigravityConversation] {
        // A live database keeps its WAL and SHM sidecars. Use SQLite's locking in
        // that case. A closed WAL database can be read without creating sidecars.
        if hasSidecars(url) { return try query(url, source: source, now: now) }
        let before = try fileStamp(url)
        let rows = try query(url, source: source, now: now, offline: true)
        if hasSidecars(url) { return try query(url, source: source, now: now) }
        guard try fileStamp(url) == before else { throw ReadFailure.databaseChanged }
        return rows
    }

    private func hasSidecars(_ url: URL) -> Bool {
        ["-wal", "-shm", "-journal"].contains { FileManager.default.fileExists(atPath: url.path + $0) }
    }

    private struct FileStamp: Equatable {
        let size: UInt64?
        let inode: UInt64?
        let modified: Date?
    }

    private func fileStamp(_ url: URL) throws -> FileStamp {
        let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
        return FileStamp(size: (attributes[.size] as? NSNumber)?.uint64Value,
                         inode: (attributes[.systemFileNumber] as? NSNumber)?.uint64Value,
                         modified: attributes[.modificationDate] as? Date)
    }

    private func query(_ url: URL, source: AntigravitySource, now: Date, offline: Bool = false) throws -> [AntigravityConversation] {
        var db: OpaquePointer?
        let path = offline ? url.absoluteString + "?immutable=1" : url.path
        let flags = SQLITE_OPEN_READONLY | (offline ? SQLITE_OPEN_URI : 0)
        let opened = sqlite3_open_v2(path, &db, flags, nil)
        defer { sqlite3_close(db) }
        guard opened == SQLITE_OK else { throw ReadFailure.unreadable }
        sqlite3_busy_timeout(db, 150)

        var statement: OpaquePointer?
        let sql = """
            SELECT conversation_id, title, step_count, julianday(last_modified_time), status
            FROM conversation_summaries
            """
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else { throw ReadFailure.unreadable }
        defer { sqlite3_finalize(statement) }

        let firstValidDate = Date(timeIntervalSince1970: 365 * 86_400)
        var rows: [AntigravityConversation] = []
        while true {
            switch sqlite3_step(statement) {
            case SQLITE_DONE: return rows
            case SQLITE_ROW: break
            default: throw ReadFailure.unreadable
            }
            guard let id = Self.columnText(statement, 0), !id.isEmpty,
                  sqlite3_column_type(statement, 3) != SQLITE_NULL else { continue }
            let date = Date(timeIntervalSince1970: (sqlite3_column_double(statement, 3) - 2_440_587.5) * 86_400)
            guard date >= firstValidDate, date <= now else { continue }
            rows.append(AntigravityConversation(
                id: id, title: Self.columnText(statement, 1) ?? "", source: source,
                stepCount: max(0, sqlite3_column_int64(statement, 2)), modifiedAt: date,
                status: Self.columnText(statement, 4) ?? ""))
        }
    }

    private func cacheSizes(at folder: URL) -> (total: Int64, byID: [String: Int64]) {
        let keys: Set<URLResourceKey> = [.isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey]
        guard let entries = FileManager.default.enumerator(at: folder, includingPropertiesForKeys: Array(keys)) else {
            return (0, [:])
        }
        var total: Int64 = 0
        var sizes: [String: Int64] = [:]
        var conversationID: String?
        for case let file as URL in entries {
            if entries.level == 1 {
                conversationID = file.lastPathComponent.split(separator: ".", maxSplits: 1).first.map(String.init)
            }
            guard let values = try? file.resourceValues(forKeys: keys), values.isSymbolicLink != true,
                  values.isRegularFile == true, let size = values.fileSize else { continue }
            let bytes = Int64(size)
            total = addCount(total, bytes)
            if let conversationID { sizes[conversationID] = addCount(sizes[conversationID, default: 0], bytes) }
        }
        return (total, sizes)
    }

    private static func columnText(_ statement: OpaquePointer?, _ column: Int32) -> String? {
        sqlite3_column_text(statement, column).map { String(cString: $0) }
    }

    private enum ReadFailure: Error { case unreadable, databaseChanged }
}

private func addCount(_ lhs: Int64, _ rhs: Int64) -> Int64 {
    let (sum, overflow) = lhs.addingReportingOverflow(rhs)
    return overflow ? .max : sum
}
