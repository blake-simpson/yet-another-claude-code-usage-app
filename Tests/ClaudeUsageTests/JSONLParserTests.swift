import XCTest
@testable import ClaudeUsage

final class JSONLParserTests: XCTestCase {
    var tempDir: URL!

    override func setUp() {
        super.setUp()
        tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("ClaudeUsageTests-\(UUID().uuidString)")
        try? FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: tempDir)
        super.tearDown()
    }

    // MARK: - Directory Not Found

    func testParseRecentSessions_directoryNotFound_throwsError() {
        let parser = JSONLParser(claudeDir: tempDir.appendingPathComponent("nonexistent"))
        XCTAssertThrowsError(try parser.parseRecentSessions()) { error in
            XCTAssertEqual(
                (error as? JSONLParserError),
                JSONLParserError.directoryNotFound
            )
        }
    }

    // MARK: - Empty Directory

    func testParseRecentSessions_emptyDirectory_returnsEmptyArray() throws {
        let parser = JSONLParser(claudeDir: tempDir)
        let messages = try parser.parseRecentSessions()
        XCTAssertTrue(messages.isEmpty)
    }

    // MARK: - Valid JSONL Parsing

    func testParseRecentSessions_validAssistantMessage_parsesCorrectly() throws {
        let projectDir = tempDir.appendingPathComponent("test-project")
        try FileManager.default.createDirectory(at: projectDir, withIntermediateDirectories: true)

        let now = ISO8601DateFormatter()
        now.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let timestamp = now.string(from: Date())

        let jsonLine = """
        {"type":"assistant","message":{"model":"claude-opus-4-6","usage":{"input_tokens":100,"output_tokens":50,"cache_creation_input_tokens":10,"cache_read_input_tokens":20}},"timestamp":"\(timestamp)"}
        """

        let fileURL = projectDir.appendingPathComponent("session.jsonl")
        try jsonLine.write(to: fileURL, atomically: true, encoding: .utf8)

        let parser = JSONLParser(claudeDir: tempDir)
        let messages = try parser.parseRecentSessions()

        XCTAssertEqual(messages.count, 1)
        XCTAssertEqual(messages[0].model, "claude-opus-4-6")
        XCTAssertEqual(messages[0].usage.inputTokens, 100)
        XCTAssertEqual(messages[0].usage.outputTokens, 50)
        XCTAssertEqual(messages[0].usage.cacheCreationInputTokens, 10)
        XCTAssertEqual(messages[0].usage.cacheReadInputTokens, 20)
    }

    // MARK: - Skips Non-Assistant Lines

    func testParseRecentSessions_skipsUserMessages() throws {
        let projectDir = tempDir.appendingPathComponent("test-project")
        try FileManager.default.createDirectory(at: projectDir, withIntermediateDirectories: true)

        let now = ISO8601DateFormatter()
        now.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let timestamp = now.string(from: Date())

        let lines = """
        {"type":"user","message":{"content":"hello"},"timestamp":"\(timestamp)"}
        {"type":"assistant","message":{"model":"claude-opus-4-6","usage":{"input_tokens":100,"output_tokens":50}},"timestamp":"\(timestamp)"}
        {"type":"file-history-snapshot","timestamp":"\(timestamp)"}
        """

        let fileURL = projectDir.appendingPathComponent("session.jsonl")
        try lines.write(to: fileURL, atomically: true, encoding: .utf8)

        let parser = JSONLParser(claudeDir: tempDir)
        let messages = try parser.parseRecentSessions()

        XCTAssertEqual(messages.count, 1)
        XCTAssertEqual(messages[0].model, "claude-opus-4-6")
    }

    // MARK: - Skips Malformed Lines

    func testParseRecentSessions_skipsMalformedLines() throws {
        let projectDir = tempDir.appendingPathComponent("test-project")
        try FileManager.default.createDirectory(at: projectDir, withIntermediateDirectories: true)

        let now = ISO8601DateFormatter()
        now.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let timestamp = now.string(from: Date())

        let lines = """
        not valid json
        {"type":"assistant","message":{"model":"claude-opus-4-6","usage":{"input_tokens":100,"output_tokens":50}},"timestamp":"\(timestamp)"}
        {broken json
        """

        let fileURL = projectDir.appendingPathComponent("session.jsonl")
        try lines.write(to: fileURL, atomically: true, encoding: .utf8)

        let parser = JSONLParser(claudeDir: tempDir)
        let messages = try parser.parseRecentSessions()

        XCTAssertEqual(messages.count, 1)
    }

    // MARK: - Filters by Time Window

    func testParseRecentSessions_filtersOldMessages() throws {
        let projectDir = tempDir.appendingPathComponent("test-project")
        try FileManager.default.createDirectory(at: projectDir, withIntermediateDirectories: true)

        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]

        let recentTimestamp = formatter.string(from: Date())
        // 8 days ago — outside 7-day window
        let oldTimestamp = formatter.string(from: Date().addingTimeInterval(-8 * 24 * 3600))

        let lines = """
        {"type":"assistant","message":{"model":"claude-opus-4-6","usage":{"input_tokens":100,"output_tokens":50}},"timestamp":"\(recentTimestamp)"}
        {"type":"assistant","message":{"model":"claude-opus-4-6","usage":{"input_tokens":200,"output_tokens":100}},"timestamp":"\(oldTimestamp)"}
        """

        let fileURL = projectDir.appendingPathComponent("session.jsonl")
        try lines.write(to: fileURL, atomically: true, encoding: .utf8)

        let parser = JSONLParser(claudeDir: tempDir)
        let messages = try parser.parseRecentSessions()

        XCTAssertEqual(messages.count, 1)
        XCTAssertEqual(messages[0].usage.inputTokens, 100)
    }

    // MARK: - Optional Cache Fields

    func testParseRecentSessions_handlesMissingCacheFields() throws {
        let projectDir = tempDir.appendingPathComponent("test-project")
        try FileManager.default.createDirectory(at: projectDir, withIntermediateDirectories: true)

        let now = ISO8601DateFormatter()
        now.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let timestamp = now.string(from: Date())

        let jsonLine = """
        {"type":"assistant","message":{"model":"claude-opus-4-6","usage":{"input_tokens":100,"output_tokens":50}},"timestamp":"\(timestamp)"}
        """

        let fileURL = projectDir.appendingPathComponent("session.jsonl")
        try jsonLine.write(to: fileURL, atomically: true, encoding: .utf8)

        let parser = JSONLParser(claudeDir: tempDir)
        let messages = try parser.parseRecentSessions()

        XCTAssertEqual(messages.count, 1)
        XCTAssertNil(messages[0].usage.cacheCreationInputTokens)
        XCTAssertNil(messages[0].usage.cacheReadInputTokens)
    }
}

// Make JSONLParserError Equatable for test assertions
extension JSONLParserError: Equatable {
    public static func == (lhs: JSONLParserError, rhs: JSONLParserError) -> Bool {
        switch (lhs, rhs) {
        case (.directoryNotFound, .directoryNotFound): return true
        case (.noUsageData, .noUsageData): return true
        case (.permissionError, .permissionError): return true
        default: return false
        }
    }
}
