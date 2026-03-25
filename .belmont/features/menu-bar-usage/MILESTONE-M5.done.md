# Milestone: M5 — Progress Bar UI Redesign

## Status
- **Milestone**: M5: Progress Bar UI Redesign
- **Git Baseline**: 4b66811f520d28baa6d231885364acfb4823c4a8
- **Created**: 2026-03-25
- **Tasks**:
  - [ ] P2-4: Progress Bar UI Component
  - [ ] P2-5: Redesign ContentView with Rate Limit Layout
  - [ ] P2-6: Remove Old JSONL Token-Counting Code

## Orchestrator Context

### Current Milestone
M5: Progress Bar UI Redesign — the final milestone for this feature. All three tasks are incomplete.

Tasks in this milestone:
- P2-4: Progress Bar UI Component
- P2-5: Redesign ContentView with Rate Limit Layout
- P2-6: Remove Old JSONL Token-Counting Code

### Relevant PRD Context

**Overview**: A macOS menu bar app that shows Claude Code token usage data in a dropdown, so the user can check usage without opening a Claude Code session and running `/usage`.

**Problem Statement**: Checking Claude Code usage currently requires opening a new Claude Code session and typing `/usage`. This is disruptive when you just want a quick glance at your token consumption. A persistent menu bar icon with on-click usage data eliminates this friction entirely.

**Technical Approach (Phase 2)**: The current app shows raw token counts from local JSONL files. The Claude Code `/usage` command shows server-side rate limit percentages with progress bars and reset times. This phase replaces the token-counting view with the `/usage`-style percentage bar display.

Rate limit data comes from HTTP response headers on Anthropic API responses. The app makes a prefetch call (`messages.create({max_tokens: 1})`) specifically to read these headers. Authentication uses an OAuth token from macOS Keychain.

**Out of Scope**:
- Auto-refresh / background polling (data fetches only on click)
- Historical usage tracking or charting
- Multiple account support
- Windows/Linux support
- Notifications or alerts
- Customizable refresh intervals
- Launch at login (can be added later)

---

#### Task P2-4: Progress Bar UI Component
**Severity**: HIGH

**Task Description**:
Create a reusable SwiftUI progress bar component that displays a rate limit window with a filled bar, percentage label, and reset time — matching the visual style of Claude Code's `/usage` view.

**Solution**:
Create a `RateLimitBarView` that renders:
1. **Bold title** (e.g., "Current session", "Current week (all models)")
2. **Horizontal progress bar** — filled portion proportional to utilization, muted color (similar to the lavender/blue in `/usage`)
3. **Percentage label** to the right of the bar (e.g., "39% used")
4. **Reset info** below the bar in secondary text (e.g., "Resets Mar 30 at 10am (Europe/London)")
5. For overage/extra usage windows, also show spending: "$22.25 / $37.50 spent"

**Notes**:
- The progress bar in `/usage` uses a muted lavender/blue fill color on a darker track
- Adapt colors for macOS light/dark mode — use system accent color or a custom blue-purple
- Bar height should be ~8-12pt, with rounded corners
- Keep the component generic so any `RateLimitWindow` can be rendered
- Follow the exact layout from the `/usage` screenshot: title above bar, percentage right of bar, reset time below bar

**Verification**:
1. Progress bar renders correctly at 0%, 50%, 100% utilization
2. Colors adapt to light/dark mode
3. Reset time is formatted correctly with timezone
4. Layout matches the `/usage` visual style

---

#### Task P2-5: Redesign ContentView with Rate Limit Layout
**Severity**: HIGH

**Task Description**:
Replace the current token-counting display in `ContentView` with the new progress bar layout showing rate limit windows.

**Solution**:
Update `UsageDataView` (or replace it) to:
1. Show each `RateLimitWindow` as a `RateLimitBarView`, stacked vertically with spacing
2. Display windows in order: session (5h) -> weekly (7d) -> any model-specific -> overage
3. Keep the existing "Claude Code Usage" title, loading spinner, error view, and Quit button
4. Adjust the popover width if needed to fit the progress bars comfortably (~360-400pt)

**Notes**:
- The `/usage` screenshot shows ~12-16px spacing between sections
- Each section is: bold title, bar + percentage, reset subtitle
- The "Extra usage" section additionally shows "$X / $Y spent" as the subtitle
- Remove the old `WindowUsageSection` and `UsageDataView` that displayed raw token counts
- Keep `ErrorView` as-is — it works well for error states

