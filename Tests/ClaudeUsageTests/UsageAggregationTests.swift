import XCTest
@testable import ClaudeUsage

final class UsageAggregationTests: XCTestCase {

    // MARK: - Empty Input

    func testAggregate_emptyMessages_returnsZeros() {
        let result = UsageAggregator.aggregate([])

        XCTAssertEqual(result.fiveHourWindow.totalInput, 0)
        XCTAssertEqual(result.fiveHourWindow.totalOutput, 0)
        XCTAssertTrue(result.fiveHourWindow.modelBreakdown.isEmpty)

        XCTAssertEqual(result.sevenDayWindow.totalInput, 0)
        XCTAssertEqual(result.sevenDayWindow.totalOutput, 0)
        XCTAssertTrue(result.sevenDayWindow.modelBreakdown.isEmpty)
    }

    // MARK: - Single Model Aggregation

    func testAggregate_singleModel_sumsTokens() {
        let now = Date()
        let messages = [
            SessionMessage(
                model: "claude-opus-4-6",
                timestamp: now.addingTimeInterval(-60),
                usage: TokenUsage(inputTokens: 100, outputTokens: 50, cacheCreationInputTokens: 10, cacheReadInputTokens: 20)
            ),
            SessionMessage(
                model: "claude-opus-4-6",
                timestamp: now.addingTimeInterval(-120),
                usage: TokenUsage(inputTokens: 200, outputTokens: 100, cacheCreationInputTokens: 5, cacheReadInputTokens: 15)
            ),
        ]

        let result = UsageAggregator.aggregate(messages)

        XCTAssertEqual(result.fiveHourWindow.totalInput, 300)
        XCTAssertEqual(result.fiveHourWindow.totalOutput, 150)
        XCTAssertEqual(result.fiveHourWindow.modelBreakdown.count, 1)
        XCTAssertEqual(result.fiveHourWindow.modelBreakdown[0].modelName, "Opus 4.6")
        XCTAssertEqual(result.fiveHourWindow.modelBreakdown[0].cacheCreationTokens, 15)
        XCTAssertEqual(result.fiveHourWindow.modelBreakdown[0].cacheReadTokens, 35)
    }

    // MARK: - Multiple Models

    func testAggregate_multipleModels_separatesBreakdown() {
        let now = Date()
        let messages = [
            SessionMessage(
                model: "claude-opus-4-6",
                timestamp: now.addingTimeInterval(-60),
                usage: TokenUsage(inputTokens: 100, outputTokens: 50, cacheCreationInputTokens: nil, cacheReadInputTokens: nil)
            ),
            SessionMessage(
                model: "claude-sonnet-4-6",
                timestamp: now.addingTimeInterval(-120),
                usage: TokenUsage(inputTokens: 200, outputTokens: 100, cacheCreationInputTokens: nil, cacheReadInputTokens: nil)
            ),
        ]

        let result = UsageAggregator.aggregate(messages)

        XCTAssertEqual(result.fiveHourWindow.modelBreakdown.count, 2)
        XCTAssertEqual(result.fiveHourWindow.totalInput, 300)
        XCTAssertEqual(result.fiveHourWindow.totalOutput, 150)

        // Sorted by totalTokens descending — sonnet has 300 total, opus has 150
        XCTAssertEqual(result.fiveHourWindow.modelBreakdown[0].modelName, "Sonnet 4.6")
        XCTAssertEqual(result.fiveHourWindow.modelBreakdown[1].modelName, "Opus 4.6")
    }

    // MARK: - Time Window Filtering

    func testAggregate_timeWindowFiltering() {
        let now = Date()
        let messages = [
            // Within 5-hour window
            SessionMessage(
                model: "claude-opus-4-6",
                timestamp: now.addingTimeInterval(-3600), // 1 hour ago
                usage: TokenUsage(inputTokens: 100, outputTokens: 50, cacheCreationInputTokens: nil, cacheReadInputTokens: nil)
            ),
            // Outside 5-hour window but within 7-day window
            SessionMessage(
                model: "claude-opus-4-6",
                timestamp: now.addingTimeInterval(-24 * 3600), // 1 day ago
                usage: TokenUsage(inputTokens: 200, outputTokens: 100, cacheCreationInputTokens: nil, cacheReadInputTokens: nil)
            ),
        ]

        let result = UsageAggregator.aggregate(messages)

        // 5-hour window should only have the recent message
        XCTAssertEqual(result.fiveHourWindow.totalInput, 100)
        XCTAssertEqual(result.fiveHourWindow.totalOutput, 50)

        // 7-day window should have both
        XCTAssertEqual(result.sevenDayWindow.totalInput, 300)
        XCTAssertEqual(result.sevenDayWindow.totalOutput, 150)
    }

    // MARK: - Unknown Model Names

    func testAggregate_unknownModel_usesRawId() {
        let now = Date()
        let messages = [
            SessionMessage(
                model: "claude-unknown-model",
                timestamp: now.addingTimeInterval(-60),
                usage: TokenUsage(inputTokens: 100, outputTokens: 50, cacheCreationInputTokens: nil, cacheReadInputTokens: nil)
            ),
        ]

        let result = UsageAggregator.aggregate(messages)

        XCTAssertEqual(result.fiveHourWindow.modelBreakdown[0].modelName, "claude-unknown-model")
    }

    // MARK: - ModelUsage totalTokens

    func testModelUsage_totalTokens_computedCorrectly() {
        let modelUsage = ModelUsage(
            modelName: "Test",
            inputTokens: 100,
            outputTokens: 50,
            cacheReadTokens: 20,
            cacheCreationTokens: 10
        )
        XCTAssertEqual(modelUsage.totalTokens, 150)
    }
}
