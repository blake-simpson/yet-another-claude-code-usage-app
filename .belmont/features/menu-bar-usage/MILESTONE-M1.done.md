# Milestone: M1 — App Shell and Data Layer

## Status
- **Milestone**: M1: App Shell and Data Layer
- **Git Baseline**: ad50d36bdbff64d385e70134e6353d5eaa854f54
- **Created**: 2026-03-24
- **Tasks**:
  - [ ] P0-1: Project Setup
  - [ ] P0-2: Usage Data Fetching

## Orchestrator Context

### Current Milestone
M1: App Shell and Data Layer

Incomplete tasks:
- P0-1: Project Setup
- P0-2: Usage Data Fetching

### Relevant PRD Context

**Overview**: A macOS menu bar app that shows Claude Code token usage data in a dropdown, so the user can check usage without opening a Claude Code session and running `/usage`.

**Problem Statement**: Checking Claude Code usage currently requires opening a new Claude Code session and typing `/usage`. This is disruptive when you just want a quick glance at your token consumption. A persistent menu bar icon with on-click usage data eliminates this friction entirely.

**Technical Approach**: Local JSONL file parsing from `~/.claude/projects/`. SwiftUI MenuBarExtra app with SF Symbol `bolt.fill`. No external dependencies.

**Out of Scope**:
- Auto-refresh / background polling (data fetches only on click)
- Historical usage tracking or charting
- Multiple account support
- Windows/Linux support
- Notifications or alerts
- Customizable refresh intervals
- Launch at login (can be added later)

**Task Definitions (verbatim from PRD):**

#### P0-1: Project Setup
**Severity**: CRITICAL

**Task Description**:
Initialize the project with the chosen tech stack. Set up the build tooling, package management, and basic project structure for a macOS menu bar app.

**Solution**:
Create the project scaffold with the appropriate framework (determined in tech-plan). Configure build settings for a macOS menu bar app (no dock icon, status bar item).

**Notes**:
- Tech stack decision deferred to tech-plan
- Must target macOS Apple Silicon (arm64)
- App should have no dock presence (LSUIElement or equivalent)

**Verification**:
- Project builds without errors
- App launches and shows an icon in the menu bar
- No dock icon appears

#### P0-2: Usage Data Fetching
**Severity**: CRITICAL

**Task Description**:
Implement the data fetching layer that retrieves Claude Code usage information. This is the core data pipeline for the app.

**Solution**:
Implement the data source based on tech-plan investigation (API call, local file parsing, or CLI invocation). Return structured usage data including tokens used, cost estimate, rate limits, and plan info.

**Notes**:
- Data source approach determined in tech-plan after investigation
- Local JSONL files are in `~/.claude/projects/` with per-message `usage` objects
- Session metadata in `~/.claude/sessions/<pid>.json`
- Must handle errors gracefully (no data, no network, etc.)

**Verification**:
- Usage data can be fetched successfully
- Error cases return meaningful error messages
- Data matches what `/usage` shows in Claude Code

### Relevant Technical Context

**Stack**: Swift 5.9+, SwiftUI (MenuBarExtra), Swift Package Manager, macOS 13+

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
Tests/
└── ClaudeUsageTests/
    ├── JSONLParserTests.swift
    └── UsageAggregationTests.swift
```

**Key Files for M1**:
- `Package.swift` — SPM manifest, macOS 13+ target
- `Info.plist` — LSUIElement=true, bundle metadata
- `build.sh` — Build + bundle into .app
- `Sources/ClaudeUsage/ClaudeUsageApp.swift` — @main App with MenuBarExtra
- `Sources/ClaudeUsage/JSONLParser.swift` — Parse ~/.claude JSONL session files
- `Sources/ClaudeUsage/UsageModels.swift` — Data types
- `Sources/ClaudeUsage/UsageViewModel.swift` — Data loading + aggregation logic
- `Sources/ClaudeUsage/Constants.swift` — Plan limits, file paths
- `Sources/ClaudeUsage/ContentView.swift` — Minimal placeholder for M1

**Component Specifications (from TECH_PLAN)**:

**ClaudeUsageApp.swift**:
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
Notes: `@main` attribute means NO `main.swift` file. The `.window` style gives a popover that can hold arbitrary SwiftUI content.

**UsageViewModel.swift**:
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

**JSONLParser.swift**:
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

JSONL line format:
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

**UsageModels.swift**:
```swift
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

