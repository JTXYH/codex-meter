import Foundation
import Testing
@testable import CodexMeter

struct CodexAppServerClientTests {
    @Test
    func prefersTheDesktopCliUnlessTheUserChoseAnExecutable() {
        let desktop = "/Applications/ChatGPT.app/Contents/Resources/codex-cli/bin/codex"
        let paths = CodexExecutableLocator.candidatePaths(
            override: nil, saved: nil,
            environmentPath: "/Users/example/.local/bin:/usr/local/bin",
            home: "/Users/example"
        )
        #expect(paths.first == desktop)
        #expect(paths.firstIndex(of: desktop)! < paths.firstIndex(of: "/Users/example/.local/bin/codex")!)

        let chosen = CodexExecutableLocator.candidatePaths(
            override: "/custom/codex", saved: "/saved/codex",
            environmentPath: "/usr/local/bin", home: "/Users/example"
        )
        #expect(Array(chosen.prefix(3)) == ["/custom/codex", "/saved/codex", desktop])
    }

    @Test
    func drainsFinalResponsesWithoutRequiringOptionalCredentialConfiguration() async throws {
        let fileManager = FileManager.default
        let directory = fileManager.temporaryDirectory.appendingPathComponent(
            "CodexMeterTests.\(UUID().uuidString)",
            isDirectory: true
        )
        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? fileManager.removeItem(at: directory) }

        let executable = directory.appendingPathComponent("codex")
        let script = #"""
        #!/bin/sh
        IFS= read -r request1
        IFS= read -r request2
        IFS= read -r request3
        IFS= read -r request4
        IFS= read -r request5
        IFS= read -r request6
        printf '%s\n' '{"id":2,"result":{"rateLimits":{"limitId":"codex","primary":{"usedPercent":25,"windowDurationMins":300,"resetsAt":1786604934}}}}'
        printf '%s\n' '{"id":1,"result":{"account":null}}'
        printf '%s\n' '{"id":3,"result":{"summary":null}}'
        """#
        try script.write(to: executable, atomically: true, encoding: .utf8)
        try fileManager.setAttributes(
            [.posixPermissions: 0o700],
            ofItemAtPath: executable.path
        )

        for _ in 0..<20 {
            let snapshot = try await CodexAppServerClient(
                executableOverride: executable.path,
                timeout: 2
            ).fetchSnapshot()
            #expect(snapshot.primaryWindow?.remainingPercent == 75)
            #expect(snapshot.failedReads.isEmpty)
        }
    }

    @Test
    func keepsReceivedQuotaAtDeadlineOrEOFButStillRequiresTheQuotaReply() {
        let quota = Data(#"{"id":2,"result":{"rateLimits":{"primary":{"usedPercent":61}}}}"#.utf8)
        for closed in [false, true] {
            let collector = AppServerResponseCollector(requiredIDs: [2], optionalIDs: [1, 3])
            collector.appendOutput(quota + Data([0x0A]))
            if closed { collector.markConnectionClosed() }
            guard case let .responses(messages) = collector.wait(timeout: 0) else {
                Issue.record("Lost the completed quota read")
                continue
            }
            #expect(messages == [2: quota])
        }

        let missing = AppServerResponseCollector(requiredIDs: [2], optionalIDs: [1, 3])
        missing.appendOutput(Data("{\"id\":1,\"result\":{}}\n{\"id\":3,\"result\":{}}\n".utf8))
        guard case .timedOut = missing.wait(timeout: 0) else {
            Issue.record("The quota reply is required")
            return
        }
        #expect(throws: CodexMeterError.server("unavailable")) {
            try CodexResponseParser.parse(accountData: nil, rateLimitsData: Data(
                #"{"id":2,"error":{"message":"unavailable"}}"#.utf8), usageData: nil)
        }
    }

    @Test
    func rejectsOutputBeyondTheSafetyLimit() {
        let collector = AppServerResponseCollector(
            requiredIDs: [1],
            maximumOutputBytes: 32,
            maximumErrorBytes: 16
        )

        collector.appendOutput(Data(repeating: 0x41, count: 33))

        switch collector.wait(timeout: 0.1) {
        case .failed:
            break
        default:
            Issue.record("Expected oversized output to fail")
        }
    }

    @Test
    func capsAndSanitizesStandardError() {
        let collector = AppServerResponseCollector(
            requiredIDs: [1],
            maximumOutputBytes: 32,
            maximumErrorBytes: 16
        )

        collector.appendError(Data("failure\nwith\u{0000}control-data".utf8))
        collector.markConnectionClosed()

        switch collector.wait(timeout: 0.1) {
        case let .closed(message):
            #expect(message.utf8.count <= 16)
            #expect(!message.contains("\n"))
            #expect(!message.contains("\u{0000}"))
        default:
            Issue.record("Expected a bounded connection error")
        }
    }
}
