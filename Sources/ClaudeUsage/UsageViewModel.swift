import Foundation
import SwiftUI

@Observable
class UsageViewModel {
    enum State {
        case loading
        case loaded(RateLimitData)
        case error(String)
    }

    var state: State = .loading
    private var cachedData: RateLimitData?

    func loadUsage() async {
        if let cached = cachedData, cached.isCacheValid {
            state = .loaded(cached)
            return
        }
        state = .loading
        do {
            let token = try KeychainReader.readOAuthToken()
            let client = AnthropicAPIClient(token: token)
            let data = try await client.fetchRateLimits()
            cachedData = data
            state = .loaded(data)
        } catch {
            state = .error(error.localizedDescription)
        }
    }
}
