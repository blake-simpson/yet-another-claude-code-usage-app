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
}