**Verification**:
1. Dropdown shows progress bars for each rate limit window
2. Layout matches the `/usage` visual style from the screenshot
3. Loading and error states still work correctly
4. Quit button still present and functional

---

#### Task P2-6: Remove Old JSONL Token-Counting Code
**Severity**: MEDIUM

**Task Description**:
Clean up the codebase by removing the old JSONL parsing and token aggregation code that is no longer used.

**Solution**:
Remove:
- `JSONLParser.swift` — no longer needed (data comes from API)
- `UsageAggregator.swift` — no longer needed
- Old model types: `TokenUsage`, `SessionMessage`, `AggregatedUsage`, `WindowUsage`, `ModelUsage`
- `Constants.swift` entries for `fiveHourWindow`, `sevenDayWindow`, `modelDisplayNames` (keep `claudeBaseDir` if still needed for anything)
- Test files: `JSONLParserTests.swift`, `UsageAggregationTests.swift`

**Notes**:
- Only remove code that is confirmed unused after P2-5 is complete
- Keep any constants or utilities that are still referenced
- The `build.sh` and `Package.swift` should not need changes unless source file references change

**Verification**:
1. Project builds successfully after removal
2. No dead code or unused imports remain
3. App still functions correctly end-to-end

### Relevant Technical Context

**Tech Stack**: Swift 5.9+, SwiftUI (MenuBarExtra), SPM, macOS 14+, no external dependencies.

**File Structure (current)**:
```
Sources/ClaudeUsage/
  ClaudeUsageApp.swift          # @main, MenuBarExtra (unchanged)
  ContentView.swift             # TO BE REDESIGNED: progress bars layout (P2-5)
  UsageViewModel.swift          # Updated in M4: API-based data flow + 60s cache
  AnthropicAPIClient.swift      # NEW in M4: API call + header parsing
  KeychainReader.swift          # NEW in M4: Security framework Keychain access
  RateLimitModels.swift         # NEW in M4: RateLimitData, RateLimitWindow
  Constants.swift               # Updated in M4: API URL, cache duration
  JSONLParser.swift             # TO BE DELETED (P2-6)
  UsageAggregator.swift         # TO BE DELETED (P2-6)
  UsageModels.swift             # TO BE DELETED (P2-6)
Tests/ClaudeUsageTests/
  JSONLParserTests.swift        # TO BE DELETED (P2-6)
  UsageAggregationTests.swift   # TO BE DELETED (P2-6)
  AnthropicAPIClientTests.swift # Keep
  KeychainReaderTests.swift     # Keep (if exists)
```

**RateLimitBarView.swift (NEW) — from TECH_PLAN**:
```swift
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
```

**ContentView.swift (UPDATED) — from TECH_PLAN**:
```swift
struct ContentView: View {
    let viewModel: UsageViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Claude Code Usage")
                .font(.headline)

            switch viewModel.state {
            case .loading:
                ProgressView("Loading usage data...")

            case .loaded(let data):
                VStack(alignment: .leading, spacing: 16) {
                    ForEach(data.windows) { window in
                        RateLimitBarView(window: window)
                    }
                }

            case .error(let message):
                ErrorView(message: message, onRetry: {
                    Task { await viewModel.loadUsage() }
                })
            }

            Divider()

            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
        }
        .padding()
        .frame(width: 360)
        .task { await viewModel.loadUsage() }
    }
}
```

**Design Tokens**:
- Progress bar fill: `.accentColor` (macOS system accent color)
- Progress bar track: `.secondary.opacity(0.2)`
- Progress bar height: 8pt with capsule clip shape
- Typography: `.headline` for titles, `.body` for percentages, `.caption` + `.secondary` for reset times
- Spacing: 16pt between sections, 4pt between bar and reset text
- Popover width: 360pt
- No color thresholds (same accent color at all utilization levels)

**Data Models (already implemented in M4)**:
```swift
enum WindowType: String { case session, weekly, overage, other }

struct RateLimitWindow: Identifiable {
    let id = UUID()
    let displayName: String      // "Current session", "Current week (all models)"
    let utilization: Double      // 0-100 (percentage)
    let resetsAt: Date
    let windowType: WindowType
    var resetDescription: String { ... }
}

struct RateLimitData {
    let windows: [RateLimitWindow]
    let status: RateLimitStatus?
    let overageDisabledReason: String?
    let fetchedAt: Date
    var isCacheValid: Bool { ... }
}
```

