# Milestone: M2 — Dropdown UI

## Status
- **Milestone**: M2: Dropdown UI
- **Git Baseline**: 94e7b776a93bf774fe307331deb794b17a7e3826
- **Created**: 2026-03-25
- **Tasks**:
  - [ ] P0-3: Dropdown UI — Loading State
  - [ ] P0-4: Dropdown UI — Usage Data Display
  - [ ] P0-5: Dropdown UI — Error State
  - [ ] P0-6: Quit Functionality

## Orchestrator Context

### Current Milestone
M2: Dropdown UI — all 4 tasks are incomplete.

### Relevant PRD Context

**Overview**: A macOS menu bar app that shows Claude Code token usage data in a dropdown, so the user can check usage without opening a Claude Code session and running `/usage`.

**Problem Statement**: Checking Claude Code usage currently requires opening a new Claude Code session and typing `/usage`. This is disruptive when you just want a quick glance at your token consumption. A persistent menu bar icon with on-click usage data eliminates this friction entirely.

**Out of Scope**:
- Auto-refresh / background polling (data fetches only on click)
- Historical usage tracking or charting
- Multiple account support
- Windows/Linux support
- Notifications or alerts
- Customizable refresh intervals
- Launch at login (can be added later)

**Task Definitions (verbatim from PRD)**:

#### P0-3: Dropdown UI — Loading State
**Severity**: CRITICAL

**Task Description**:
When the user clicks the menu bar icon, show a dropdown with a loading spinner while data is being fetched.

**Solution**:
Create the dropdown/popover UI that appears on icon click. Show a spinner/loading indicator immediately. Trigger the data fetch.

**Notes**:
- Dropdown should appear directly below the menu bar icon
- Spinner should be visually clear but simple
- Dropdown should be appropriately sized (not too wide, not too narrow)

**Verification**:
- Clicking the icon opens a dropdown
- A spinner is visible while data loads
- Dropdown is positioned correctly below the icon

#### P0-4: Dropdown UI — Usage Data Display
**Severity**: CRITICAL

**Task Description**:
Once usage data is fetched, replace the spinner with formatted usage information.

**Solution**:
Display the usage data in a clean, readable format in the dropdown. Show all relevant fields: tokens used, cost, rate limits, plan information. Format numbers for readability (e.g., commas, currency symbols).

**Notes**:
- Mirror the information shown by `/usage` in Claude Code
- Use clear labels for each data point
- Numbers should be formatted for readability (e.g., "12,345 tokens", "$1.23")
- Keep the layout simple and scannable

**Verification**:
- All usage fields are displayed
- Numbers are properly formatted
- Layout is clean and readable
- Data replaces the spinner after loading

#### P0-5: Dropdown UI — Error State
**Severity**: CRITICAL

**Task Description**:
Handle and display errors when usage data cannot be fetched.

**Solution**:
Show a user-friendly error message in the dropdown when data fetching fails. Include enough context to understand what went wrong (e.g., "Could not connect to Anthropic API" or "No usage data found").

**Notes**:
- Error message should be helpful but concise
- Don't show raw stack traces or technical errors
- The dropdown should still be dismissible

**Verification**:
- Simulated error conditions show appropriate messages
- Error state is visually distinct from loading/data states
- Dropdown remains functional (can be dismissed, Quit still works)

#### P0-6: Quit Functionality
**Severity**: CRITICAL

**Task Description**:
Add a "Quit" option to the dropdown that exits the app.

**Solution**:
Add a clearly labeled "Quit" button/menu item at the bottom of the dropdown. Clicking it terminates the app and removes the menu bar icon.

**Notes**:
- Should be visually separated from the usage data (e.g., a divider)
- Standard macOS quit behavior (clean exit)

**Verification**:
- Quit option is visible in the dropdown
- Clicking Quit exits the app cleanly
- Menu bar icon is removed after quitting

### Relevant Technical Context

