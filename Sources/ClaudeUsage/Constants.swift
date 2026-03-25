import Foundation

enum Constants {
    static let claudeBaseDir = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent(".claude")
    static let projectsDir = claudeBaseDir.appendingPathComponent("projects")

    static let fiveHourWindow: TimeInterval = 5 * 3600
    static let sevenDayWindow: TimeInterval = 7 * 24 * 3600

    static let modelDisplayNames: [String: String] = [
        "claude-opus-4-6": "Opus 4.6",
        "claude-sonnet-4-6": "Sonnet 4.6",
        "claude-haiku-4-5": "Haiku 4.5",
    ]

    static let keychainService = "Claude Code-credentials"

    static let anthropicAPIURL = URL(string: "https://api.anthropic.com/v1/messages")!
    static let anthropicVersion = "2023-06-01"
    static let prefetchModel = "claude-haiku-4-5-20251001"
    static let cacheDuration: TimeInterval = 60
}
