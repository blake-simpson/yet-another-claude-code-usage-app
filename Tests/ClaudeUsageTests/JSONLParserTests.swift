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
    // MARK: - Deduplication by Message ID

    func testParseRecentSessions_deduplicatesByMessageID_keepsStopReasonEntry() throws {
        let projectDir = tempDir.appendingPathComponent("test-project")
        try FileManager.default.createDirectory(at: projectDir, withIntermediateDirectories: true)

        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let timestamp = formatter.string(from: Date())

        // Same message ID, first without stop_reason (streaming chunk), second with stop_reason (final)
        let lines = """
        {"type":"assistant","message":{"id":"msg_123","model":"claude-opus-4-6","usage":{"input_tokens":100,"output_tokens":30}},"timestamp":"\(timestamp)"}
        {"type":"assistant","message":{"id":"msg_123","model":"claude-opus-4-6","usage":{"input_tokens":100,"output_tokens":50},"stop_reason":"end_turn"},"timestamp":"\(timestamp)"}
        """

        let fileURL = projectDir.appendingPathComponent("session.jsonl")
        try lines.write(to: fileURL, atomically: true, encoding: .utf8)

        let parser = JSONLParser(claudeDir: tempDir)
        let messages = try parser.parseRecentSessions()

        XCTAssertEqual(messages.count, 1)
        XCTAssertEqual(messages[0].usage.outputTokens, 50)
    }

    func testParseRecentSessions_deduplicatesByMessageID_keepsLastWhenNoStopReason() throws {
        let projectDir = tempDir.appendingPathComponent("test-project")
        try FileManager.default.createDirectory(at: projectDir, withIntermediateDirectories: true)

        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let timestamp = formatter.string(from: Date())

        // Same message ID, neither has stop_reason — keep the last occurrence
        let lines = """
        {"type":"assistant","message":{"id":"msg_456","model":"claude-opus-4-6","usage":{"input_tokens":100,"output_tokens":20}},"timestamp":"\(timestamp)"}
        {"type":"assistant","message":{"id":"msg_456","model":"claude-opus-4-6","usage":{"input_tokens":100,"output_tokens":40}},"timestamp":"\(timestamp)"}
        {"type":"assistant","message":{"id":"msg_456","model":"claude-opus-4-6","usage":{"input_tokens":100,"output_tokens":60}},"timestamp":"\(timestamp)"}
        """

        let fileURL = projectDir.appendingPathComponent("session.jsonl")
        try lines.write(to: fileURL, atomically: true, encoding: .utf8)

        let parser = JSONLParser(claudeDir: tempDir)
        let messages = try parser.parseRecentSessions()

        XCTAssertEqual(messages.count, 1)
        XCTAssertEqual(messages[0].usage.outputTokens, 60)
    }

    func testParseRecentSessions_deduplication_differentIDsKeptSeparately() throws {
        let projectDir = tempDir.appendingPathComponent("test-project")
        try FileManager.default.createDirectory(at: projectDir, withIntermediateDirectories: true)

        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let timestamp = formatter.string(from: Date())

        // Two different message IDs — both should be kept
        let lines = """
        {"type":"assistant","message":{"id":"msg_aaa","model":"claude-opus-4-6","usage":{"input_tokens":100,"output_tokens":50},"stop_reason":"end_turn"},"timestamp":"\(timestamp)"}
        {"type":"assistant","message":{"id":"msg_bbb","model":"claude-opus-4-6","usage":{"input_tokens":200,"output_tokens":100},"stop_reason":"tool_use"},"timestamp":"\(timestamp)"}
        """

        let fileURL = projectDir.appendingPathComponent("session.jsonl")
        try lines.write(to: fileURL, atomically: true, encoding: .utf8)

        let parser = JSONLParser(claudeDir: tempDir)
        let messages = try parser.parseRecentSessions()

        XCTAssertEqual(messages.count, 2)
        let totalOutput = messages.reduce(0) { $0 + $1.usage.outputTokens }
        XCTAssertEqual(totalOutput, 150)
    }

    func testParseRecentSessions_deduplication_stopReasonPreferredOverLaterChunk() throws {
        let projectDir = tempDir.appendingPathComponent("test-project")
        try FileManager.default.createDirectory(at: projectDir, withIntermediateDirectories: true)

        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let timestamp = formatter.string(from: Date())

        // stop_reason entry appears first, then another chunk without stop_reason appears later
        // The entry with stop_reason should be kept
        let lines = """
        {"type":"assistant","message":{"id":"msg_xyz","model":"claude-opus-4-6","usage":{"input_tokens":100,"output_tokens":50},"stop_reason":"end_turn"},"timestamp":"\(timestamp)"}
        {"type":"assistant","message":{"id":"msg_xyz","model":"claude-opus-4-6","usage":{"input_tokens":100,"output_tokens":30}},"timestamp":"\(timestamp)"}
        """

        let fileURL = projectDir.appendingPathComponent("session.jsonl")
        try lines.write(to: fileURL, atomically: true, encoding: .utf8)

        let parser = JSONLParser(claudeDir: tempDir)
        let messages = try parser.parseRecentSessions()

        XCTAssertEqual(messages.count, 1)
        // The stop_reason entry (output_tokens=50) should be kept, not the later chunk without stop_reason
        XCTAssertEqual(messages[0].usage.outputTokens, 50)
    }

    func testParseRecentSessions_messagesWithoutID_notDeduplicated() throws {
        let projectDir = tempDir.appendingPathComponent("test-project")
        try FileManager.default.createDirectory(at: projectDir, withIntermediateDirectories: true)

        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let timestamp = formatter.string(from: Date())

        // Messages without an "id" field should all be kept
        let lines = """
        {"type":"assistant","message":{"model":"claude-opus-4-6","usage":{"input_tokens":100,"output_tokens":50}},"timestamp":"\(timestamp)"}
        {"type":"assistant","message":{"model":"claude-opus-4-6","usage":{"input_tokens":200,"output_tokens":100}},"timestamp":"\(timestamp)"}
        """

        let fileURL = projectDir.appendingPathComponent("session.jsonl")
        try lines.write(to: fileURL, atomically: true, encoding: .utf8)

        let parser = JSONLParser(claudeDir: tempDir)
        let messages = try parser.parseRecentSessions()

        XCTAssertEqual(messages.count, 2)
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
