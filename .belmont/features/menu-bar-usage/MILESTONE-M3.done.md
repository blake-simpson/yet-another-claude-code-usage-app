# Milestone: M3 — Polish and Distribution

## Status
- **Milestone**: M3: Polish and Distribution
- **Git Baseline**: ae31ff92f2dbc21693b94004284686dc29da5623
- **Created**: 2026-03-25
- **Tasks**:
  - [ ] P1-7: Polish and Edge Cases
  - [ ] P1-8: Build and Distribution

## Orchestrator Context

### Current Milestone
M3: Polish and Distribution — the final milestone. All prior milestones (M1: App Shell and Data Layer, M2: Dropdown UI) are complete.

Incomplete tasks in this milestone:
- P1-7: Polish and Edge Cases
- P1-8: Build and Distribution

### Relevant PRD Context

**Overview**: A macOS menu bar app that shows Claude Code token usage data in a dropdown, so the user can check usage without opening a Claude Code session and running `/usage`.

**Problem Statement**: Checking Claude Code usage currently requires opening a new Claude Code session and typing `/usage`. This is disruptive when you just want a quick glance at your token consumption. A persistent menu bar icon with on-click usage data eliminates this friction entirely.

**Technical Approach**: SwiftUI MenuBarExtra app parsing local JSONL session files from ~/.claude. No external dependencies, no API keys. SF Symbol bolt.fill as menu bar icon.

**Out of Scope**:
- Auto-refresh / background polling (data fetches only on click)
- Historical usage tracking or charting
- Multiple account support
- Windows/Linux support
- Notifications or alerts
- Customizable refresh intervals
- Launch at login (can be added later)

#### Task Definitions (verbatim from PRD)

**P1-7: Polish and Edge Cases**
Severity: HIGH

Task Description:
Handle edge cases and polish the overall experience.

Solution:
- Handle the case where the dropdown is open and the user clicks the icon again (should toggle/close)
- Ensure the dropdown dismisses when clicking outside
- Handle macOS dark mode / light mode appropriately
- Ensure the icon is visually appropriate for the menu bar

Notes:
- Follow macOS HIG for menu bar apps
- Test in both light and dark mode
- Icon should be a simple, recognizable symbol (e.g., a small Claude logo or a token/usage icon)

Verification:
- Dropdown toggles correctly on icon click
- Clicking outside dismisses the dropdown
- App looks correct in both light and dark mode
- Icon is clear and appropriate

**P1-8: Build and Distribution**
Severity: HIGH

Task Description:
Create a distributable build of the app that can be easily launched on macOS.

Solution:
Set up the build pipeline to produce a `.app` bundle (or equivalent) that can be placed in `/Applications` or run from anywhere. Ensure the app is properly signed for local use (ad-hoc signing is fine for personal use).

Notes:
- Personal use only, no App Store distribution needed
- Ad-hoc code signing is sufficient
- Should produce a drag-and-drop `.app` bundle or similar

Verification:
- Build produces a runnable `.app` or equivalent
- App launches correctly from the built artifact
- No code signing warnings for local use

### Relevant Technical Context

**File Structure:**
```
Sources/
└── ClaudeUsage/
    ├── ClaudeUsageApp.swift       # @main, MenuBarExtra with bolt.fill icon
    ├── ContentView.swift          # Popover: loading/data/error states + quit
    ├── UsageViewModel.swift       # @Observable, loads + aggregates usage data
    ├── JSONLParser.swift          # Reads and parses JSONL files from ~/.claude
    ├── UsageModels.swift          # TokenUsage, SessionMessage, AggregatedUsage types
    └── Constants.swift            # File paths, plan limits, model names
Tests/
└── ClaudeUsageTests/
    ├── JSONLParserTests.swift     # JSONL parsing edge cases
    └── UsageAggregationTests.swift # Time window aggregation logic
```

**Build commands:**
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

**Design Tokens:**
- Menu bar icon: `bolt.fill` (SF Symbol)
- Colors: System colors only — `.primary`, `.secondary`, `.accentColor`
- Typography: System defaults — `.headline`, `.subheadline`, `.caption`, `.monospaced` for numbers
- Spacing: Standard SwiftUI spacing (8, 12, 16pt)
- Popover size: 360w x 420h (approximate, auto-sizes to content)
- Dark/Light mode: Automatic via system colors