**Tech Stack**: Swift 5.9+ / SwiftUI MenuBarExtra / Swift Package Manager / No external dependencies

**File Structure**:
```
Sources/
└── ClaudeUsage/
    ├── ClaudeUsageApp.swift       # @main, MenuBarExtra with bolt.fill icon
    ├── ContentView.swift          # Popover: loading/data/error states + quit
    ├── UsageViewModel.swift       # @Observable, loads + aggregates usage data
    ├── JSONLParser.swift          # Reads and parses JSONL files from ~/.claude
    ├── UsageModels.swift          # TokenUsage, SessionMessage, AggregatedUsage types
    └── Constants.swift            # File paths, plan limits, model names
```

**ClaudeUsageApp.swift spec**:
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

**ContentView.swift spec**:
```swift
struct ContentView: View {
    @Bindable var viewModel: UsageViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Claude Code Usage").font(.headline)

            switch viewModel.state {
            case .loading:
                ProgressView("Loading usage data...")
            case .loaded(let usage):
                UsageDataView(usage: usage)
            case .error(let message):
                ErrorView(message: message)
            }

            Divider()

            Button("Quit") { NSApplication.shared.terminate(nil) }
        }
        .padding()
        .frame(width: 360)
        .task { await viewModel.loadUsage() }
    }
}
```

**UsageDataView subview** — Displays the aggregated usage:
- Section: "Last 5 Hours" with per-model token breakdown
- Section: "Last 7 Days" with per-model token breakdown
- Each model row: model name (left), token count (right, monospaced)
- Total row in bold at bottom of each section

**ErrorView subview** — Shows error message:
- Icon: `exclamationmark.triangle.fill` (SF Symbol)
- Error text in `.secondary` color
- "Try Again" button that re-triggers `loadUsage()`

**Styling Notes**:
- Use `GroupBox` or simple `VStack` with `Divider` between sections
- Token counts right-aligned with `.monospaced()` modifier
- Model names use `.secondary` foreground
- Totals in `.bold()`

**UsageViewModel spec**:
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

**UsageModels spec**:
```swift
struct TokenUsage: Codable {
    let inputTokens: Int
    let outputTokens: Int
    let cacheCreationInputTokens: Int?
    let cacheReadInputTokens: Int?
}

struct SessionMessage {
    let model: String
    let timestamp: Date
    let usage: TokenUsage
}

struct AggregatedUsage {
    let fiveHourWindow: WindowUsage
    let sevenDayWindow: WindowUsage
}

struct WindowUsage {
    let modelBreakdown: [ModelUsage]
    let totalInput: Int
    let totalOutput: Int
}

struct ModelUsage {
    let modelName: String
    let inputTokens: Int
    let outputTokens: Int
    let cacheReadTokens: Int
    let cacheCreationTokens: Int
    var totalTokens: Int { inputTokens + outputTokens }
}
```

**Design Tokens**:
- Menu bar icon: `bolt.fill` (SF Symbol)
- Colors: System colors only — `.primary`, `.secondary`, `.accentColor`
- Typography: System defaults — `.headline`, `.subheadline`, `.caption`, `.monospaced` for numbers
- Spacing: Standard SwiftUI spacing (8, 12, 16pt)
- Popover size: 360w x ~420h (auto-sizes to content)
- Dark/Light mode: Automatic via system colors

**Number Formatting**: Token counts formatted as "12.3K tokens" style across all displays.

### File Paths
- **PRD**: .belmont/features/menu-bar-usage/PRD.md
- **PROGRESS**: .belmont/features/menu-bar-usage/PROGRESS.md
- **Feature Notes**: .belmont/features/menu-bar-usage/NOTES.md
- **Global Notes**: .belmont/NOTES.md

### Scope Boundaries
- **In Scope**: Only tasks P0-3, P0-4, P0-5, P0-6 listed above in this milestone
- **Out of Scope**:
  - Auto-refresh / background polling (data fetches only on click)
  - Historical usage tracking or charting
  - Multiple account support
  - Windows/Linux support
  - Notifications or alerts
  - Customizable refresh intervals
  - Launch at login (can be added later)
