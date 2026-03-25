import SwiftUI

struct RateLimitBarView: View {
    let window: RateLimitWindow

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            // Row 1: Title + percentage
            HStack {
                Text(window.displayName)
                    .font(.headline)
                Spacer()
                Text("\(Int(window.utilization))% used")
                    .font(.body)
                    .foregroundStyle(.secondary)
            }

            // Row 2: Progress bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.secondary.opacity(0.2))
                        .frame(height: 8)
                    Capsule()
                        .fill(Color.accentColor)
                        .frame(width: geo.size.width * min(window.utilization / 100, 1.0), height: 8)
                }
            }
            .frame(height: 8)

            // Row 3: Reset time
            Text(window.resetDescription)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}