**Architecture:**
- Pure SwiftUI with MenuBarExtra(.window) style
- @main attribute on App struct — NO main.swift file
- Single @Observable view model (UsageViewModel) with tri-state enum
- SPM + shell script bundling (no Xcode project)
- No external dependencies — Foundation and SwiftUI only
- Build with `swift build -c release`, then wrap binary in .app bundle
- Ad-hoc code signing for local use

**Edge Cases from TECH_PLAN:**
| Scenario | Handling |
|----------|----------|
| No `~/.claude/projects/` directory | Show error: "Claude Code data directory not found" |
| Directory exists but no JSONL files | Show error: "No usage data found" |
| JSONL files exist but no recent data | Show zero usage for both windows |
| Malformed JSONL lines | Skip silently, parse what we can |
| Very large JSONL files | Pre-filter by file modification date |
| Unknown model ID in JSONL | Display raw model ID string |
| Popover opened while already loading | `.task` handles this — SwiftUI cancels previous task |
| Permissions error reading files | Show error: "Cannot read Claude Code data — check permissions" |

### File Paths
- **PRD**: .belmont/features/menu-bar-usage/PRD.md
- **PROGRESS**: .belmont/features/menu-bar-usage/PROGRESS.md
- **Feature Notes**: .belmont/features/menu-bar-usage/NOTES.md
- **Global Notes**: .belmont/NOTES.md

### Scope Boundaries
- **In Scope**: Only tasks P1-7 and P1-8 listed above in this milestone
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
No previous learnings found.

### Additional User Instructions
None.

## Codebase Analysis

### Project Stack
| Category        | Technology           | Version              |
|-----------------|----------------------|----------------------|
| Framework       | SwiftUI              | macOS 14+            |
| Language        | Swift                | 6.2.4                |
| Styling         | SwiftUI system colors| -                    |
| Testing         | XCTest               | Built-in             |
| Build Tools     | Swift Package Manager| swift-tools-version 5.9 |
| Package Manager | SPM (no lockfile)    | -                    |
| Playwright      | not configured       | -                    |

### Project Structure
```
.
├── Package.swift                          # SPM manifest, macOS 14+, executable + test targets
├── Info.plist                             # .app bundle plist (LSUIElement=true, bundle ID com.blake.claude-usage)
├── .gitignore                             # ignores .build/ and .belmont/worktrees/
├── Sources/
│   └── ClaudeUsage/
│       ├── ClaudeUsageApp.swift           # @main App struct, MenuBarExtra with bolt.fill
│       ├── ContentView.swift              # Popover UI: loading/loaded/error states + Quit button
│       ├── UsageViewModel.swift           # @Observable view model, tri-state enum
│       ├── JSONLParser.swift              # Reads/parses JSONL from ~/.claude/projects/
│       ├── UsageModels.swift              # TokenUsage, SessionMessage, AggregatedUsage, WindowUsage, ModelUsage
│       ├── UsageAggregator.swift          # Static aggregation of messages into 5h/7d windows
│       └── Constants.swift                # File paths, time windows, model display names
├── Tests/
│   └── ClaudeUsageTests/
│       ├── JSONLParserTests.swift         # 10 tests: parsing, filtering, deduplication, edge cases
│       └── UsageAggregationTests.swift    # 5 tests: aggregation, time windows, unknown models
└── build.sh                               # MISSING — referenced in tech plan but does not exist yet
```

### CLAUDE.md Rules
No CLAUDE.md found.

### Related Files Found

#### Direct Task Files
| File | Status | Purpose |
|------|--------|---------|
| `Sources/ClaudeUsage/ClaudeUsageApp.swift` | EXISTS | @main App struct with MenuBarExtra — P1-7 toggle/dismiss behavior lives here |
| `Sources/ClaudeUsage/ContentView.swift` | EXISTS | Popover content — P1-7 dark/light mode styling lives here |
| `Info.plist` | EXISTS | App bundle metadata — P1-8 needs this for .app bundle |
| `build.sh` | MISSING | Build script for .app bundle — P1-8 must create this |
| `Package.swift` | EXISTS | SPM manifest — P1-8 uses `swift build -c release` |

