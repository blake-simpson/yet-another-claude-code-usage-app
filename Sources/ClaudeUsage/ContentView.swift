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
                    .frame(maxWidth: .infinity)
                    .padding()
            case .loaded(let data):
                VStack(alignment: .leading, spacing: 16) {
                    ForEach(data.windows) { window in
                        RateLimitBarView(window: window)
                    }
                }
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