- **Milestone Boundary**: Do NOT implement tasks from other milestones (M1 is complete, M3 is future)

### Learnings from Previous Sessions
No previous learnings found.

### Additional User Instructions
None.

## Codebase Analysis

### Project Stack
| Category        | Technology               | Version |
|-----------------|--------------------------|---------|
| Framework       | SwiftUI (MenuBarExtra)   | macOS 14+ |
| Language        | Swift                    | 5.9+    |
| Styling         | Native SwiftUI / SF Symbols | -     |
| Testing         | XCTest                   | -       |
| Build Tools     | Swift Package Manager    | 5.9     |
| Package Manager | Swift Package Manager    | -       |
| Playwright      | not configured           | -       |

### Project Structure
```
Sources/
└── ClaudeUsage/
    ├── ClaudeUsageApp.swift       # @main, MenuBarExtra with bolt.fill icon
    ├── ContentView.swift          # Popover: loading/data/error states + quit (STUB — needs full implementation)
    ├── UsageViewModel.swift       # @Observable, loads + aggregates usage data (COMPLETE)
    ├── JSONLParser.swift          # Reads/parses JSONL files from ~/.claude (COMPLETE)
    ├── UsageModels.swift          # TokenUsage, SessionMessage, AggregatedUsage, WindowUsage, ModelUsage types (COMPLETE)
    ├── UsageAggregator.swift      # Aggregates messages into 5-hour and 7-day windows (COMPLETE)
    └── Constants.swift            # File paths, time windows, model display names (COMPLETE)
Tests/
└── ClaudeUsageTests/
    ├── JSONLParserTests.swift     # 10 tests covering parsing, filtering, dedup
    └── UsageAggregationTests.swift # 5 tests covering aggregation logic
```

### CLAUDE.md Rules
No CLAUDE.md found.

### Related Files Found

#### Direct Task Files
| File | Status | Purpose |
|------|--------|---------|
| `Sources/ClaudeUsage/ContentView.swift` | EXISTS — STUB | Main dropdown UI. Currently a minimal stub: shows a ProgressView for loading, a two-line Text for loaded, a single error Text, a Divider, and a Quit button. **All 4 tasks (P0-3 through P0-6) require changes here.** |
| `Sources/ClaudeUsage/ClaudeUsageApp.swift` | EXISTS — COMPLETE | App entry point. Uses `MenuBarExtra` with `.window` style and `bolt.fill` icon. Passes `viewModel` to `ContentView`. No changes needed. |
| `Sources/ClaudeUsage/UsageViewModel.swift` | EXISTS — COMPLETE | ViewModel with `.loading`, `.loaded(AggregatedUsage)`, `.error(String)` state enum. `loadUsage()` async function. No changes needed. |
| `Sources/ClaudeUsage/UsageModels.swift` | EXISTS — COMPLETE | All model types: `TokenUsage`, `SessionMessage`, `AggregatedUsage`, `WindowUsage`, `ModelUsage`. No changes needed. |
| `Sources/ClaudeUsage/UsageAggregator.swift` | EXISTS — COMPLETE | Groups messages by model, computes per-model and total token counts for both time windows. No changes needed. |
| `Sources/ClaudeUsage/Constants.swift` | EXISTS — COMPLETE | Defines `claudeBaseDir`, `projectsDir`, time window intervals, `modelDisplayNames` dictionary. No changes needed. |
| `Sources/ClaudeUsage/JSONLParser.swift` | EXISTS — COMPLETE | JSONL file parser with deduplication by message ID. No changes needed. |