**UsageViewModel state enum (already updated in M4)**:
```swift
enum State {
    case loading
    case loaded(RateLimitData)
    case error(String)
}
```

**Constants to clean up in P2-6**:
Remove: `claudeBaseDir`, `projectsDir`, `fiveHourWindow`, `sevenDayWindow`, `modelDisplayNames`
Keep: `anthropicAPIURL`, `anthropicVersion`, `prefetchModel`, `keychainService`, `cacheDuration`

**Build commands**:
```bash
swift build          # Build
swift test           # Test (requires Xcode)
./build.sh           # Build release + bundle
open ClaudeUsage.app # Run
```

### File Paths
- **PRD**: .belmont/features/menu-bar-usage/PRD.md
- **PROGRESS**: .belmont/features/menu-bar-usage/PROGRESS.md
- **Feature Notes**: .belmont/features/menu-bar-usage/NOTES.md
- **Global Notes**: .belmont/NOTES.md

### Scope Boundaries
- **In Scope**: Only tasks P2-4, P2-5, P2-6 in milestone M5
- **Out of Scope**:
  - Auto-refresh / background polling (data fetches only on click)
  - Historical usage tracking or charting
  - Multiple account support
  - Windows/Linux support
  - Notifications or alerts
  - Customizable refresh intervals
  - Launch at login (can be added later)
- **Milestone Boundary**: Do NOT implement tasks from other milestones

### Learnings from Previous Sessions

#### Feature Notes
- `.belmont/` is a symlink in worktrees, so `git add .belmont/` fails with "beyond a symbolic link". Tracking file updates (PRD.md, PROGRESS.md) are saved to disk but cannot be included in worktree commits.
- `@Observable` macro requires macOS 14+ deployment target (not macOS 13). Package.swift was bumped from `.macOS(.v13)` to `.macOS(.v14)`.
- `swift test` fails with "no such module 'XCTest'" when only Command Line Tools are installed (no full Xcode). Tests require Xcode.app to be installed and selected via `xcode-select`.
- Real JSONL model IDs use short form (`claude-opus-4-6`) not dated form (`claude-opus-4-6-20250320`).
- KeychainReader.swift:54-58 — Unnecessary Data->String->Data round trip when parsing JSON. Could parse directly from the Data returned by SecItemCopyMatching.
- ContentView.swift:56 — Unnecessary HStack wrapper around a single Text view for percentage display.
- AnthropicAPIClient.swift:63-67 — Non-5xx, non-401, non-429 status codes (e.g. 400, 403) are reported as "server errors" which is slightly misleading.
- `UsageViewModel.loadUsage()` mutates `state` without `@MainActor` — works under Swift 5.9 but may warn under Swift 6 strict concurrency.

### Additional User Instructions
None.

## Codebase Analysis

### Project Stack
| Category        | Technology        | Version |
|-----------------|-------------------|---------|
| Framework       | SwiftUI (MenuBarExtra) | macOS 14+ |
| Language        | Swift             | 5.9+    |
| Styling         | SwiftUI native    | -       |
| Testing         | XCTest            | -       |
| Build Tools     | Swift Package Manager | 5.9 |
| Package Manager | SPM (swift build) | -       |
| Playwright      | not configured    | -       |

### Project Structure
```
Sources/ClaudeUsage/
  ClaudeUsageApp.swift          # @main, MenuBarExtra shell
  ContentView.swift             # Current view: ContentView, RateLimitDataView, ErrorView
  UsageViewModel.swift          # @Observable, State enum (.loading/.loaded/.error), API-based flow
  AnthropicAPIClient.swift      # API call + header parsing (parseRateLimitHeaders)
  KeychainReader.swift          # OAuth token from macOS Keychain
  RateLimitModels.swift         # WindowType, RateLimitWindow, RateLimitStatus, RateLimitData
  Constants.swift               # Mix of old (claudeBaseDir, etc.) and new (anthropicAPIURL, etc.)
  JSONLParser.swift             # OLD — to be deleted (P2-6)
  UsageAggregator.swift         # OLD — to be deleted (P2-6)
  UsageModels.swift             # OLD — to be deleted (P2-6)
Tests/ClaudeUsageTests/
  AnthropicAPIClientTests.swift # 7 tests for header parsing, error descriptions, constants
  RateLimitModelsTests.swift    # 7 tests for reset description, cache validity, raw values
  KeychainReaderTests.swift     # 2 tests for error descriptions, constant
  JSONLParserTests.swift        # OLD — to be deleted (P2-6)
  UsageAggregationTests.swift   # OLD — to be deleted (P2-6)
build.sh                        # Release build + app bundle + ad-hoc codesign
Package.swift                   # SPM manifest, macOS(.v14), no external dependencies
Info.plist                      # App bundle metadata
```

