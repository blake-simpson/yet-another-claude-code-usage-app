import SwiftUI

struct ContentView: View {
    let viewModel: UsageViewModel

    var body: some View {
        VStack(spacing: 12) {
            switch viewModel.state {
            case .loading:
                ProgressView("Loading usage data...")
                    .padding()
            case .loaded(let usage):
                Text("Usage data loaded")
                    .font(.headline)
                Text("Total input: \(usage.fiveHourWindow.totalInput) tokens")
                    .font(.caption)
            case .error(let message):
                Text("Error: \(message)")
                    .foregroundColor(.red)
                    .padding()
            }

            Divider()

            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
        }
        .padding()
        .frame(minWidth: 280)
        .task {
            await viewModel.loadUsage()
        }
    }
}