#### Similar/Reference Code
| File | Relevance | Key Patterns |
|------|-----------|-------------|
| `Sources/ClaudeUsage/ContentView.swift` (current) | Direct target — the existing stub shows the baseline pattern | Uses `switch viewModel.state` for state branching, `.task { await viewModel.loadUsage() }` for triggering fetch, `NSApplication.shared.terminate(nil)` for quit |
| `Sources/ClaudeUsage/UsageModels.swift` | Data shapes for UI | `AggregatedUsage.fiveHourWindow` / `.sevenDayWindow` each contain `WindowUsage` with `modelBreakdown: [ModelUsage]`, `totalInput: Int`, `totalOutput: Int`. Each `ModelUsage` has `modelName`, `inputTokens`, `outputTokens`, `cacheReadTokens`, `cacheCreationTokens`, computed `totalTokens`. |

#### Shared Utilities
| Utility | Location | Usage |
|---------|----------|-------|
| `UsageViewModel` | `Sources/ClaudeUsage/UsageViewModel.swift` | Already used by ContentView — provides `state` enum and `loadUsage()` async method |
| `Constants.modelDisplayNames` | `Sources/ClaudeUsage/Constants.swift` | Maps raw model IDs to display names (already applied during aggregation in UsageAggregator) |

#### Type Definitions
| Type/Interface | Location | Purpose |
|----------------|----------|---------|
| `UsageViewModel.State` | `UsageViewModel.swift:6-10` | Enum: `.loading`, `.loaded(AggregatedUsage)`, `.error(String)` — drives all 3 UI states |
| `AggregatedUsage` | `UsageModels.swift:23-26` | Top-level data: `fiveHourWindow: WindowUsage`, `sevenDayWindow: WindowUsage` |
| `WindowUsage` | `UsageModels.swift:28-32` | Per-window data: `modelBreakdown: [ModelUsage]`, `totalInput: Int`, `totalOutput: Int` |
| `ModelUsage` | `UsageModels.swift:34-41` | Per-model: `modelName`, `inputTokens`, `outputTokens`, `cacheReadTokens`, `cacheCreationTokens`, computed `totalTokens` |
| `TokenUsage` | `UsageModels.swift:3-15` | Raw Codable struct with snake_case CodingKeys |

### Code Patterns

#### Component Pattern
```swift
// ContentView.swift — current stub structure
struct ContentView: View {
    let viewModel: UsageViewModel

    var body: some View {
        VStack(spacing: 12) {
            switch viewModel.state {
            case .loading:
                // loading UI
            case .loaded(let usage):
                // data UI
            case .error(let message):
                // error UI
            }
            Divider()
            Button("Quit") { NSApplication.shared.terminate(nil) }
        }
        .padding()
        .frame(minWidth: 280)
        .task { await viewModel.loadUsage() }
    }
}
```

#### App Entry Pattern
```swift
// ClaudeUsageApp.swift — MenuBarExtra with window style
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

#### Import Pattern
```swift
// Standard imports in this project
import SwiftUI      // for views
import Foundation   // for data/URL/FileManager
```

#### Testing Pattern
```swift
// XCTest with @testable import, setUp/tearDown for temp dirs
import XCTest
@testable import ClaudeUsage

final class SomeTests: XCTestCase {
    func testSomething() {
        // Direct assertions with XCTAssertEqual, XCTAssertTrue, etc.
    }
}
```

#### Error Handling Pattern
```swift
// Typed errors with LocalizedError conformance
enum JSONLParserError: LocalizedError {
    case directoryNotFound
    case noUsageData
    case permissionError

