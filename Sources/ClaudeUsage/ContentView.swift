import SwiftUI

struct ContentView: View {
    let viewModel: UsageViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Claude Code Usage")
                .font(.headline)

            switch viewModel.state {
            case .loading:
                ProgressView("Loading usage data...")
                    .padding()
            case .loaded(let usage):
                UsageDataView(usage: usage)
            case .error(let message):
                ErrorView(message: message) {
                    Task { await viewModel.loadUsage() }
                }
            }

            Divider()

            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
        }
        .padding()
        .frame(width: 360)
        .task {
            await viewModel.loadUsage()
        }
    }
}

struct UsageDataView: View {
    let usage: AggregatedUsage

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            WindowUsageSection(title: "Last 5 Hours", window: usage.fiveHourWindow)
            Divider()
            WindowUsageSection(title: "Last 7 Days", window: usage.sevenDayWindow)
        }
    }
}

struct WindowUsageSection: View {
    let title: String
    let window: WindowUsage

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline)
                .bold()

            ForEach(window.modelBreakdown, id: \.modelName) { model in
                HStack {
                    Text(model.modelName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(formatTokenCount(model.totalTokens))
                        .font(.caption)
                        .monospaced()
                }
            }

            HStack {
                Text("Total")
                    .font(.caption)
                    .bold()
                Spacer()
                Text(formatTokenCount(window.totalInput + window.totalOutput))
                    .font(.caption)
                    .bold()
                    .monospaced()
            }
        }
    }

    private func formatTokenCount(_ count: Int) -> String {
        if count >= 1000 {
            let k = Double(count) / 1000.0
            return String(format: "%.1fK tokens", k)
        }
        return "\(count) tokens"
    }
}

struct ErrorView: View {
    let message: String
    let onRetry: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.largeTitle)
                .foregroundStyle(.orange)

            Text(message)
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Button("Try Again", action: onRetry)
        }
        .padding()
    }
}
