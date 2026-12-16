import Foundation

enum AntigravityPool: String, CaseIterable, Identifiable, Sendable {
    case gemini
    case thirdParty = "3p"

    var id: String { rawValue }
    var title: String { self == .gemini ? "Gemini" : "Claude & GPT" }
}

enum AntigravityWindow: String, CaseIterable, Identifiable, Sendable {
    case fiveHours = "5h"
    case weekly

    var id: String { rawValue }
    var minutes: Int { self == .fiveHours ? 300 : 10_080 }
}

struct AntigravityBucket: Equatable, Sendable {
    let remainingPercent: Double
    let resetsAt: Date?

    var isFull: Bool { remainingPercent == 100 }
}

struct AntigravityQuota: Equatable, Sendable {
    let fetchedAt: Date
    let pools: [AntigravityPool: [AntigravityWindow: AntigravityBucket]]

    subscript(_ pool: AntigravityPool, _ window: AntigravityWindow) -> AntigravityBucket? {
        pools[pool]?[window]
    }

    func lowestWindow(in pool: AntigravityPool) -> (window: AntigravityWindow, bucket: AntigravityBucket)? {
        AntigravityWindow.allCases.compactMap { window in
            self[pool, window].map { (window: window, bucket: $0) }
        }.min { $0.bucket.remainingPercent < $1.bucket.remainingPercent }
    }

    var lowestRemaining: Double? {
        AntigravityPool.allCases.compactMap { lowestWindow(in: $0)?.bucket.remainingPercent }.min()
    }

    var preferredRemaining: Double? {
        lowestWindow(in: .gemini)?.bucket.remainingPercent ?? lowestRemaining
    }
}

enum AntigravityQuotaError: Error, Equatable, Sendable {
    case executableMissing, commandFailed, timeout, invalidResponse
}

enum AntigravityQuotaParser {
    static func parse(_ data: Data, fetchedAt: Date = Date()) throws -> AntigravityQuota {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        guard let envelope = try? decoder.decode(Envelope.self, from: data) else {
            throw AntigravityQuotaError.invalidResponse
        }
        guard envelope.status == "SUCCESS" else { throw AntigravityQuotaError.commandFailed }
        guard let command = envelope.command, command.name == "usage", let groups = command.data?.groups else {
            throw AntigravityQuotaError.invalidResponse
        }

        let formatter = ISO8601DateFormatter()
        let fractionalFormatter = ISO8601DateFormatter()
        fractionalFormatter.formatOptions.insert(.withFractionalSeconds)
        let buckets = groups.flatMap(\.buckets)
        var pools: [AntigravityPool: [AntigravityWindow: AntigravityBucket]] = [:]
        for pool in AntigravityPool.allCases {
            for window in AntigravityWindow.allCases {
                guard let bucket = buckets.first(where: { $0.id == "\(pool.rawValue)-\(window.rawValue)"
                    && $0.window == window.rawValue }), let fraction = bucket.remainingFraction,
                      (0...1).contains(fraction) else { continue }
                let reset = bucket.resetTime.flatMap { formatter.date(from: $0) ?? fractionalFormatter.date(from: $0) }
                let sentinel = reset.map { UsageCalendar.calendar.component(.year, from: $0) <= 1970 } ?? false
                let full = fraction >= 0.999
                pools[pool, default: [:]][window] = AntigravityBucket(
                    remainingPercent: full ? 100 : fraction * 100, resetsAt: (full || sentinel) ? nil : reset)
            }
        }
        guard !pools.isEmpty else { throw AntigravityQuotaError.invalidResponse }
        return AntigravityQuota(fetchedAt: fetchedAt, pools: pools)
    }

    private struct Envelope: Decodable {
        struct Command: Decodable {
            struct Payload: Decodable {
                struct Group: Decodable { let buckets: [Bucket] }
                let groups: [Group]
            }
            let name: String?
            let data: Payload?
        }
        let status: String
        let command: Command?
    }