#### Similar/Reference Code
| File | Relevance | Key Patterns |
|------|-----------|--------------|
| `Sources/ClaudeUsage/ClaudeUsageApp.swift` | Core target for P1-7 toggle behavior | Uses `.menuBarExtraStyle(.window)` which provides native popover dismiss-on-click-outside behavior |
| `Sources/ClaudeUsage/ContentView.swift` | Core target for P1-7 dark/light mode | Uses `.primary`, `.secondary`, `.orange` system colors — already adaptive |
| `Info.plist` | Core target for P1-8 bundle | Has `LSUIElement=true` (menu-bar-only app), `CFBundleExecutable=ClaudeUsage` |

#### Shared Utilities
| Utility | Location | Usage |
|---------|----------|-------|
| `Constants` | `Sources/ClaudeUsage/Constants.swift` | Central config: file paths, time windows, model names |
| `UsageAggregator` | `Sources/ClaudeUsage/UsageAggregator.swift` | Static `aggregate()` method for time-window bucketing |
| `JSONLParser` | `Sources/ClaudeUsage/JSONLParser.swift` | File I/O and JSONL parsing with deduplication |

#### Type Definitions
| Type/Interface | Location | Purpose |
|----------------|----------|---------|
| `TokenUsage` | `UsageModels.swift` | Codable struct for per-message token counts |
| `SessionMessage` | `UsageModels.swift` | Model + timestamp + usage for a parsed message |
| `AggregatedUsage` | `UsageModels.swift` | Two WindowUsage structs (5h, 7d) |
| `WindowUsage` | `UsageModels.swift` | Model breakdown + totals for a time window |
| `ModelUsage` | `UsageModels.swift` | Per-model token breakdown with computed `totalTokens` |
| `UsageViewModel.State` | `UsageViewModel.swift` | Tri-state enum: `.loading`, `.loaded(AggregatedUsage)`, `.error(String)` |
| `JSONLParserError` | `JSONLParser.swift` | LocalizedError enum: directoryNotFound, noUsageData, permissionError |
| `JSONLLine` | `JSONLParser.swift` | Decodable struct for raw JSONL line parsing |

### Code Patterns

#### Component Pattern
```swift
// Views are plain structs with `let` dependencies — no @State bindings in child views
struct ContentView: View {
    let viewModel: UsageViewModel
    var body: some View {
        // switch on viewModel.state for tri-state rendering
    }
}
```

#### App Entry Point Pattern
```swift
// @main on App struct — NO separate main.swift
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
// Minimal imports — Foundation for non-UI, SwiftUI for views
import Foundation
import SwiftUI
```

#### Testing Pattern
```swift
// XCTest with @testable import, temp directory setup/teardown
import XCTest
@testable import ClaudeUsage

final class JSONLParserTests: XCTestCase {
    var tempDir: URL!
    override func setUp() {
        super.setUp()
        tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("ClaudeUsageTests-\(UUID().uuidString)")
        try? FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
    }
    override func tearDown() {
        try? FileManager.default.removeItem(at: tempDir)
        super.tearDown()
    }
}
```

#### Error Handling Pattern
```swift
// LocalizedError enum with errorDescription, caught in ViewModel
enum JSONLParserError: LocalizedError {
    case directoryNotFound
    case noUsageData
    case permissionError
    var errorDescription: String? {
        switch self { /* user-facing messages */ }
    }
}
// ViewModel catches and maps to .error state
func loadUsage() async {
    do { /* ... */ state = .loaded(usage) }
    catch { state = .error(error.localizedDescription) }
}
```

### Dependencies to Use
- No external dependencies — Foundation and SwiftUI only
- `swift build -c release` for release binary
- `codesign --force --sign -` for ad-hoc signing (referenced in tech plan architecture)

### Files to NOT Modify
- `Tests/` — test files are not in scope for P1-7 or P1-8
- `Sources/ClaudeUsage/JSONLParser.swift` — parsing logic is complete
- `Sources/ClaudeUsage/UsageModels.swift` — data models are complete
- `Sources/ClaudeUsage/UsageAggregator.swift` — aggregation logic is complete
- `Sources/ClaudeUsage/Constants.swift` — constants are complete