### CLAUDE.md Rules
No CLAUDE.md found.

### Related Files Found

#### Direct Task Files
| File | Status | Purpose |
|------|--------|---------|
| `Sources/ClaudeUsage/ContentView.swift` | EXISTS | Contains `ContentView`, `RateLimitDataView`, `ErrorView` — P2-4 adds `RateLimitBarView`, P2-5 redesigns this file |
| `Sources/ClaudeUsage/RateLimitModels.swift` | EXISTS | `RateLimitWindow` (with `displayName`, `utilization`, `resetsAt`, `windowType`, `resetDescription`), `RateLimitData` — consumed by P2-4 |
| `Sources/ClaudeUsage/UsageViewModel.swift` | EXISTS | `@Observable` class with `State` enum — drives `ContentView` |
| `Sources/ClaudeUsage/Constants.swift` | EXISTS | Has old constants to remove (P2-6) and new constants to keep |
| `Sources/ClaudeUsage/JSONLParser.swift` | EXISTS | To be deleted in P2-6 |
| `Sources/ClaudeUsage/UsageAggregator.swift` | EXISTS | To be deleted in P2-6 |
| `Sources/ClaudeUsage/UsageModels.swift` | EXISTS | To be deleted in P2-6 — contains `TokenUsage`, `SessionMessage`, `AggregatedUsage`, `WindowUsage`, `ModelUsage` |
| `Tests/ClaudeUsageTests/JSONLParserTests.swift` | EXISTS | To be deleted in P2-6 |
| `Tests/ClaudeUsageTests/UsageAggregationTests.swift` | EXISTS | To be deleted in P2-6 |
| `Sources/ClaudeUsage/RateLimitBarView.swift` | MISSING | New file needed for P2-4 |

#### Similar/Reference Code
| File | Relevance | Key Patterns |
|------|-----------|--------------|
| `Sources/ClaudeUsage/ContentView.swift:37-62` | `RateLimitDataView` is the current rate-limit display — will be replaced by progress bars in P2-5 | Uses `ForEach(data.windows)`, `VStack` layout, `Divider()` between items |
| `Sources/ClaudeUsage/ContentView.swift:64-83` | `ErrorView` — to be kept as-is per task spec | Icon + message + retry button pattern |
| `Sources/ClaudeUsage/ContentView.swift:3-35` | `ContentView` — switch on `viewModel.state`, frame width 360, Quit button | Will be updated in P2-5 to use `RateLimitBarView` instead of `RateLimitDataView` |

#### Shared Utilities
| Utility | Location | Usage |
|---------|----------|-------|
| `RateLimitWindow.resetDescription` | `RateLimitModels.swift:17-29` | Computed property that formats reset time — today shows "h:mm a (zzz)", future shows "MMM d at h:mm a (zzz)" |
| `RateLimitWindow.utilization` | `RateLimitModels.swift:13` | Double, 0-100 (already percentage-scaled in API client) |
| `RateLimitWindow.displayName` | `RateLimitModels.swift:12` | e.g., "Current session", "Current week (all models)", "Extra usage" |
| `RateLimitData.windows` | `RateLimitModels.swift:39` | `[RateLimitWindow]` array, iterable via `ForEach` (Identifiable conformance via UUID) |

#### Type Definitions
| Type/Interface | Location | Purpose |
|----------------|----------|---------|
| `RateLimitWindow` | `RateLimitModels.swift:10-30` | Identifiable struct with `displayName`, `utilization` (Double 0-100), `resetsAt` (Date), `windowType` (enum), `resetDescription` (computed) |
| `RateLimitData` | `RateLimitModels.swift:38-47` | Holds `windows: [RateLimitWindow]`, `status`, `overageDisabledReason`, `fetchedAt`, `isCacheValid` |
| `WindowType` | `RateLimitModels.swift:3-8` | Enum: `.session`, `.weekly`, `.overage`, `.other` |
| `RateLimitStatus` | `RateLimitModels.swift:32-36` | Enum: `.allowed`, `.allowedWarning`, `.rejected` |
| `UsageViewModel.State` | `UsageViewModel.swift:6-9` | Enum: `.loading`, `.loaded(RateLimitData)`, `.error(String)` |

### Code Patterns