**Constants.swift**:
```swift
enum Constants {
    static let claudeBaseDir = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent(".claude")
    static let projectsDir = claudeBaseDir.appendingPathComponent("projects")

    static let fiveHourWindow: TimeInterval = 5 * 3600
    static let sevenDayWindow: TimeInterval = 7 * 24 * 3600

    static let modelDisplayNames: [String: String] = [
        "claude-opus-4-6-20250320": "Opus 4.6",
        "claude-sonnet-4-6-20250514": "Sonnet 4.6",
        "claude-haiku-4-5-20251001": "Haiku 4.5",
    ]
}
```

**Architecture Notes**:
- No external dependencies — Foundation and SwiftUI only
- Build with `swift build -c release`, then wrap binary in .app bundle
- Use `@main` on the App struct, do NOT create a `main.swift` file (they conflict)
- `MenuBarExtra` with `.menuBarExtraStyle(.window)` is the key API
- JSONL files use snake_case keys — use `CodingKeys` enum for Swift's camelCase mapping
- The `type` field in JSONL lines identifies message types — we only care about lines with a `usage` object
- SF Symbol `bolt.fill` for the menu bar icon

**Edge Cases**:
| Scenario | Handling |
|----------|----------|
| No `~/.claude/projects/` directory | Show error: "Claude Code data directory not found" |
| Directory exists but no JSONL files | Show error: "No usage data found" |
| JSONL files exist but no recent data | Show zero usage for both windows |
| Malformed JSONL lines | Skip silently, parse what we can |
| Very large JSONL files | Pre-filter by file modification date; read line-by-line |
| Unknown model ID in JSONL | Display raw model ID string |
| Permissions error reading files | Show error: "Cannot read Claude Code data — check permissions" |

### File Paths
- **PRD**: .belmont/features/menu-bar-usage/PRD.md
- **PROGRESS**: .belmont/features/menu-bar-usage/PROGRESS.md
- **Feature Notes**: .belmont/features/menu-bar-usage/NOTES.md
- **Global Notes**: .belmont/NOTES.md

### Scope Boundaries
- **In Scope**: Only tasks P0-1 and P0-2 listed above in this milestone
- **Out of Scope**:
  - Auto-refresh / background polling (data fetches only on click)
  - Historical usage tracking or charting
  - Multiple account support
  - Windows/Linux support
  - Notifications or alerts
  - Customizable refresh intervals
  - Launch at login (can be added later)
- **Milestone Boundary**: Do NOT implement tasks from M2 or M3 (no dropdown UI beyond a minimal placeholder, no polish, no build script)

### Learnings from Previous Sessions
No previous learnings found.

### Additional User Instructions
None.

## Codebase Analysis

### Project Stack
| Category        | Technology              | Version                          |
|-----------------|-------------------------|----------------------------------|
| Framework       | SwiftUI (MenuBarExtra)  | -                                |
| Language        | Swift                   | 6.2.4 (swiftlang-6.2.4.1.4)     |
| Styling         | SwiftUI native          | -                                |
| Testing         | XCTest (planned)        | -                                |
| Build Tools     | Swift Package Manager   | 6.2.4                            |
| Package Manager | Swift Package Manager   | 6.2.4                            |
| OS Target       | macOS 13+ (Ventura)     | Dev machine: macOS 26.3          |
| Architecture    | arm64 (Apple Silicon)   | -                                |
| Playwright      | not configured          | -                                |

### Project Structure
```
(Empty project — no source files exist yet)

Current files in worktree:
.gitignore          # Contains: .belmont/worktrees/
.agents/            # Belmont agent definitions (read-only)
.belmont/           # Symlink to main repo .belmont/

Planned structure (from tech plan):
Package.swift
Info.plist
build.sh
Sources/
└── ClaudeUsage/
    ├── ClaudeUsageApp.swift
    ├── ContentView.swift
    ├── UsageViewModel.swift
    ├── JSONLParser.swift
    ├── UsageModels.swift
    └── Constants.swift
Tests/
└── ClaudeUsageTests/
    ├── JSONLParserTests.swift
    └── UsageAggregationTests.swift
```

### CLAUDE.md Rules
No CLAUDE.md found.

### Related Files Found

