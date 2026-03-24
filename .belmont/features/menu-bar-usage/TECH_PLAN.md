# Technical Plan: Menu Bar Usage Viewer

> **Master Tech Plan**: See `.belmont/TECH_PLAN.md` for stack, conventions, and cross-cutting architecture decisions.

## Overview
A SwiftUI `MenuBarExtra` app that parses Claude Code's local JSONL session files to display token usage in a 5-hour rolling window and 7-day period, with per-model breakdown. Uses SF Symbol `bolt.fill` as the menu bar icon.

## PRD Task Mapping
| Code Section                          | Relevant PRD Tasks | Priority |
|---------------------------------------|--------------------|----------|
| Package.swift + Info.plist + build.sh | P0-1               | CRITICAL |
| Sources/ClaudeUsage/JSONLParser.swift | P0-2               | CRITICAL |
| Sources/ClaudeUsage/UsageModels.swift | P0-2               | CRITICAL |
| Sources/ClaudeUsage/UsageViewModel.swift | P0-2, P0-3, P0-5 | CRITICAL |
| Sources/ClaudeUsage/ClaudeUsageApp.swift | P0-1, P0-3      | CRITICAL |
| Sources/ClaudeUsage/ContentView.swift | P0-3, P0-4, P0-5, P0-6 | CRITICAL |
| Sources/ClaudeUsage/Constants.swift   | P0-2, P0-4        | CRITICAL |
| Tests/                                | P1-7               | HIGH     |
| build.sh                              | P1-8               | HIGH     |

---

## File Structure
```
Sources/
└── ClaudeUsage/
    ├── ClaudeUsageApp.swift       # @main, MenuBarExtra with bolt.fill icon (Tasks: P0-1, P0-3)
    ├── ContentView.swift          # Popover: loading/data/error states + quit (Tasks: P0-3, P0-4, P0-5, P0-6)
    ├── UsageViewModel.swift       # @Observable, loads + aggregates usage data (Tasks: P0-2, P0-3, P0-5)
    ├── JSONLParser.swift          # Reads and parses JSONL files from ~/.claude (Tasks: P0-2)
    ├── UsageModels.swift          # TokenUsage, SessionMessage, AggregatedUsage types (Tasks: P0-2)
    └── Constants.swift            # File paths, plan limits, model names (Tasks: P0-2, P0-4)
Tests/
└── ClaudeUsageTests/
    ├── JSONLParserTests.swift     # JSONL parsing edge cases
    └── UsageAggregationTests.swift # Time window aggregation logic
```

---

## Design Tokens (from SF Symbols + System)
- **Menu bar icon**: `bolt.fill` (SF Symbol)
- **Colors**: System colors only — `.primary`, `.secondary`, `.accentColor`
- **Typography**: System defaults — `.headline`, `.subheadline`, `.caption`, `.monospaced` for numbers
- **Spacing**: Standard SwiftUI spacing (8, 12, 16pt)
- **Popover size**: 360w x 420h (approximate, auto-sizes to content)
- **Dark/Light mode**: Automatic via system colors

---

## Component Specifications

### ClaudeUsageApp.swift
**PRD Tasks**: P0-1, P0-3

```swift
@main
struct ClaudeUsageApp: App {
    @State private var viewModel = UsageViewModel()

    var body: some Scene {
        MenuBarExtra("Claude Usage", systemImage: "bolt.fill") {
            ContentView(viewModel: viewModel)
        }
        .menuBarExtraStyle(.window)
    }
}
```

**Notes**: `@main` attribute means NO `main.swift` file. The `.window` style gives a popover that can hold arbitrary SwiftUI content.

---

### ContentView.swift
**PRD Tasks**: P0-3, P0-4, P0-5, P0-6

The main popover view with three states:

```swift
struct ContentView: View {
    @Bindable var viewModel: UsageViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            Text("Claude Code Usage").font(.headline)

            // Content based on state
            switch viewModel.state {
            case .loading:
                ProgressView("Loading usage data...")
            case .loaded(let usage):
                UsageDataView(usage: usage)  // extracted subview
            case .error(let message):
                ErrorView(message: message)  // extracted subview
            }

            Divider()

            // Quit button
            Button("Quit") { NSApplication.shared.terminate(nil) }
        }
        .padding()
        .frame(width: 360)
        .task { await viewModel.loadUsage() }
    }
}
```

**Subviews within ContentView.swift:**