#### Component Pattern
```swift
// Views are plain structs, no @State needed for display-only views
// Data passed via `let` properties
struct RateLimitDataView: View {
    let data: RateLimitData

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(data.windows) { window in
                // per-window layout
            }
        }
    }
}
```

#### Import Pattern
```swift
// Minimal imports — only Foundation and SwiftUI used
import SwiftUI   // for View types
import Foundation // for Date, URL, etc.
```

#### Testing Pattern
```swift
import XCTest
@testable import ClaudeUsage

final class SomeTests: XCTestCase {
    func testSomething() {
        // Direct struct construction, no mocks needed
        let window = RateLimitWindow(
            displayName: "Current session",
            utilization: 39.0,
            resetsAt: Date(timeIntervalSince1970: 1711800000),
            windowType: .session
        )
        XCTAssertEqual(window.utilization, 39.0, accuracy: 0.01)
    }
}
```

#### Error Handling Pattern
```swift
// Errors are enums conforming to LocalizedError with errorDescription
enum APIError: Error, LocalizedError {
    case tokenExpired
    // ...
    var errorDescription: String? {
        switch self { /* user-friendly strings */ }
    }
}
// ViewModel catches errors and maps to .error(String) state
```

### Dependencies to Use
- `SwiftUI` — `GeometryReader`, `Capsule`, `ProgressView`, `Color.accentColor`, `Color.secondary`
- `RateLimitWindow` (internal) — data model for each progress bar
- `RateLimitData` (internal) — container for all windows
- `ErrorView` (internal) — existing error display component, keep as-is

### Files to NOT Modify
- `ClaudeUsageApp.swift` — app entry point, no changes needed
- `AnthropicAPIClient.swift` — API layer, unrelated to UI redesign
- `KeychainReader.swift` — auth layer, unrelated to UI redesign
- `UsageViewModel.swift` — already updated in M4 with correct State enum, no changes needed
- `RateLimitModels.swift` — data models already correct, no changes needed
- `Package.swift` — SPM manifest, no source file list (auto-discovers), no changes needed
- `build.sh` — no changes needed (no explicit file references)

### Warnings/Considerations
- **Old constants are only used by old code**: `claudeBaseDir`, `projectsDir`, `fiveHourWindow`, `sevenDayWindow`, `modelDisplayNames` in `Constants.swift` are only referenced by `JSONLParser.swift`, `UsageAggregator.swift`, and `UsageModels.swift`. Safe to remove in P2-6.
- **No cross-file references to old types**: `TokenUsage`, `SessionMessage`, `AggregatedUsage`, `WindowUsage`, `ModelUsage` are only used within `JSONLParser.swift`, `UsageAggregator.swift`, `UsageModels.swift`, and their test files. No other source files import them.
- **SPM auto-discovers sources**: `Package.swift` uses `path: "Sources/ClaudeUsage"` without explicit file lists, so deleting `.swift` files requires no manifest changes.
- **Current `RateLimitDataView` has no progress bar**: It only shows text (displayName, utilization %, resetDescription) with dividers between windows. P2-4/P2-5 replaces this with `GeometryReader`-based progress bars.
- **`RateLimitDataView` should be removed in P2-5**: It is defined in `ContentView.swift` (lines 37-62) and will be replaced by `RateLimitBarView` usage.
- **ContentView already has correct frame width (360)**: Matches the tech plan spec.
- **Unnecessary HStack on line 47-51 of ContentView**: The current `RateLimitDataView` wraps a single `Text` in an `HStack` — this was noted as a previous issue and will be removed when the view is replaced.
- **`RateLimitWindow` is already `Identifiable`**: Uses `let id = UUID()`, so `ForEach(data.windows)` works without explicit `id:` parameter.
- **No Playwright or E2E tests**: This is a native macOS Swift project, not a web project. Testing uses XCTest only.

## Design Specifications

### No Figma Designs Provided

No Figma URLs were provided for any task in this milestone. All design specifications below are derived from the task descriptions in the Orchestrator Context and the existing codebase patterns. The TECH_PLAN section in the Orchestrator Context provides detailed code snippets that serve as the design reference.

---

### Shared Design Tokens

#### Colors
- Progress bar fill: `.accentColor` (macOS system accent color — adapts to user preference and light/dark mode automatically)
- Progress bar track: `Color.secondary.opacity(0.2)` (system secondary with 20% opacity)
- Title text: default system color (primary label)
- Percentage text: `.secondary` foreground style
- Reset time text: `.secondary` foreground style
- Error icon: `.orange` foreground style (existing `ErrorView` pattern)