    var errorDescription: String? {
        switch self {
        case .directoryNotFound: return "Claude Code data directory not found"
        // ...
        }
    }
}
// ViewModel catches errors and stores .error(error.localizedDescription)
```

### Dependencies to Use
- `SwiftUI` — all UI components (ProgressView, VStack, Text, Button, Divider, GroupBox, etc.)
- `NSApplication.shared.terminate(nil)` — quit functionality (already in use)
- `UsageViewModel` — state management, already wired into ContentView
- No external dependencies — the project uses only Apple frameworks

### Files to NOT Modify
- `Sources/ClaudeUsage/ClaudeUsageApp.swift` — already complete per spec
- `Sources/ClaudeUsage/UsageViewModel.swift` — already complete per spec
- `Sources/ClaudeUsage/JSONLParser.swift` — M1 complete, not in scope
- `Sources/ClaudeUsage/UsageAggregator.swift` — M1 complete, not in scope
- `Sources/ClaudeUsage/UsageModels.swift` — M1 complete, not in scope
- `Sources/ClaudeUsage/Constants.swift` — M1 complete, not in scope
- `Package.swift` — no new dependencies needed
- `Info.plist` — already configured with LSUIElement=true

### Warnings/Considerations
- **ContentView currently uses `let viewModel` but the spec calls for `@Bindable var viewModel`**. The tech spec shows `@Bindable var viewModel: UsageViewModel` which is needed if the ErrorView's "Try Again" button re-triggers `loadUsage()`. The current `let` binding works for read-only observation (SwiftUI still tracks `@Observable` changes), but implementation should verify whether `@Bindable` is actually necessary for the re-trigger pattern.
- **Current stub uses `frame(minWidth: 280)` but the spec calls for `frame(width: 360)`**. The spec explicitly sizes the popover at 360pt wide.
- **Number formatting**: The spec says token counts should be formatted as "12.3K tokens" style. No number formatting utility currently exists in the codebase — implementation will need to add a helper or inline formatting logic.
- **UsageDataView and ErrorView do not exist yet** — they need to be created as subviews (can be in ContentView.swift or as separate files, following the project's single-file-per-type pattern).
- **`modelBreakdown` may be empty** — the UI should handle the case where there are no models in a time window gracefully.
- **The "Try Again" button in ErrorView** needs to call `viewModel.loadUsage()` which is async — will need a `Task {}` wrapper or `.task` modifier.

## Design Specifications

> **Note**: No Figma URLs were provided for any tasks in this milestone. All specifications below are derived from the technical context in the Orchestrator Context section and analysis of the existing codebase. The implementation agent should follow existing SwiftUI/macOS patterns and the detailed specs provided in the tech plan.

### Shared Design Tokens

#### Colors
- **No custom colors** — use macOS system colors exclusively for automatic Dark/Light mode support
- Primary text: `.primary` (system default)
- Secondary text: `.secondary` (model names, labels)
- Error icon tint: `.orange` for warning triangle icon
- Accent: `.accentColor` (system default, for buttons)
- Divider: system default `Divider()` color

#### Typography
- Title: `.headline` — "Claude Code Usage" header
- Section headers: `.subheadline` + `.bold()` — "Last 5 Hours", "Last 7 Days"
- Model names: `.caption` + `.secondary` foreground
- Token counts: `.caption` + `.monospaced()` — right-aligned
- Total row: `.caption` + `.bold()` + `.monospaced()`
- Error message: `.caption` + `.secondary` foreground
- Loading text: system default (used with `ProgressView`)

#### Spacing
- Outer padding: `.padding()` (system default ~16pt)
- VStack spacing: `12` pt (main content stack)
- Section internal spacing: `8` pt
- Frame width: `360` pt fixed (`frame(width: 360)`)
- Height: auto-sized to content (~420pt estimated)

#### Effects
- No custom border radius — uses system defaults for popover chrome
- No custom shadows — `MenuBarExtra(.window)` style provides native popover shadow
- No custom animations — `ProgressView` has built-in spin animation

---

### Design: P0-3 — Dropdown UI — Loading State

**Figma Sources**: No Figma URLs provided for this task. No design references available — follow existing SwiftUI `MenuBarExtra` patterns and the tech plan spec.

**Existing Components to Use**:
| Component | Location | Usage in Design |
|-----------|----------|-----------------|
| `ClaudeUsageApp` | `Sources/ClaudeUsage/ClaudeUsageApp.swift` | Already provides MenuBarExtra with `bolt.fill` icon and `.window` style |
| `ContentView` | `Sources/ClaudeUsage/ContentView.swift` | Already has `.loading` case with `ProgressView` — needs refinement |
| `UsageViewModel` | `Sources/ClaudeUsage/UsageViewModel.swift` | Already has `.loading` state and `loadUsage()` trigger |

**Components to Create**:
| Component | Purpose | Variants |
|-----------|---------|----------|
| None | Loading state is handled inline via `ProgressView` | N/A |

**Components to Modify**:
| Component | Modification Needed |
|-----------|---------------------|
| `ContentView` | Add "Claude Code Usage" `.headline` title at top of VStack. Change `frame(minWidth: 280)` to `frame(width: 360)`. Add `alignment: .leading` to VStack. |

**Detailed Component Specifications**:

#### ContentView — Loading State Branch

**Purpose**: Show a centered spinner with descriptive text while usage data is being fetched.

**Layout Specification** (loading case only):
```swift
case .loading:
    ProgressView("Loading usage data...")
        .padding()
