import XCTest
@testable import ClaudeUsage

final class AnthropicAPIClientTests: XCTestCase {
    func testParseRateLimitHeaders_5hAnd7dWindows() {
        let headers: [AnyHashable: Any] = [
            "anthropic-ratelimit-unified-5h-utilization": "0.39",
            "anthropic-ratelimit-unified-5h-reset": "1711800000",
            "anthropic-ratelimit-unified-7d-utilization": "0.12",
            "anthropic-ratelimit-unified-7d-reset": "1712300000",
            "anthropic-ratelimit-unified-status": "allowed",
        ]

        let data = AnthropicAPIClient.parseRateLimitHeaders(headers)

        XCTAssertEqual(data.windows.count, 2)

        let sessionWindow = data.windows.first { $0.windowType == .session }
        XCTAssertNotNil(sessionWindow)
        XCTAssertEqual(sessionWindow?.displayName, "Current session")
        XCTAssertEqual(sessionWindow!.utilization, 39.0, accuracy: 0.01)
        XCTAssertEqual(sessionWindow?.resetsAt, Date(timeIntervalSince1970: 1711800000))

        let weeklyWindow = data.windows.first { $0.windowType == .weekly }
        XCTAssertNotNil(weeklyWindow)
        XCTAssertEqual(weeklyWindow?.displayName, "Current week (all models)")
        XCTAssertEqual(weeklyWindow!.utilization, 12.0, accuracy: 0.01)
        XCTAssertEqual(weeklyWindow?.resetsAt, Date(timeIntervalSince1970: 1712300000))

        XCTAssertEqual(data.status, .allowed)
        XCTAssertNil(data.overageDisabledReason)
    }

    func testParseRateLimitHeaders_withOverage() {
        let headers: [AnyHashable: Any] = [
            "anthropic-ratelimit-unified-5h-utilization": "1.0",
            "anthropic-ratelimit-unified-5h-reset": "1711800000",
            "anthropic-ratelimit-unified-overage-reset": "1711900000",
            "anthropic-ratelimit-unified-overage-status": "active",
            "anthropic-ratelimit-unified-status": "allowed_warning",
        ]

        let data = AnthropicAPIClient.parseRateLimitHeaders(headers)

        let overageWindow = data.windows.first { $0.windowType == .overage }
        XCTAssertNotNil(overageWindow)
        XCTAssertEqual(overageWindow?.displayName, "Extra usage")
        XCTAssertEqual(overageWindow!.utilization, 100.0, accuracy: 0.01)

        XCTAssertEqual(data.status, .allowedWarning)
    }

    func testParseRateLimitHeaders_emptyHeaders() {
        let headers: [AnyHashable: Any] = [:]
        let data = AnthropicAPIClient.parseRateLimitHeaders(headers)

        XCTAssertTrue(data.windows.isEmpty)
        XCTAssertNil(data.status)
        XCTAssertNil(data.overageDisabledReason)
    }

    func testParseRateLimitHeaders_caseInsensitive() {
        let headers: [AnyHashable: Any] = [
            "Anthropic-Ratelimit-Unified-5h-Utilization": "0.50",
            "Anthropic-Ratelimit-Unified-5h-Reset": "1711800000",
        ]

        let data = AnthropicAPIClient.parseRateLimitHeaders(headers)

        XCTAssertEqual(data.windows.count, 1)
        XCTAssertEqual(data.windows.first!.utilization, 50.0, accuracy: 0.01)
    }

    func testParseRateLimitHeaders_overageDisabledReason() {
        let headers: [AnyHashable: Any] = [
            "anthropic-ratelimit-unified-overage-disabled-reason": "out_of_credits",
        ]

        let data = AnthropicAPIClient.parseRateLimitHeaders(headers)
        XCTAssertEqual(data.overageDisabledReason, "out_of_credits")
    }

    func testParseRateLimitHeaders_unknownWindow() {
        let headers: [AnyHashable: Any] = [
            "anthropic-ratelimit-unified-sonnet-utilization": "0.75",
            "anthropic-ratelimit-unified-sonnet-reset": "1711800000",
        ]

        let data = AnthropicAPIClient.parseRateLimitHeaders(headers)

        let otherWindow = data.windows.first { $0.windowType == .other }
        XCTAssertNotNil(otherWindow)
        XCTAssertEqual(otherWindow?.displayName, "sonnet")
        XCTAssertEqual(otherWindow!.utilization, 75.0, accuracy: 0.01)
    }

    func testAPIErrorDescriptions() {
        XCTAssertNotNil(APIError.tokenExpired.errorDescription)
        XCTAssertNotNil(APIError.rateLimited.errorDescription)
        XCTAssertNotNil(APIError.serverError(500).errorDescription)
        XCTAssertNotNil(APIError.networkError("timeout").errorDescription)
        XCTAssertNotNil(APIError.invalidResponse.errorDescription)
    }

    func testAPIConstants() {
        XCTAssertEqual(Constants.anthropicAPIURL.absoluteString, "https://api.anthropic.com/v1/messages")
        XCTAssertEqual(Constants.anthropicVersion, "2023-06-01")
        XCTAssertEqual(Constants.prefetchModel, "claude-haiku-4-5-20251001")
        XCTAssertEqual(Constants.cacheDuration, 60.0)
    }
}