#### Typography
| Element | Font | Weight | Notes |
|---------|------|--------|-------|
| Window title (e.g. "Current session") | `.headline` | System default (bold) | Per TECH_PLAN |
| Percentage label (e.g. "39% used") | `.body` | System default | Per TECH_PLAN |
| Reset time (e.g. "Resets Mar 30 at 10am") | `.caption` | System default | `.secondary` color |
| App title ("Claude Code Usage") | `.headline` | System default | Existing pattern |
| Loading text | System default | System default | Existing `ProgressView` |
| Error text | `.caption` | System default | `.secondary` color, existing pattern |

#### Spacing
| Token | Value | Usage |
|-------|-------|-------|
| Popover width | 360pt | `.frame(width: 360)` on `ContentView` |
| Outer padding | System `.padding()` | `ContentView` container |
| Section spacing (between rate limit bars) | 16pt | `VStack spacing` in loaded state |
| Inner spacing (title/bar/reset within one section) | 4pt | `VStack spacing` within `RateLimitBarView` |
| Content-to-divider spacing | 12pt | `VStack spacing` in `ContentView` outer container |

#### Effects
| Token | Value | Usage |
|-------|-------|-------|
| Progress bar height | 8pt | `Capsule` frame height |
| Progress bar shape | `Capsule` (fully rounded) | Both track and fill |
| Border radius | Implicit via `Capsule` | Fully rounded ends |

---

### Design: P2-4 — Progress Bar UI Component

**Figma Sources**: No Figma URLs provided for this task.

**Recommendation**: Follow the TECH_PLAN code snippet and existing codebase patterns. The current `ContentView.swift` already contains a `RateLimitDataView` (lines 37-62) that displays rate limit windows as text-only. The new `RateLimitBarView` replaces this with a visual progress bar.

**Existing Components to Use**:
| Component | Location | Usage in Design |
|-----------|----------|-----------------|
| `RateLimitWindow` (model) | `Sources/ClaudeUsage/RateLimitModels.swift` | Data source — provides `displayName`, `utilization`, `resetsAt`, `resetDescription` |
| `RateLimitData` (model) | `Sources/ClaudeUsage/RateLimitModels.swift` | Container for `[RateLimitWindow]` |

**Components to Create**:
| Component | Purpose | Variants |
|-----------|---------|----------|
| `RateLimitBarView` | Renders a single rate limit window with title, progress bar, percentage, and reset time | Standard (session/weekly), Overage (with spending info) |

**Components to Modify**:
| Component | Modification Needed |
|-----------|---------------------|
| `RateLimitDataView` in `ContentView.swift` | Will be replaced in P2-5; no modification needed in P2-4 |

**Detailed Component Specifications**:

#### RateLimitBarView
**Purpose**: Renders a single rate limit window as a visual progress bar with title, percentage, and reset time.
**File**: `Sources/ClaudeUsage/RateLimitBarView.swift` (new file)

**Props Interface**:
```swift
struct RateLimitBarView: View {
    let window: RateLimitWindow
}
```

**Layout Structure** (top to bottom, VStack alignment: .leading, spacing: 4):
1. **Row 1 — Title + Percentage** (HStack):
   - Left: `Text(window.displayName)` — `.font(.headline)`
   - Spacer
   - Right: `Text("\(Int(window.utilization))% used")` — `.font(.body)`, `.foregroundStyle(.secondary)`
2. **Row 2 — Progress Bar** (GeometryReader, height: 8pt):
   - Track: `Capsule().fill(Color.secondary.opacity(0.2))` — full width, 8pt height
   - Fill: `Capsule().fill(Color.accentColor)` — width = `geo.size.width * min(window.utilization / 100, 1.0)`, 8pt height
   - Layered with `ZStack(alignment: .leading)`
3. **Row 3 — Reset Time**:
   - `Text(window.resetDescription)` — `.font(.caption)`, `.foregroundStyle(.secondary)`

**Implementation** (copy-paste ready for the implementation agent):
```swift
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
```

**States**:
- **0% utilization**: Fill bar has zero width; only track visible
- **50% utilization**: Fill bar spans half the track
- **100% utilization**: Fill bar spans full track width
- **>100% utilization**: Clamped to full width via `min(..., 1.0)`
- No hover, active, disabled, or focus states needed — this is a display-only component

