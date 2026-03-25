import XCTest
@testable import ClaudeUsage

final class RateLimitModelsTests: XCTestCase {
    func testRateLimitWindowResetDescriptionToday() {
        let calendar = Calendar.current
        var components = calendar.dateComponents(in: .current, from: Date())
        components.hour = 14
        components.minute = 30
        components.second = 0
        let todayDate = calendar.date(from: components)!

        let window = RateLimitWindow(
            displayName: "Current session",
            utilization: 39.0,
            resetsAt: todayDate,
            windowType: .session
        )

        XCTAssertTrue(window.resetDescription.hasPrefix("Resets "))
        // Today's reset should NOT contain month/day
        XCTAssertFalse(window.resetDescription.contains(" at "))
    }

    func testRateLimitWindowResetDescriptionFutureDay() {
        let futureDate = Calendar.current.date(byAdding: .day, value: 3, to: Date())!

        let window = RateLimitWindow(
            displayName: "Current week (all models)",
            utilization: 12.0,
            resetsAt: futureDate,
            windowType: .weekly
        )

        XCTAssertTrue(window.resetDescription.hasPrefix("Resets "))
        // Future day reset should contain "at"
        XCTAssertTrue(window.resetDescription.contains(" at "))
    }

    func testRateLimitDataCacheValid() {
        let data = RateLimitData(
            windows: [],
            status: .allowed,
            overageDisabledReason: nil,
            fetchedAt: Date()
        )

        XCTAssertTrue(data.isCacheValid)
    }

    func testRateLimitDataCacheExpired() {
        let data = RateLimitData(
            windows: [],
            status: .allowed,
            overageDisabledReason: nil,
            fetchedAt: Date().addingTimeInterval(-120)
        )

        XCTAssertFalse(data.isCacheValid)
    }

    func testWindowTypeRawValues() {
        XCTAssertEqual(WindowType.session.rawValue, "session")
        XCTAssertEqual(WindowType.weekly.rawValue, "weekly")
        XCTAssertEqual(WindowType.overage.rawValue, "overage")
        XCTAssertEqual(WindowType.other.rawValue, "other")
    }

    func testRateLimitStatusRawValues() {
        XCTAssertEqual(RateLimitStatus.allowed.rawValue, "allowed")
        XCTAssertEqual(RateLimitStatus.allowedWarning.rawValue, "allowed_warning")
        XCTAssertEqual(RateLimitStatus.rejected.rawValue, "rejected")
    }

    func testRateLimitWindowIdentifiable() {
        let w1 = RateLimitWindow(
            displayName: "Test", utilization: 50, resetsAt: Date(), windowType: .session
        )
        let w2 = RateLimitWindow(
            displayName: "Test", utilization: 50, resetsAt: Date(), windowType: .session
        )

        // Each window gets a unique UUID
        XCTAssertNotEqual(w1.id, w2.id)
    }
}
