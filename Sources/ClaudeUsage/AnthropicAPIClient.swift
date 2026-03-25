import Foundation

enum APIError: Error, LocalizedError {
    case tokenExpired
    case rateLimited
    case serverError(Int)
    case networkError(String)
    case invalidResponse

    var errorDescription: String? {
        switch self {
        case .tokenExpired:
            return "OAuth token expired \u{2014} please re-login to Claude Code."
        case .rateLimited:
            return "Rate limited \u{2014} try again in a moment."
        case .serverError(let code):
            return "Anthropic API error (HTTP \(code)) \u{2014} try again later."
        case .networkError(let message):
            return "Network error: \(message)"
        case .invalidResponse:
            return "Invalid response from Anthropic API."
        }
    }
}

struct AnthropicAPIClient {
    let token: String

    func fetchRateLimits() async throws -> RateLimitData {
        var request = URLRequest(url: Constants.anthropicAPIURL)
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue(Constants.anthropicVersion, forHTTPHeaderField: "anthropic-version")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body: [String: Any] = [
            "model": Constants.prefetchModel,
            "max_tokens": 1,
            "messages": [
                ["role": "user", "content": "."],
            ],
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let response: URLResponse
        do {
            (_, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw APIError.networkError(error.localizedDescription)
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }

        switch httpResponse.statusCode {
        case 200 ..< 300:
            break
        case 401:
            throw APIError.tokenExpired
        case 429:
            throw APIError.rateLimited
        default:
            if httpResponse.statusCode >= 500 {
                throw APIError.serverError(httpResponse.statusCode)
            }
            throw APIError.serverError(httpResponse.statusCode)
        }

        return Self.parseRateLimitHeaders(httpResponse.allHeaderFields)
    }

    static func parseRateLimitHeaders(_ headers: [AnyHashable: Any]) -> RateLimitData {
        let normalizedHeaders = Dictionary(
            uniqueKeysWithValues: headers.compactMap { key, value -> (String, String)? in
                guard let keyStr = key as? String,
                    let valueStr = value as? String
                else { return nil }
                return (keyStr.lowercased(), valueStr)
            }
        )

        let prefix = "anthropic-ratelimit-unified-"
        var windows: [RateLimitWindow] = []

        // Parse 5-hour session window
        if let utilStr = normalizedHeaders["\(prefix)5h-utilization"],
            let utilization = Double(utilStr),
            let resetStr = normalizedHeaders["\(prefix)5h-reset"],
            let resetEpoch = TimeInterval(resetStr)
        {
            windows.append(
                RateLimitWindow(
                    displayName: "Current session",
                    utilization: utilization * 100,
                    resetsAt: Date(timeIntervalSince1970: resetEpoch),
                    windowType: .session
                ))
        }

        // Parse 7-day weekly window
        if let utilStr = normalizedHeaders["\(prefix)7d-utilization"],
            let utilization = Double(utilStr),
            let resetStr = normalizedHeaders["\(prefix)7d-reset"],
            let resetEpoch = TimeInterval(resetStr)
        {
            windows.append(
                RateLimitWindow(
                    displayName: "Current week (all models)",
                    utilization: utilization * 100,
                    resetsAt: Date(timeIntervalSince1970: resetEpoch),
                    windowType: .weekly
                ))
        }

        // Parse overage window
        if let resetStr = normalizedHeaders["\(prefix)overage-reset"],
            let resetEpoch = TimeInterval(resetStr)
        {
            let overageStatus = normalizedHeaders["\(prefix)overage-status"] ?? ""
            let utilization: Double = overageStatus == "active" ? 100.0 : 0.0
            windows.append(
                RateLimitWindow(
                    displayName: "Extra usage",
                    utilization: utilization,
                    resetsAt: Date(timeIntervalSince1970: resetEpoch),
                    windowType: .overage
                ))
        }

        // Discover any additional utilization windows not yet handled
        let knownPrefixes = [
            "\(prefix)5h-", "\(prefix)7d-", "\(prefix)overage-",
            "\(prefix)status", "\(prefix)reset", "\(prefix)representative-claim",
            "\(prefix)fallback",
        ]

        for (key, value) in normalizedHeaders where key.hasPrefix(prefix) {
            let isKnown = knownPrefixes.contains { key.hasPrefix($0) }
            if !isKnown && key.hasSuffix("-utilization") {
                if let utilization = Double(value) {
                    let windowName = key
                        .replacingOccurrences(of: prefix, with: "")
                        .replacingOccurrences(of: "-utilization", with: "")
                    let resetKey = key.replacingOccurrences(
                        of: "-utilization", with: "-reset")
                    let resetDate: Date
                    if let resetStr = normalizedHeaders[resetKey],
                        let resetEpoch = TimeInterval(resetStr)
                    {
                        resetDate = Date(timeIntervalSince1970: resetEpoch)
                    } else {
                        resetDate = Date()
                    }
                    windows.append(
                        RateLimitWindow(
                            displayName: windowName,
                            utilization: utilization * 100,
                            resetsAt: resetDate,
                            windowType: .other
                        ))
                }
            }
        }

        // Parse overall status
        let statusStr = normalizedHeaders["\(prefix)status"]
        let status = statusStr.flatMap { RateLimitStatus(rawValue: $0) }

        let overageDisabledReason = normalizedHeaders["\(prefix)overage-disabled-reason"]

        return RateLimitData(
            windows: windows,
            status: status,
            overageDisabledReason: overageDisabledReason,
            fetchedAt: Date()
        )
    }
}