    private struct Bucket: Decodable {
        let id: String?
        let window: String?
        let remainingFraction: Double?
        let resetTime: String?
    }
}

enum AntigravityExecutableLocator {
    static func locate(override: String, environmentPath: String = ProcessInfo.processInfo.environment["PATH"] ?? "",
                       home: URL = FileManager.default.homeDirectoryForCurrentUser) throws -> URL {
        let path = override.trimmingCharacters(in: .whitespacesAndNewlines)
        let custom = path.isEmpty ? [] : [(path as NSString).expandingTildeInPath]
        let candidates = custom + environmentPath.split(separator: ":").map { "\($0)/agy" } + [
            home.appendingPathComponent(".local/bin/agy").path, "/opt/homebrew/bin/agy", "/usr/local/bin/agy",
        ]

        let files = FileManager.default
        for candidate in candidates {
            var directory: ObjCBool = false
            if files.fileExists(atPath: candidate, isDirectory: &directory), !directory.boolValue,
               files.isExecutableFile(atPath: candidate) {
                return URL(fileURLWithPath: candidate)
            }
        }
        throw AntigravityQuotaError.executableMissing
    }
}

protocol AntigravityQuotaLoading: Sendable {
    func fetchQuota(executablePath: String) async throws -> AntigravityQuota
}

struct AntigravityCLI: AntigravityQuotaLoading {
    // CLI startup and the remote read together can exceed 30 seconds.
    var timeout: TimeInterval = 45

    func fetchQuota(executablePath: String) async throws -> AntigravityQuota {
        // Process and pipe waits belong on a worker queue, outside Swift's cooperative executor.
        try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .utility).async {
                continuation.resume(with: Result { try self.readQuota(executablePath: executablePath) })
            }
        }
    }

    private func readQuota(executablePath: String) throws -> AntigravityQuota {
        let process = Process()
        let pipe = Pipe()
        let output = AntigravityCommandOutput()
        let exited = DispatchSemaphore(value: 0)
        process.executableURL = try AntigravityExecutableLocator.locate(override: executablePath)
        process.arguments = ["usage", "--json"]
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        process.terminationHandler = { _ in exited.signal() }
        let reader = pipe.fileHandleForReading
        reader.readabilityHandler = { output.receive($0.availableData) }
        defer {
            reader.readabilityHandler = nil
            if process.isRunning {
                process.terminate()
                if exited.wait(timeout: .now() + .milliseconds(200)) == .timedOut, process.isRunning {
                    kill(process.processIdentifier, SIGKILL)
                }
            }
        }

        do { try process.run() }
        catch { throw AntigravityQuotaError.commandFailed }

        let deadline = DispatchTime.now() + max(0, timeout)
        guard let bytes = try output.read(by: deadline), exited.wait(timeout: deadline) == .success else {
            throw AntigravityQuotaError.timeout
        }
        guard process.terminationStatus == 0 else { throw AntigravityQuotaError.commandFailed }
        return try AntigravityQuotaParser.parse(bytes)
    }
}

private final class AntigravityCommandOutput: @unchecked Sendable {
    private let ready = DispatchSemaphore(value: 0)
    private let lock = NSLock()
    private var buffer = Data()
    private var finished = false
    private var overflowed = false

    func receive(_ data: Data) {
        lock.withLock {
            guard !finished else { return }
            if buffer.count + data.count > 1_048_576 {
                overflowed = true
                finished = true
            } else if data.isEmpty {
                finished = true
            } else {
                buffer.append(data)
            }
            if finished { ready.signal() }
        }
    }

    func read(by deadline: DispatchTime) throws -> Data? {
        guard ready.wait(timeout: deadline) == .success else { return nil }
        return try lock.withLock {
            if overflowed { throw AntigravityQuotaError.invalidResponse }
            return buffer
        }
    }
}