```

**UI Elements**:
- `ProgressView` — native macOS spinning indicator
- Label text: "Loading usage data..." — displayed below/beside the spinner (default `ProgressView` label behavior)
- Centered within the 360pt-wide popover

**Behavior**:
- Shown immediately when dropdown opens (`.task { await viewModel.loadUsage() }`)
- Replaced by usage data or error once fetch completes
- The `Divider` and "Quit" button remain visible below the loading spinner

---

### Design: P0-4 — Dropdown UI — Usage Data Display

**Figma Sources**: No Figma URLs provided for this task. No design references available — follow the tech plan's UsageDataView spec and existing codebase model types.

**Existing Components to Use**:
| Component | Location | Usage in Design |
|-----------|----------|-----------------|
| `AggregatedUsage` | `Sources/ClaudeUsage/UsageModels.swift` | Data model with `fiveHourWindow` and `sevenDayWindow` |
| `WindowUsage` | `Sources/ClaudeUsage/UsageModels.swift` | Contains `modelBreakdown: [ModelUsage]`, `totalInput`, `totalOutput` |
| `ModelUsage` | `Sources/ClaudeUsage/UsageModels.swift` | Per-model breakdown with `modelName`, `inputTokens`, `outputTokens`, `totalTokens` |
| `Constants.modelDisplayNames` | `Sources/ClaudeUsage/Constants.swift` | Maps raw model IDs to display names (already applied during aggregation) |

**Components to Create**:
| Component | Purpose | Variants |
|-----------|---------|----------|
| `UsageDataView` | Displays aggregated usage across both time windows | Single variant |
| `WindowUsageSection` | Reusable section for one time window (used twice: 5hr and 7d) | Single variant |

**Components to Modify**:
| Component | Modification Needed |
|-----------|---------------------|
| `ContentView` | Replace placeholder `Text("Usage data loaded")` / `Text("Total input: ...")` with `UsageDataView(usage: usage)` in `.loaded` case |

**Detailed Component Specifications**:

#### UsageDataView

**Purpose**: Renders the full usage data display with two time-window sections.

**Props Interface**:
```swift
struct UsageDataView: View {
    let usage: AggregatedUsage
}
```

**Implementation**:
```swift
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
```

#### WindowUsageSection

**Purpose**: Renders a single time-window section with per-model breakdown and totals.

**Props Interface**:
```swift
struct WindowUsageSection: View {
    let title: String
    let window: WindowUsage
}
```

**Implementation**:
```swift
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
```

**UI Elements (complete inventory)**:
- Section header text: "Last 5 Hours" / "Last 7 Days" — `.subheadline.bold()`
- Per-model rows: model display name (left, `.caption.secondary`) + token count (right, `.caption.monospaced()`)
- Total row: "Total" label (left, `.caption.bold()`) + total token count (right, `.caption.bold().monospaced()`)
- `Divider()` between the two sections
- Token format: "12.3K tokens" for counts >= 1000, raw number + " tokens" for smaller counts

**Number Formatting**:
- Token counts displayed as "12.3K tokens" style (as specified in tech plan)
- One decimal place for K values
- Counts below 1000 shown as raw integers with " tokens" suffix

**Edge Case — Empty Model Breakdown**:
- If `modelBreakdown` is empty for a window, the section should still show the header and a "Total" of "0 tokens"
- No special "empty" message is specified; the zero total is sufficient

---

### Design: P0-5 — Dropdown UI — Error State

**Figma Sources**: No Figma URLs provided for this task. No design references available — follow the tech plan's ErrorView spec.

**Existing Components to Use**:
| Component | Location | Usage in Design |
|-----------|----------|-----------------|
| `UsageViewModel` | `Sources/ClaudeUsage/UsageViewModel.swift` | `.error(String)` state already exists |

**Components to Create**:
| Component | Purpose | Variants |
|-----------|---------|----------|
| `ErrorView` | Displays error message with icon and retry button | Single variant |

**Components to Modify**:
| Component | Modification Needed |
|-----------|---------------------|
| `ContentView` | Replace inline `Text("Error: \(message)").foregroundColor(.red).padding()` with `ErrorView(message: message, onRetry: { Task { await viewModel.loadUsage() } })` in `.error` case |

**Detailed Component Specifications**:

#### ErrorView

**Purpose**: Shows a user-friendly error message with a warning icon and a retry button.

**Props Interface**:
```swift
struct ErrorView: View {
    let message: String
    let onRetry: () -> Void
}
```

**Implementation**:
```swift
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
```

**UI Elements (complete inventory)**:
- Warning icon: SF Symbol `exclamationmark.triangle.fill` — `.largeTitle` size, `.orange` tint
- Error message text: the error string — `.caption`, `.secondary` color, center-aligned
- "Try Again" button: standard macOS button style, triggers `loadUsage()` re-fetch
- Vertically stacked with `12`pt spacing, padded

**States**:
- Default: icon + message + button visible
- Button hover: system default macOS button hover state
- On retry: entire ContentView switches back to `.loading` state (ProgressView)

**Error Messages** (user-friendly, from existing `JSONLParserError` with `LocalizedError`):
- Directory not found: "Claude Code data directory not found"
- No usage data: "No usage data found"
- Permission error: comes from `LocalizedError` conformance
- Generic: `error.localizedDescription` from the caught error

---

### Design: P0-6 — Quit Functionality

**Figma Sources**: No Figma URLs provided for this task. No design references available — follow standard macOS menu bar app quit patterns.

**Existing Components to Use**:
| Component | Location | Usage in Design |
|-----------|----------|-----------------|
| `ContentView` | `Sources/ClaudeUsage/ContentView.swift` | Already has a `Divider()` + `Button("Quit")` with `NSApplication.shared.terminate(nil)` |

**Components to Create**:
| Component | Purpose | Variants |
|-----------|---------|----------|
| None | Quit functionality already exists in ContentView | N/A |

**Components to Modify**:
| Component | Modification Needed |
|-----------|---------------------|
| `ContentView` | No substantive changes needed — the existing `Divider()` + `Button("Quit")` pattern matches the spec. Ensure it remains at the bottom of the VStack, visually separated from content above. |

**Detailed Component Specifications**:

#### Quit Button (within ContentView)

**Purpose**: Provides a clearly labeled quit action separated from usage content.

**Implementation** (already largely in place):
```swift
Divider()

