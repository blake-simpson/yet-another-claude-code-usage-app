import Foundation

enum UsageAggregator {
    static func aggregate(_ messages: [SessionMessage]) -> AggregatedUsage {
        let now = Date()
        let fiveHourCutoff = now.addingTimeInterval(-Constants.fiveHourWindow)
        let sevenDayCutoff = now.addingTimeInterval(-Constants.sevenDayWindow)

        let fiveHourMessages = messages.filter { $0.timestamp >= fiveHourCutoff }
        let sevenDayMessages = messages.filter { $0.timestamp >= sevenDayCutoff }

        return AggregatedUsage(
            fiveHourWindow: aggregateWindow(fiveHourMessages),
            sevenDayWindow: aggregateWindow(sevenDayMessages)
        )
    }

    private static func aggregateWindow(_ messages: [SessionMessage]) -> WindowUsage {
        var modelMap: [String: (input: Int, output: Int, cacheRead: Int, cacheCreation: Int)] = [:]

        for msg in messages {
            let key = msg.model
            var current = modelMap[key] ?? (input: 0, output: 0, cacheRead: 0, cacheCreation: 0)
            current.input += msg.usage.inputTokens
            current.output += msg.usage.outputTokens
            current.cacheRead += msg.usage.cacheReadInputTokens ?? 0
            current.cacheCreation += msg.usage.cacheCreationInputTokens ?? 0
            modelMap[key] = current
        }

        let breakdown = modelMap.map { key, value in
            ModelUsage(
                modelName: Constants.modelDisplayNames[key] ?? key,
                inputTokens: value.input,
                outputTokens: value.output,
                cacheReadTokens: value.cacheRead,
                cacheCreationTokens: value.cacheCreation
            )
        }.sorted { $0.totalTokens > $1.totalTokens }

        let totalInput = breakdown.reduce(0) { $0 + $1.inputTokens }
        let totalOutput = breakdown.reduce(0) { $0 + $1.outputTokens }

        return WindowUsage(
            modelBreakdown: breakdown,
            totalInput: totalInput,
            totalOutput: totalOutput
        )
    }
}
