import Foundation
import SwiftUI

@Observable
class UsageViewModel {
    enum State {
        case loading
        case loaded(AggregatedUsage)
        case error(String)
    }

    var state: State = .loading

    func loadUsage() async {
        state = .loading
        do {
            let parser = JSONLParser()
            let messages = try parser.parseRecentSessions()
            let usage = UsageAggregator.aggregate(messages)
            state = .loaded(usage)
        } catch {
            state = .error(error.localizedDescription)
        }
    }
}