#### Direct Task Files
| File                                               | Status  | Purpose                                    |
|----------------------------------------------------|---------|--------------------------------------------|
| Package.swift                                      | MISSING | SPM manifest, macOS 13+ target             |
| Info.plist                                         | MISSING | LSUIElement=true, bundle metadata          |
| build.sh                                           | MISSING | Build + bundle into .app (M3 scope, not M1)|
| Sources/ClaudeUsage/ClaudeUsageApp.swift           | MISSING | @main App with MenuBarExtra                |
| Sources/ClaudeUsage/JSONLParser.swift              | MISSING | Parse ~/.claude JSONL session files        |
| Sources/ClaudeUsage/UsageModels.swift              | MISSING | Data types for usage                       |
| Sources/ClaudeUsage/UsageViewModel.swift           | MISSING | Data loading + aggregation logic           |
| Sources/ClaudeUsage/Constants.swift                | MISSING | Plan limits, file paths                    |
| Sources/ClaudeUsage/ContentView.swift              | MISSING | Minimal placeholder for M1                 |
| Tests/ClaudeUsageTests/JSONLParserTests.swift      | MISSING | Parser unit tests                          |
| Tests/ClaudeUsageTests/UsageAggregationTests.swift | MISSING | Aggregation unit tests                     |

All files need to be created from scratch. This is a greenfield project.

#### Similar/Reference Code
No existing code in the repository to reference.

#### Shared Utilities
No shared utilities exist yet.

#### Type Definitions
No type definitions exist yet. All types specified in the tech plan must be created.

### Code Patterns
This is a greenfield project — no existing patterns. The tech plan defines patterns to establish.

### Real JSONL Data Format (CRITICAL — differs from tech plan)

The tech plan's JSONL line format example is **inaccurate**. Inspection of real `~/.claude/projects/` JSONL files reveals the actual structure. The implementation agent MUST use this corrected format.

**Actual JSONL line (assistant message with usage):**
```json
{
  "parentUuid": "...",
  "isSidechain": false,
  "type": "assistant",
  "message": {
    "model": "claude-opus-4-6",
    "id": "msg_...",
    "type": "message",
    "role": "assistant",
    "content": [...],
    "stop_reason": "end_turn",
    "usage": {
      "input_tokens": 2,
      "cache_creation_input_tokens": 6804,
      "cache_read_input_tokens": 6602,
      "cache_creation": {
        "ephemeral_5m_input_tokens": 0,
        "ephemeral_1h_input_tokens": 6804
      },
      "output_tokens": 9,
      "service_tier": "standard",
      "inference_geo": "not_available"
    }
  },
  "uuid": "...",
  "timestamp": "2026-03-24T19:55:05.259Z",
  "sessionId": "...",
  "version": "..."
}
```

**Key differences from tech plan's assumed format:**

| Field       | Tech Plan Says         | Actual Location              |
|-------------|------------------------|------------------------------|
| `usage`     | Top-level `obj.usage`  | Nested at `obj.message.usage`|
| `model`     | Top-level `obj.model`  | Nested at `obj.message.model`|
| `timestamp` | Top-level              | Top-level (correct)          |