Button("Quit") {
    NSApplication.shared.terminate(nil)
}
```

**UI Elements**:
- `Divider()` — visual separator between usage content and quit action
- "Quit" button — standard macOS button, text label "Quit"
- Calls `NSApplication.shared.terminate(nil)` for clean app exit

**Behavior**:
- Always visible in all three states (loading, loaded, error)
- Clicking terminates the app process cleanly
- Menu bar icon is automatically removed when the app exits
- Standard macOS quit behavior — no confirmation dialog needed

---

### Full ContentView Target Layout

For the implementation agent, here is the complete target layout of `ContentView` incorporating all four tasks:

```swift
struct ContentView: View {
    @Bindable var viewModel: UsageViewModel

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
```

### Accessibility Requirements
- [x] All interactive elements have focus states (system default for `Button`)
- [x] Color contrast meets WCAG AA — system colors handle this automatically
- [x] Touch targets adequate — standard macOS button sizing
- [x] Keyboard navigation — `Button` is focusable and activatable via keyboard by default
- [x] VoiceOver: `ProgressView` label is read aloud; error icon has implicit accessibility from SF Symbol

## Implementation Log

### Summary
- **Tasks Completed**: 4
- **Tasks Blocked**: 0
- **Total Commits**: 3

---

### Task: P0-3 — Dropdown UI — Loading State

**Status**: SUCCESS

**Files Modified**:
| File | Changes |
|------|---------|
| `Sources/ClaudeUsage/ContentView.swift` | Added "Claude Code Usage" headline title, changed VStack to `alignment: .leading`, changed frame from `minWidth: 280` to `width: 360` |

**Tests Added**: None (UI view, no testable logic added)

**Verification Results**:
- TypeScript: N/A (Swift project)
- Swift Build: pass
- Tests: skipped (XCTest requires full Xcode, not installed)

**Commit**:
- **Hash**: 797e337
- **Message**: P0-3: Dropdown UI — Loading State

---

### Task: P0-4 — Dropdown UI — Usage Data Display

**Status**: SUCCESS

**Files Modified**:
| File | Changes |
|------|---------|
| `Sources/ClaudeUsage/ContentView.swift` | Replaced stub `.loaded` case with `UsageDataView`, added `UsageDataView` struct, added `WindowUsageSection` struct with per-model breakdown, totals, and `formatTokenCount` helper |

**Tests Added**: None (UI views with simple formatting logic; formatTokenCount is a private helper)

**Verification Results**:
- Swift Build: pass
- Tests: skipped (XCTest requires full Xcode)

**Commit**:
- **Hash**: b1825c8
- **Message**: P0-4: Dropdown UI — Usage Data Display

---

### Task: P0-5 — Dropdown UI — Error State

**Status**: SUCCESS

**Files Modified**:
| File | Changes |
|------|---------|
| `Sources/ClaudeUsage/ContentView.swift` | Replaced inline red error text with `ErrorView` component call, added `ErrorView` struct with warning icon, message text, and "Try Again" button |

**Tests Added**: None (UI view, retry is a closure passthrough)

**Verification Results**:
- Swift Build: pass
- Tests: skipped (XCTest requires full Xcode)

**Commit**:
- **Hash**: ae31ff9
- **Message**: P0-5: Dropdown UI — Error State

---

### Task: P0-6 — Quit Functionality

**Status**: SUCCESS

**Files Modified**: None — Quit functionality (Divider + Button with NSApplication.shared.terminate) was already present in the ContentView stub from M1. It is correctly positioned below the switch statement so it appears in all three states (loading, loaded, error). No changes needed.

**Tests Added**: None

**Verification Results**:
- Swift Build: pass (no changes)

**Commit**: No commit — no code changes required.

---

### Out-of-Scope Issues Found (across all tasks)
| ID | Found During | Description | Priority |
|----|-------------|-------------|----------|
| None | — | No out-of-scope issues found | — |

### Notes for Verification
- Unit tests could not be run (`swift test` fails without full Xcode installation — only Command Line Tools available). `swift build` passes for all tasks.
- `.belmont/` is a symlink in the worktree, so PRD.md/PROGRESS.md tracking updates are written to disk but not included in git commits.
- The `ContentView` uses `let viewModel` (not `@Bindable var viewModel` as in the full target spec). This works because SwiftUI automatically observes `@Observable` objects regardless of binding. The `ErrorView.onRetry` closure handles the async retry without needing `@Bindable`.
- The `formatTokenCount` function is private to `WindowUsageSection`. If other views need it later, it should be extracted to a shared utility.