**Accessibility Requirements**:
- [ ] Progress bar semantics: Consider adding `.accessibilityValue("\(Int(window.utilization)) percent used")` to the bar or container
- [ ] Text is readable at all system Dynamic Type sizes (SwiftUI handles this by default with semantic fonts)
- [ ] Color contrast: `.accentColor` on `.secondary.opacity(0.2)` track meets contrast requirements for graphical objects (3:1 per WCAG)

---

### Design: P2-5 — Redesign ContentView with Rate Limit Layout

**Figma Sources**: No Figma URLs provided for this task.

**Recommendation**: Follow the TECH_PLAN code snippet. The existing `ContentView.swift` already has the correct outer structure (title, state switch, divider, quit button). The main change is replacing `RateLimitDataView` with a `ForEach` over `RateLimitBarView`, and increasing section spacing to 16pt.

**Existing Components to Use**:
| Component | Location | Usage in Design |
|-----------|----------|-----------------|
| `ContentView` | `Sources/ClaudeUsage/ContentView.swift` | Outer shell — keep title, loading, error, divider, quit |
| `ErrorView` | `Sources/ClaudeUsage/ContentView.swift:64-83` | Keep as-is for error states |
| `UsageViewModel` | `Sources/ClaudeUsage/UsageViewModel.swift` | Data source — unchanged |

**Components to Create**: None — `RateLimitBarView` is created in P2-4.

**Components to Modify**:
| Component | Modification Needed |
|-----------|---------------------|
| `ContentView` | Replace `RateLimitDataView(data: data)` with `ForEach` over `RateLimitBarView` |
| `RateLimitDataView` | Remove entirely — replaced by inline `ForEach` + `RateLimitBarView` |

**Detailed Layout Specification**:

#### Updated ContentView
**Purpose**: Main popover content — shows rate limit progress bars or loading/error states.

**Layout Structure** (VStack alignment: .leading, spacing: 12):
1. **Title**: `Text("Claude Code Usage")` — `.font(.headline)`
2. **State switch**:
   - `.loading`: `ProgressView("Loading usage data...")`
   - `.loaded(let data)`: **VStack(alignment: .leading, spacing: 16)** containing `ForEach(data.windows) { window in RateLimitBarView(window: window) }`
   - `.error(let message)`: `ErrorView(message:onRetry:)` (unchanged)
3. **Divider**
4. **Quit button**: `Button("Quit") { NSApplication.shared.terminate(nil) }`

**Key differences from current code**:
- Loaded state uses 16pt spacing between bars (currently 12pt with dividers between sections)
- Remove `RateLimitDataView` struct entirely
- Remove dividers between individual rate limit sections (the progress bars provide enough visual separation)
- Popover width remains 360pt

**Implementation** (copy-paste ready):
```swift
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
```

**Window ordering**: The `data.windows` array should already be ordered by the API client: session (5h) -> weekly (7d) -> model-specific -> overage. No re-sorting needed in the view.

**Accessibility Requirements**:
- [ ] Keyboard navigation: Quit and Try Again buttons are focusable by default
- [ ] VoiceOver: Progress bars should announce utilization percentage
- [ ] Loading state announces via ProgressView semantics

---

### Design: P2-6 — Remove Old JSONL Token-Counting Code

**Figma Sources**: No Figma URLs provided for this task. This task has no UI component — it is a code cleanup task.

**Recommendation**: This is a pure deletion/cleanup task with no design implications. No visual changes result from this task.

**Files to Delete**:
| File | Reason |
|------|--------|
| `Sources/ClaudeUsage/JSONLParser.swift` | No longer needed — data comes from API |
| `Sources/ClaudeUsage/UsageAggregator.swift` | No longer needed |
| `Sources/ClaudeUsage/UsageModels.swift` | Old model types (`TokenUsage`, `SessionMessage`, `AggregatedUsage`, `WindowUsage`, `ModelUsage`) replaced by `RateLimitModels.swift` |
| `Tests/ClaudeUsageTests/JSONLParserTests.swift` | Tests for deleted code |
| `Tests/ClaudeUsageTests/UsageAggregationTests.swift` | Tests for deleted code |

**Constants to Remove from `Constants.swift`**:
| Constant | Line | Reason |
|----------|------|--------|
| `claudeBaseDir` | 4-5 | Only used by old JSONL parsing |
| `projectsDir` | 6 | Only used by old JSONL parsing |
| `fiveHourWindow` | 8 | Only used by old aggregation |
| `sevenDayWindow` | 9 | Only used by old aggregation |
| `modelDisplayNames` | 11-15 | Only used by old display code |