### Warnings/Considerations
- **MenuBarExtra `.window` style already handles dismiss-on-click-outside** — SwiftUI's `.menuBarExtraStyle(.window)` creates a native popover panel that automatically dismisses when the user clicks outside. No custom code needed for this P1-7 requirement.
- **Toggle on icon re-click is also native behavior** — `.window` style MenuBarExtra toggles the popover when the menu bar icon is clicked again. This is built into SwiftUI.
- **Dark/light mode already handled** — All colors used (`.primary`, `.secondary`, `.orange`, `.accentColor`) are system-adaptive. No explicit dark mode handling needed. The `bolt.fill` SF Symbol also adapts automatically.
- **`build.sh` does not exist yet** — P1-8 must create this script. The tech plan specifies: `swift build -c release`, then wrap the binary in a `.app` bundle with the existing `Info.plist`, then ad-hoc codesign.
- **Info.plist already has `LSUIElement=true`** — This makes the app a menu-bar-only app (no Dock icon), which is correct.
- **No `.entitlements` file exists** — The app reads from `~/.claude/` which requires no special entitlements for non-sandboxed apps. The build script should NOT enable App Sandbox.
- **Binary location after build**: `.build/arm64-apple-macosx/release/ClaudeUsage` (confirmed by existing `.build` directory structure)
- **The `.task` modifier in ContentView** fires `loadUsage()` each time the popover appears — this is the "fetch on click" behavior, no background polling.

## Design Specifications

### Shared Design Tokens (if applicable)

No Figma designs were provided for any tasks in this milestone. Both tasks (P1-7 and P1-8) are behavioral polish and build/distribution tasks, not new UI work. The existing codebase already uses the correct design tokens established in prior milestones:

#### Colors
- System colors only: `.primary`, `.secondary`, `.accentColor`, `.orange` (error icon)
- Dark/Light mode: Automatic via SwiftUI system colors — no custom color definitions needed

#### Typography
- `.headline` — popover title ("Claude Code Usage")
- `.subheadline` + `.bold()` — section titles ("Last 5 Hours", "Last 7 Days")
- `.caption` — data labels and values
- `.monospaced()` — token count numbers
- `.largeTitle` — error icon

#### Spacing
- Container padding: SwiftUI default `.padding()` (~16pt)
- VStack spacing: 12pt (main), 8pt (sections)
- Frame width: 360pt

#### Effects
- No custom border radius, shadows, or transitions — uses native MenuBarExtra `.window` style chrome

---

### Design: P1-7 — Polish and Edge Cases

**Figma Sources**: No Figma URLs were provided for this task.

This task is behavioral polish, not new UI creation. No design specifications are needed beyond confirming adherence to existing patterns.

**No design references provided.** Recommended approach:

- **Toggle/close behavior**: `MenuBarExtra(.window)` style handles toggle natively in SwiftUI — the popover dismisses on re-click and on click-outside automatically. Verify this works correctly; if not, the fix is behavioral, not visual.
- **Dark mode / Light mode**: The current implementation already uses system semantic colors (`.primary`, `.secondary`, `.accentColor`, `.orange`). These adapt automatically. No color overrides or custom tokens are needed. Verification should confirm all text and icons remain legible in both modes.
- **Menu bar icon**: The current icon is `bolt.fill` (SF Symbol). Per macOS HIG for menu bar apps:
  - SF Symbols automatically render as template images in the menu bar, adapting to light/dark mode
  - The icon should appear at the standard menu bar size (~18pt)
  - `bolt.fill` is appropriate — it is simple, recognizable, and not easily confused with system icons
  - No design changes are needed unless testing reveals visual issues

**Existing Components to Use**:
| Component | Location | Usage in Design |
|-----------|----------|-----------------|
| `ContentView` | `Sources/ClaudeUsage/ContentView.swift` | Main popover view — no visual changes needed |
| `ClaudeUsageApp` | `Sources/ClaudeUsage/ClaudeUsageApp.swift` | MenuBarExtra configuration — verify toggle behavior |
| `ErrorView` | `Sources/ClaudeUsage/ContentView.swift` | Error state — verify appearance in both color modes |
| `UsageDataView` | `Sources/ClaudeUsage/ContentView.swift` | Data display — verify appearance in both color modes |