**UsageDataView** — Displays the aggregated usage:
- Section: "Last 5 Hours" with per-model token breakdown
- Section: "Last 7 Days" with per-model token breakdown
- Each model row: model name (left), token count (right, monospaced)
- Total row in bold at bottom of each section

**ErrorView** — Shows error message:
- Icon: `exclamationmark.triangle.fill` (SF Symbol)
- Error text in `.secondary` color
- "Try Again" button that re-triggers `loadUsage()`

**Styling Notes**:
- Use `GroupBox` or simple `VStack` with `Divider` between sections
- Token counts right-aligned with `.monospaced()` modifier
- Model names use `.secondary` foreground
- Totals in `.bold()`

---

### UsageViewModel.swift
**PRD Tasks**: P0-2, P0-3, P0-5

```swift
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
```

**State Management**: Single `@Observable` class. The `.task` modifier on ContentView calls `loadUsage()` each time the popover appears, giving fresh data on every open.

**Error Handling**: Catches all errors from file I/O and JSON parsing, surfaces as user-friendly string in `.error` state.

---

### JSONLParser.swift
**PRD Tasks**: P0-2

Core logic for reading Claude Code's local data:

```swift
struct JSONLParser {
    let claudeDir: URL  // defaults to ~/.claude

    func parseRecentSessions(within timeWindow: TimeInterval = 7 * 24 * 3600) -> [SessionMessage] {
        // 1. Scan ~/.claude/projects/ for subdirectories
        // 2. Find *.jsonl files modified within timeWindow
        // 3. For each file, read line-by-line
        // 4. Decode JSON, extract messages with "usage" objects
        // 5. Filter by timestamp within window
        // 6. Return array of SessionMessage
    }
}
```

**JSONL line format** (what we parse from each line):
```json
{
  "type": "assistant",
  "message": { ... },
  "usage": {
    "input_tokens": 1234,
    "output_tokens": 567,
    "cache_creation_input_tokens": 0,
    "cache_read_input_tokens": 890
  },
  "model": "claude-opus-4-6-20250320",
  "timestamp": "2026-03-24T10:30:00.000Z"
}
```

**Key implementation details:**
- Use `FileManager` to enumerate directories and files
- Check file modification date (`attributesOfItem`) before reading — skip files older than 7 days
- Read files with `String(contentsOf:encoding:)`, split by newline
- Decode each line with `JSONDecoder` — skip lines that fail to decode (non-assistant messages, metadata lines)
- Extract `model`, `timestamp`, and `usage` fields

**Performance**: For the 7-day window, we may need to read dozens of files. File modification date pre-filtering keeps this fast. Parsing is synchronous but runs on a background task via `async`.

---

### UsageModels.swift
**PRD Tasks**: P0-2

```swift
/// Raw usage data from a single JSONL message
struct TokenUsage: Codable {
    let inputTokens: Int
    let outputTokens: Int
    let cacheCreationInputTokens: Int?
    let cacheReadInputTokens: Int?

    enum CodingKeys: String, CodingKey {
        case inputTokens = "input_tokens"
        case outputTokens = "output_tokens"
        case cacheCreationInputTokens = "cache_creation_input_tokens"
        case cacheReadInputTokens = "cache_read_input_tokens"
    }
}

/// A parsed message from a JSONL file
struct SessionMessage {
    let model: String
    let timestamp: Date
    let usage: TokenUsage
}

/// Aggregated usage for display
struct AggregatedUsage {
    let fiveHourWindow: WindowUsage
    let sevenDayWindow: WindowUsage
}

/// Usage within a time window, broken down by model
struct WindowUsage {
    let modelBreakdown: [ModelUsage]  // sorted by total tokens desc
    let totalInput: Int
    let totalOutput: Int
}

/// Per-model token counts
struct ModelUsage {
    let modelName: String        // display name like "Opus 4.6", "Sonnet 4.6"
    let inputTokens: Int
    let outputTokens: Int
    let cacheReadTokens: Int
    let cacheCreationTokens: Int
    var totalTokens: Int { inputTokens + outputTokens }
}
```

---

### Constants.swift
**PRD Tasks**: P0-2, P0-4

```swift
enum Constants {
    static let claudeBaseDir = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent(".claude")
    static let projectsDir = claudeBaseDir.appendingPathComponent("projects")

    static let fiveHourWindow: TimeInterval = 5 * 3600
    static let sevenDayWindow: TimeInterval = 7 * 24 * 3600

    /// Map raw model IDs to display names
    static let modelDisplayNames: [String: String] = [
        "claude-opus-4-6-20250320": "Opus 4.6",
        "claude-sonnet-4-6-20250514": "Sonnet 4.6",
        "claude-haiku-4-5-20251001": "Haiku 4.5",
        // Add more as needed; unknown models show raw ID
    ]
}
```