**Constants to Keep in `Constants.swift`**:
| Constant | Reason |
|----------|--------|
| `keychainService` | Used by `KeychainReader.swift` |
| `anthropicAPIURL` | Used by `AnthropicAPIClient.swift` |
| `anthropicVersion` | Used by `AnthropicAPIClient.swift` |
| `prefetchModel` | Used by `AnthropicAPIClient.swift` |
| `cacheDuration` | Used by `RateLimitModels.swift` |

**Also remove from `ContentView.swift`**: The `RateLimitDataView` struct (lines 37-62) should already be removed in P2-5. Confirm it is gone before P2-6 cleanup.

**No design tokens, components, or visual specifications apply to this task.**

## Implementation Log

### Summary
- **Tasks Completed**: 3
- **Tasks Blocked**: 0
- **Total Commits**: 3

---

### Task: P2-4 — Progress Bar UI Component

**Status**: SUCCESS

**Files Created**:
| File | Purpose |
|------|---------|
| `Sources/ClaudeUsage/RateLimitBarView.swift` | Reusable SwiftUI progress bar component displaying title, filled bar, percentage, and reset time |

**Files Modified**:
| File | Changes |
|------|---------|
| (none) | |

**Tests Added**:
| Test File | Coverage |
|-----------|---------|
| (none — display-only SwiftUI view with no testable logic; `swift test` unavailable due to missing Xcode) | |

**Verification Results**:
- TypeScript: N/A (Swift project)
- Swift Build: pass
- Tests: skipped (no Xcode installed — `swift test` fails with "no such module 'XCTest'")
- Build: pass

**Commit**:
- **Hash**: 9ad52aa
- **Message**: P2-4: Progress Bar UI Component

---

### Task: P2-5 — Redesign ContentView with Rate Limit Layout

**Status**: SUCCESS

**Files Created**:
| File | Purpose |
|------|---------|
| (none) | |

**Files Modified**:
| File | Changes |
|------|---------|
| `Sources/ClaudeUsage/ContentView.swift` | Replaced `RateLimitDataView` usage with `ForEach` over `RateLimitBarView` (16pt spacing); removed `RateLimitDataView` struct entirely |

**Tests Added**:
| Test File | Coverage |
|-----------|---------|
| (none — UI layout change, no new testable logic) | |

**Verification Results**:
- Swift Build: pass
- Tests: skipped (no Xcode installed)
- Build: pass

**Commit**:
- **Hash**: 93b3075
- **Message**: P2-5: Redesign ContentView with Rate Limit Layout

---

### Task: P2-6 — Remove Old JSONL Token-Counting Code

**Status**: SUCCESS

**Files Created**:
| File | Purpose |
|------|---------|
| (none) | |

**Files Modified**:
| File | Changes |
|------|---------|
| `Sources/ClaudeUsage/Constants.swift` | Removed old constants (claudeBaseDir, projectsDir, fiveHourWindow, sevenDayWindow, modelDisplayNames); kept API constants |

**Files Deleted**:
| File | Reason |
|------|--------|
| `Sources/ClaudeUsage/JSONLParser.swift` | Replaced by API-based data flow |
| `Sources/ClaudeUsage/UsageAggregator.swift` | Replaced by API-based data flow |
| `Sources/ClaudeUsage/UsageModels.swift` | Old types replaced by RateLimitModels.swift |
| `Tests/ClaudeUsageTests/JSONLParserTests.swift` | Tests for deleted code |
| `Tests/ClaudeUsageTests/UsageAggregationTests.swift` | Tests for deleted code |

**Verification Results**:
- Swift Build: pass
- Tests: skipped (no Xcode installed)
- Build: pass
- Dead code check: pass (no references to deleted types/constants remain)

**Commit**:
- **Hash**: 11704ed
- **Message**: P2-6: Remove Old JSONL Token-Counting Code

---

### Out-of-Scope Issues Found (across all tasks)
| ID | Found During | Description | Priority |
|----|-------------|-------------|----------|
| (none) | | | |

### Notes for Verification
- `swift test` cannot run in this environment (Command Line Tools only, no Xcode.app). Tests should be verified on a machine with Xcode installed.
- `.belmont/` tracking files (PRD.md, PROGRESS.md) were updated on disk but could not be included in git commits due to the symlink worktree limitation noted in previous sessions.
- The app should be visually tested by running `./build.sh && open ClaudeUsage.app` to confirm the progress bar layout renders correctly.
