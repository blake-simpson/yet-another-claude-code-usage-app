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
            case .loaded(let data):
                RateLimitDataView(data: data)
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

struct RateLimitDataView: View {
    let data: RateLimitData

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(data.windows) { window in
                VStack(alignment: .leading, spacing: 4) {
                    Text(window.displayName)
                        .font(.subheadline)
                        .bold()
                    HStack {
                        Text(String(format: "%.0f%% used", window.utilization))
                            .font(.caption)
                            .monospaced()
                    }
                    Text(window.resetDescription)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                if window.id != data.windows.last?.id {
                    Divider()
                }
            }
        }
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