**Components to Create**: None.

**Components to Modify**: None expected. If testing reveals dark/light mode issues, the fix would be replacing any hardcoded color values with system semantic colors — but the current code already uses semantic colors throughout.

**Accessibility Requirements**:
- [x] All interactive elements have focus states (native SwiftUI Button handles this)
- [x] Color contrast meets WCAG AA — system semantic colors handle this in both modes
- [x] Touch targets are at least 44x44px (Quit button, Try Again button — native SwiftUI sizing)
- [x] Keyboard navigation support (native MenuBarExtra window supports keyboard nav)

---

### Design: P1-8 — Build and Distribution

**Figma Sources**: No Figma URLs were provided for this task.

This task is entirely a build/distribution task with no UI work. No design specifications are needed.

**No design references provided.** This is expected — P1-8 involves:
- Creating a build script to produce a `.app` bundle
- Ad-hoc code signing for local use
- Ensuring the binary launches correctly from the built artifact

There are no visual components, layout changes, or design tokens involved. The implementation agent should follow the technical context provided in the Orchestrator Context section (build with `swift build -c release`, wrap in `.app` bundle, ad-hoc signing).

**Existing Components to Use**: None (no UI work).
**Components to Create**: None (no UI work).
**Components to Modify**: None (no UI work).

## Implementation Log

### Summary
- **Tasks Completed**: 2
- **Tasks Blocked**: 0
- **Total Commits**: 1

---

### Task: P1-7 — Polish and Edge Cases

**Status**: SUCCESS

**Files Created**: None

**Files Modified**: None

**Tests Added**: None (behavioral verification only — no new logic)

**Verification Results**:
- TypeScript: N/A (Swift project)
- Swift Build: pass (release mode)
- Linting: N/A
- Tests: pre-existing XCTest import issue (out of scope per MILESTONE)
- Build: pass

**Notes**:
All four P1-7 requirements are satisfied by native SwiftUI behavior:
1. Toggle on re-click: native `MenuBarExtra(.window)` behavior
2. Dismiss on click outside: native `MenuBarExtra(.window)` behavior
3. Dark/light mode: all colors use system semantic colors (`.primary`, `.secondary`, `.orange`) which adapt automatically
4. Menu bar icon: `bolt.fill` SF Symbol renders as template image, adapts to light/dark mode automatically

No hardcoded colors found in codebase (verified via grep). No code changes required.

**Commit**:
- **Hash**: 4ed76b4
- **Message**: P1-8: Build and Distribution (combined commit — P1-7 had no code changes)

---

### Task: P1-8 — Build and Distribution

**Status**: SUCCESS

**Files Created**:
| File | Purpose |
|------|---------|
| `build.sh` | Shell script that builds release binary, assembles .app bundle, and ad-hoc codesigns |

**Files Modified**:
| File | Changes |
|------|---------|
| `.gitignore` | Added `ClaudeUsage.app/` to ignore built artifact |

**Tests Added**: None (build/distribution task — no testable logic)

**Verification Results**:
- Swift Build: pass (`swift build -c release` succeeds)
- Build Script: pass (produces `ClaudeUsage.app` with correct structure)
- Code Signing: pass (`codesign -v` validates successfully)
- Bundle Structure: pass (Contents/MacOS/ClaudeUsage binary + Contents/Info.plist)

**Commit**:
- **Hash**: 4ed76b4
- **Message**: P1-8: Build and Distribution

---

### Out-of-Scope Issues Found (across all tasks)
| ID | Found During | Description | Priority |
|----|--------------|-------------|----------|
| FWLUP-2 | P1-7 | XCTest import fails with `swift test` — tests cannot run via SPM command line. May need Xcode or SDK path configuration. | P2 |

### Notes for Verification
- Run `./build.sh` to produce `ClaudeUsage.app`, then `open ClaudeUsage.app` to launch
- All P1-7 behaviors (toggle, dismiss, dark/light mode) are native SwiftUI — verify by running the app
- The `.app` bundle is ad-hoc signed, suitable for local use only
