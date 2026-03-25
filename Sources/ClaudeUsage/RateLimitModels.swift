import Foundation

enum WindowType: String {
    case session
    case weekly
    case overage
    case other
}

struct RateLimitWindow: Identifiable {
    let id = UUID()
    let displayName: String
    let utilization: Double
    let resetsAt: Date
    let windowType: WindowType

    var resetDescription: String {
        let calendar = Calendar.current
        let formatter = DateFormatter()
        formatter.timeZone = .current

        if calendar.isDateInToday(resetsAt) {
            formatter.dateFormat = "h:mm a (zzz)"
            return "Resets \(formatter.string(from: resetsAt))"
        } else {
            formatter.dateFormat = "MMM d 'at' h:mm a (zzz)"
            return "Resets \(formatter.string(from: resetsAt))"
        }
    }
}

enum RateLimitStatus: String {
    case allowed
    case allowedWarning = "allowed_warning"
    case rejected
}

struct RateLimitData {
    let windows: [RateLimitWindow]
    let status: RateLimitStatus?
    let overageDisabledReason: String?
    let fetchedAt: Date

    var isCacheValid: Bool {
        Date().timeIntervalSince(fetchedAt) < Constants.cacheDuration
    }
}
