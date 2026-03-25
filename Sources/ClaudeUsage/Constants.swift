import Foundation

enum Constants {
    static let keychainService = "Claude Code-credentials"

    static let anthropicAPIURL = URL(string: "https://api.anthropic.com/v1/messages")!
    static let anthropicVersion = "2023-06-01"
    static let prefetchModel = "claude-haiku-4-5-20251001"
    static let cacheDuration: TimeInterval = 60
}