---

## API Integration
No external API calls. All data sourced from local filesystem.

### Data Types
See `UsageModels.swift` above — `TokenUsage` (Codable) maps directly to the JSONL `usage` object.

---

## Existing Components to Reuse
| Component | Location | Usage |
|-----------|----------|-------|
| N/A | N/A | Greenfield project — no existing components |

---

## State Management
- **Server state**: N/A (no server)
- **Client state**: Single `@Observable` view model with a tri-state enum (loading/loaded/error)
- **Data flow**: `ContentView.task` -> `UsageViewModel.loadUsage()` -> `JSONLParser` -> file system
- **Refresh**: Data reloads every time the popover opens (via `.task` modifier)

---

## Verification Checklist

### Per-Component Checks
- [ ] Menu bar icon appears (bolt.fill)
- [ ] No dock icon (LSUIElement=true in Info.plist)
- [ ] Popover opens on icon click
- [ ] Loading spinner shows while parsing files
- [ ] 5-hour window usage displays correctly with per-model breakdown
- [ ] 7-day window usage displays correctly with per-model breakdown
- [ ] Token counts are formatted for readability (e.g., "12.3K")
- [ ] Error state shows when no data found or files unreadable
- [ ] "Try Again" button works in error state
- [ ] Quit button terminates the app
- [ ] Popover dismisses when clicking outside (`.transient` behavior)
- [ ] Works in both light and dark mode (system colors)

### Unit Tests
- [ ] JSONL parser correctly extracts usage from valid lines
- [ ] JSONL parser handles malformed lines gracefully (skip, don't crash)
- [ ] JSONL parser handles empty files
- [ ] Time window aggregation correctly filters by timestamp
- [ ] Per-model grouping works with multiple models
- [ ] Token formatting produces expected strings

### Commands
```bash
# Build
swift build

# Test
swift test

# Build release + bundle
./build.sh

# Run
open ClaudeUsage.app
```

---

## Edge Cases
| Scenario | Handling |
|----------|----------|
| No `~/.claude/projects/` directory | Show error: "Claude Code data directory not found" |
| Directory exists but no JSONL files | Show error: "No usage data found" |
| JSONL files exist but no recent data | Show zero usage for both windows |
| Malformed JSONL lines | Skip silently, parse what we can |
| Very large JSONL files | Pre-filter by file modification date; read line-by-line (not load entire file into memory) |
| Unknown model ID in JSONL | Display raw model ID string |
| Popover opened while already loading | `.task` handles this — SwiftUI cancels previous task |
| Permissions error reading files | Show error: "Cannot read Claude Code data — check permissions" |

---

## Implementation Order
1. **P0 — M1: App Shell and Data Layer**
   - P0-1: Create Package.swift, Info.plist, build.sh, ClaudeUsageApp.swift (menu bar icon appears)
   - P0-2: Implement UsageModels.swift, JSONLParser.swift, Constants.swift, UsageViewModel.swift (data pipeline works)

2. **P0 — M2: Dropdown UI**
   - P0-3: ContentView.swift with loading state (spinner shows on open)
   - P0-4: UsageDataView subview (5-hour + 7-day display with per-model breakdown)
   - P0-5: ErrorView subview (error message + retry button)
   - P0-6: Quit button with divider

3. **P1 — M3: Polish and Distribution**
   - P1-7: Dark/light mode testing, popover behavior, icon refinement
   - P1-8: build.sh produces .app bundle, ad-hoc signing

---

## Notes for Implementing Agent
- This is a greenfield Swift project — no existing code to reference
- Use `@main` on the App struct, do NOT create a `main.swift` file (they conflict)
- `MenuBarExtra` with `.menuBarExtraStyle(.window)` is the key API
- JSONL files use snake_case keys — use `CodingKeys` enum for Swift's camelCase mapping
- The `type` field in JSONL lines identifies message types — we only care about lines with a `usage` object
- SF Symbol `bolt.fill` for the menu bar icon
- No external dependencies — Foundation and SwiftUI only
- Build with `swift build -c release`, then wrap binary in .app bundle
- Test JSONL parsing with mock data files in Tests/
- Skills to load: none needed (pure Swift, no web frameworks)
