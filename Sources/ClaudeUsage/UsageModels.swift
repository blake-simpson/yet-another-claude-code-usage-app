import Foundation

struct TokenUsage: Codable {
    let inputTokens: Int
    let outputTokens: Int
    let cacheCreationInputTokens: Int?
    let cacheReadInputTokens: Int?

    enum CodingKeys: String, CodingKey {
        case inputTokens = "input_tokens"
        case outputTokens = "output_tokens"
        case cacheCreationInputTokens = "cache_creation_input_tokens"
        case cacheReadInputTokens = "cache_read_input_tokens"
    }
}

struct SessionMessage {
    let model: String
    let timestamp: Date
    let usage: TokenUsage
}

struct AggregatedUsage {
    let fiveHourWindow: WindowUsage
    let sevenDayWindow: WindowUsage
}

struct WindowUsage {
    let modelBreakdown: [ModelUsage]
    let totalInput: Int
    let totalOutput: Int
}

struct ModelUsage {
    let modelName: String
    let inputTokens: Int
    let outputTokens: Int
    let cacheReadTokens: Int
    let cacheCreationTokens: Int
    var totalTokens: Int { inputTokens + outputTokens }
}