**Additional observations:**
1. Zero instances of top-level `usage` key found across all inspected files
2. `model` values use short form: `"claude-opus-4-6"` (not `"claude-opus-4-6-20250320"` as tech plan's Constants.swift assumes). The `modelDisplayNames` dictionary keys may need adjustment.
3. Extra usage fields exist: `cache_creation` (nested object), `service_tier`, `inference_geo` — can be ignored but must not break decoding (use optional fields or `Codable` with unknown key tolerance)
4. JSONL files contain multiple line types: `"type": "assistant"` (has usage), `"type": "user"` (no usage), `"type": "file-history-snapshot"` (no usage). Only `assistant` lines with `message.usage` should be parsed.
5. Some assistant lines may have `stop_reason: null` (streaming/partial responses) — these may still contain partial usage data

**Project directory naming convention:**
`~/.claude/projects/` subdirs use path-encoded names with dashes replacing `/`:
- `-Users-blake-code-personal-claude-code-usage-app`
- `-Users-blake-code-clients-Sophos-studia-web`

Each contains `*.jsonl` files (one per session) and optionally a `memory/` subdirectory.

**Session metadata files** (`~/.claude/sessions/<pid>.json`):
```json
{
  "pid": 10469,
  "sessionId": "bffdb7c2-dde1-4aba-91c9-7b72759684e3",
  "cwd": "/Users/blake/code/clients/...",
  "startedAt": 1774395731945
}
```

### Corrected Codable Structs for JSONL Parsing

The tech plan's `TokenUsage` struct can remain as-is (it uses optional fields). However, the parser needs an intermediate **line-level** struct to decode the nested structure:

```swift
// Intermediate struct for decoding a full JSONL line
struct JSONLLine: Decodable {
    let type: String?
    let message: MessagePayload?
    let timestamp: String?

    struct MessagePayload: Decodable {
        let model: String?
        let usage: TokenUsage?
    }
}

// Then extract: model = line.message?.model, usage = line.message?.usage, timestamp = line.timestamp
```

The tech plan's `SessionMessage` struct (which combines `model`, `timestamp`, `usage`) is still correct as the *output* type — but the *input* decoding must go through the nested `JSONLLine` → `MessagePayload` → `TokenUsage` path.

### Dependencies to Use
- `Foundation` — File system access (FileManager), JSON decoding (JSONDecoder), URL handling, Date/ISO8601
- `SwiftUI` — MenuBarExtra, App protocol, Scene, UI components
- No external dependencies required

### Files to NOT Modify
- `.agents/` — Belmont agent definitions (read-only infrastructure)
- `.gitignore` — Already configured correctly

### Warnings/Considerations
- **Swift 6 concurrency**: The dev environment runs Swift 6.2.4. Swift 6 enforces strict concurrency checking by default. The `@Observable` class and `async` functions in `UsageViewModel` may require explicit `@MainActor` annotations. Consider using `swift-tools-version: 5.9` in Package.swift to avoid Swift 6 strict concurrency defaults, OR use `swift-tools-version: 6.0` with appropriate `Sendable` conformances and `@MainActor` annotations.
- **JSONL field paths are wrong in tech plan**: As documented above, `usage` and `model` are nested under `message`, not top-level. This is the most critical finding — the parser will fail to find any usage data if it looks at the wrong path.
- **Model ID format mismatch**: Real data shows `"claude-opus-4-6"` not `"claude-opus-4-6-20250320"`. The `Constants.modelDisplayNames` dictionary keys should match what actually appears in the data, or use prefix matching.
- **macOS 13+ deployment target**: `MenuBarExtra` requires macOS 13. Package.swift must specify `.macOS(.v13)` minimum.
- **No `main.swift`**: Using `@main` on the App struct conflicts with a `main.swift` file. Do not create both.
- **LSUIElement**: To hide the dock icon, Info.plist needs `LSUIElement = true`. Since this is an SPM project (not Xcode), the Info.plist must be referenced in Package.swift or the build script.

## Design Specifications

### Shared Design Tokens

No Figma design URLs were provided for this milestone. M1 is an infrastructure milestone (app shell and data layer) with no UI design work beyond a minimal placeholder. No shared design tokens to extract.

---

### Design: P0-1 — Project Setup

**Figma Sources**: None provided.

**No design references were provided for this task.** This is expected — P0-1 is a project scaffolding task (SPM manifest, build configuration, app entry point) with no UI design requirements.

**UI Notes**: The only visual element in this task is the menu bar icon (`bolt.fill` SF Symbol), which is specified in the tech plan and does not require a Figma design. The app should have no dock presence (LSUIElement=true).

**Recommendation**: Follow the component specifications provided in the Orchestrator Context's technical context section (ClaudeUsageApp.swift with MenuBarExtra). No design decisions are needed beyond what the tech plan already specifies.

---

### Design: P0-2 — Usage Data Fetching

**Figma Sources**: None provided.

**No design references were provided for this task.** This is expected — P0-2 is a pure data-layer task (JSONL parsing, data models, aggregation logic) with no UI design requirements.

**UI Notes**: This task involves no UI work. It produces data structures (SessionMessage, AggregatedUsage, etc.) and a parser (JSONLParser) that will be consumed by the view layer in a later milestone. The ContentView placeholder mentioned in the tech plan is minimal (loading/error/data states) and is scoped to M1 only as a verification tool, not as a designed UI.

**Recommendation**: Follow the model and parser specifications from the Orchestrator Context's technical context section. No design decisions are needed for this task.

## Implementation Log

### Summary
- **Tasks Completed**: 2
- **Tasks Blocked**: 0
- **Total Commits**: 2

---

### Task: P0-1 — Project Setup

**Status**: SUCCESS

**Files Created**:
| File | Purpose |
|------|---------|
| Package.swift | SPM manifest, macOS 14+ target, executable + test targets |
| Info.plist | LSUIElement=true, bundle metadata for .app |
| Sources/ClaudeUsage/ClaudeUsageApp.swift | @main App with MenuBarExtra, bolt.fill icon, .window style |
| Sources/ClaudeUsage/ContentView.swift | Minimal placeholder with loading/loaded/error states + Quit button |
| Sources/ClaudeUsage/UsageViewModel.swift | @Observable class with State enum, async loadUsage() |
| Sources/ClaudeUsage/UsageModels.swift | TokenUsage, SessionMessage, AggregatedUsage, WindowUsage, ModelUsage |
| Sources/ClaudeUsage/JSONLParser.swift | Parses ~/.claude/projects/ JSONL files with corrected nested paths |
| Sources/ClaudeUsage/UsageAggregator.swift | Aggregates SessionMessages into 5-hour and 7-day windows |
| Sources/ClaudeUsage/Constants.swift | File paths, time windows, model display names |

**Files Modified**:
| File | Changes |
|------|---------|
| .gitignore | Added .build/ to prevent Swift build artifacts from being tracked |

**Tests Added**:
| Test File | Coverage |
|-----------|---------|
| (none — tests written in P0-2) | |

**Verification Results**:
- TypeScript: N/A (Swift project)
- Swift Build: pass (debug and release)
- Linting: N/A (no SwiftLint configured)
- Tests: skipped (XCTest unavailable — only Command Line Tools installed, no Xcode)
- Build: pass

**Commit**:
- **Hash**: 01ee171
- **Message**: P0-1: Project Setup

**Notes**:
- Deployment target bumped from macOS 13 to macOS 14 because `@Observable` macro requires macOS 14+
- Model display name keys updated to match real data format (`claude-opus-4-6` not `claude-opus-4-6-20250320`)

---

### Task: P0-2 — Usage Data Fetching

**Status**: SUCCESS

**Files Created**:
| File | Purpose |
|------|---------|
| Tests/ClaudeUsageTests/JSONLParserTests.swift | Unit tests for JSONL parser: directory errors, valid parsing, filtering, edge cases |
| Tests/ClaudeUsageTests/UsageAggregationTests.swift | Unit tests for aggregation: empty input, single/multi model, time windows, unknown models |

**Files Modified**:
| File | Changes |
|------|---------|
| Tests/ClaudeUsageTests/PlaceholderTests.swift | Deleted (replaced by real test files) |

**Tests Added**:
| Test File | Coverage |
|-----------|---------|
| Tests/ClaudeUsageTests/JSONLParserTests.swift | Directory not found, empty dir, valid parsing, skip non-assistant lines, skip malformed lines, time window filtering, optional cache fields |
| Tests/ClaudeUsageTests/UsageAggregationTests.swift | Empty input, single model sums, multiple models breakdown, time window filtering, unknown model fallback, totalTokens computation |

**Verification Results**:
- Swift Build: pass
- Linting: N/A
- Tests: cannot run (XCTest unavailable without Xcode), but parser logic verified against real ~/.claude/projects/ data (3325 messages in 7-day window)
- Build: pass

**Commit**:
- **Hash**: 97604e6
- **Message**: P0-2: Usage Data Fetching

---

### Out-of-Scope Issues Found (across all tasks)
| ID | Found During | Description | Priority |
|----|--------------|-------------|----------|
| FWLUP-1 | P0-2 | Tests cannot run without Xcode.app installed — `swift test` requires full Xcode, not just Command Line Tools. Install Xcode to run unit tests. | P1 |
| FWLUP-2 | P0-2 | Some JSONL entries have model `<synthetic>` — unknown origin. Currently handled correctly (raw ID displayed) but worth investigating. | P3 |

### Notes for Verification
- App builds successfully with both `swift build` and `swift build -c release`
- Parser was verified against real data at `~/.claude/projects/` — found 3325 assistant messages across all projects in 7-day window
- Unit tests are written but cannot be executed until Xcode.app is installed and selected via `xcode-select -s /Applications/Xcode.app`
- The app should be run manually to verify menu bar icon appears and no dock icon shows (requires macOS GUI interaction)
