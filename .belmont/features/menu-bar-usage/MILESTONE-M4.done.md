# Milestone: M4 — Keychain Auth & Rate Limit API

## Status
- **Milestone**: M4: Keychain Auth & Rate Limit API
- **Git Baseline**: 5439aae5bfd148b3a2cb19b9a9357da88594f40f
- **Created**: 2026-03-25
- **Tasks**:
  - [ ] P2-1: Read OAuth Token from macOS Keychain
  - [ ] P2-2: API Call and Header Parsing
  - [ ] P2-3: Rate Limit Data Model

## Orchestrator Context

### Current Milestone
M4: Keychain Auth & Rate Limit API — all 3 tasks are incomplete.

Tasks:
- P2-1: Read OAuth Token from macOS Keychain
- P2-2: API Call and Header Parsing
- P2-3: Rate Limit Data Model

### Relevant PRD Context

**Overview**: A macOS menu bar app that shows Claude Code token usage data in a dropdown, so the user can check usage without opening a Claude Code session and running `/usage`.

**Problem Statement**: Checking Claude Code usage currently requires opening a new Claude Code session and typing `/usage`. This is disruptive when you just want a quick glance at your token consumption. A persistent menu bar icon with on-click usage data eliminates this friction entirely.

**Phase 2 Data Source Research**:
The rate limit data comes from **HTTP response headers** on Anthropic API responses. Claude Code itself makes a prefetch call (`messages.create({max_tokens: 1})`) specifically to read these headers.

**Headers available:**
- `anthropic-ratelimit-unified-5h-utilization` — float 0-1, percentage of 5-hour session limit used
- `anthropic-ratelimit-unified-5h-reset` — Unix epoch seconds when 5-hour window resets
- `anthropic-ratelimit-unified-7d-utilization` — float 0-1, percentage of 7-day weekly limit used
- `anthropic-ratelimit-unified-7d-reset` — Unix epoch seconds when 7-day window resets
- `anthropic-ratelimit-unified-overage-status` — overage/extra usage status
- `anthropic-ratelimit-unified-overage-reset` — Unix epoch seconds when overage resets
- `anthropic-ratelimit-unified-overage-disabled-reason` — e.g. "out_of_credits"
- `anthropic-ratelimit-unified-representative-claim` — which claim is most relevant
- `anthropic-ratelimit-unified-fallback` — fallback availability
- `anthropic-ratelimit-unified-status` — overall status ("allowed", "rejected", "allowed_warning")
- `anthropic-ratelimit-unified-reset` — overall reset time

**Authentication:**
- Claude Code stores an OAuth token in macOS Keychain under service name `Claude Code-credentials`
- The value is JSON: `{"claudeAiOauth":{"accessToken":"sk-ant-oat01-..."}}`
- Use `Authorization: Bearer <accessToken>` header
- The API endpoint is `https://api.anthropic.com/v1/messages`
- Required header: `anthropic-version: 2023-06-01`

**Minimal API call (to get headers cheaply):**
```
POST https://api.anthropic.com/v1/messages
Authorization: Bearer <token>
anthropic-version: 2023-06-01
Content-Type: application/json

{"model":"claude-haiku-4-5-20251001","max_tokens":1,"messages":[{"role":"user","content":"."}]}
```

---

**Task Definitions (verbatim from PRD):**

#### P2-1: Read OAuth Token from macOS Keychain
**Severity**: CRITICAL

**Task Description**:
Implement a KeychainReader that reads the Claude Code OAuth access token from the macOS Keychain. This token is needed to authenticate API calls to Anthropic.

**Solution**:
Use the macOS Security framework (`SecItemCopyMatching`) to read the generic password stored under service name `Claude Code-credentials`. Parse the JSON value to extract `claudeAiOauth.accessToken`. Handle errors gracefully (keychain access denied, no entry found, malformed JSON).

**Notes**:
- Service name in Keychain: `Claude Code-credentials`
- The stored value is JSON: `{"claudeAiOauth":{"accessToken":"sk-ant-oat01-..."}}`
- The app's entitlements must allow Keychain access — for ad-hoc signed apps this should work by default
- If keychain access fails, show a clear error message explaining the user needs to be logged into Claude Code
- The `security` CLI can verify: `security find-generic-password -s "Claude Code-credentials" -w`

**Verification**:
1. App can read the OAuth token from Keychain without prompting for password
2. Graceful error when token is not found (user not logged into Claude Code)
3. Graceful error when JSON is malformed

#### P2-2: API Call and Header Parsing
**Severity**: CRITICAL

**Task Description**:
Make a minimal API call to Anthropic's Messages API and parse the rate limit data from HTTP response headers.

**Solution**:
Create an `AnthropicAPIClient` that:
1. Takes the OAuth token from P2-1
2. Makes a `POST /v1/messages` request with `model: "claude-haiku-4-5-20251001"`, `max_tokens: 1`, `messages: [{"role":"user","content":"."}]`
3. Reads ALL `anthropic-ratelimit-unified-*` response headers
4. Parses utilization (float 0-1 → percentage) and reset timestamps for each window
5. Returns a structured `RateLimitData` object

**Notes**:
- Use `URLSession` for the HTTP request
- API base URL: `https://api.anthropic.com/v1/messages`
- Required headers: `Authorization: Bearer <token>`, `anthropic-version: 2023-06-01`, `Content-Type: application/json`
- Parse ALL headers matching `anthropic-ratelimit-unified-*` pattern — don't hardcode only known ones
- The utilization values are floats (0.0 to 1.0), multiply by 100 for percentage display
- Reset values are Unix epoch seconds — convert to human-readable relative times
- Handle HTTP errors: 401 (expired token), 429 (rate limited), 500+ (server error)
- Log any unexpected `anthropic-ratelimit-unified-*` headers for debugging (helps discover model-specific windows)

**Verification**:
1. API call succeeds and returns rate limit headers
2. At minimum, `5h` and `7d` utilization and reset values are parsed
3. 401 errors produce "Token expired — re-login to Claude Code" message
4. Network errors produce appropriate error messages

#### P2-3: Rate Limit Data Model
**Severity**: HIGH

**Task Description**:
Create new Swift data models to represent the rate limit window data, replacing the old token-counting models.

**Solution**:
Define:
- `RateLimitWindow` — a single rate limit window (name, utilization percentage, reset time, optional spending info)
- `RateLimitData` — collection of all windows returned from the API
- Update `UsageViewModel` to use the new API-based data flow instead of JSONL parsing

**Notes**:
- `RateLimitWindow` should have: `displayName: String`, `utilization: Double` (0-100), `resetsAt: Date`, `windowType: WindowType` (enum: session, weekly, overage, other)
- The old `AggregatedUsage`, `WindowUsage`, `ModelUsage` types can be removed once the UI is updated (done in M5)
- Keep the ViewModel's state enum pattern (loading/loaded/error) — it works well
- The `resetsAt` date should be formatted as relative time: "Resets 12pm (timezone)" or "Resets Mar 30 at 10am (timezone)"

**Verification**:
1. Data model can represent all rate limit windows from the API
2. ViewModel loads rate limit data via the new API client
3. State transitions (loading → loaded/error) work correctly

### Relevant Technical Context

**Stack**: Swift 5.9+, SwiftUI MenuBarExtra, SPM, macOS 14+

**File Structure (from TECH_PLAN)**:
```
Sources/
└── ClaudeUsage/
    ├── ClaudeUsageApp.swift          # @main, MenuBarExtra (unchanged)
    ├── ContentView.swift             # Redesigned: progress bars layout (Tasks: P2-5)
    ├── RateLimitBarView.swift        # NEW: reusable progress bar component (Tasks: P2-4)
    ├── UsageViewModel.swift          # Updated: API-based data flow + 60s cache (Tasks: P2-1, P2-2, P2-3)
    ├── AnthropicAPIClient.swift      # NEW: API call + header parsing (Tasks: P2-2)
    ├── KeychainReader.swift          # NEW: Security framework Keychain access (Tasks: P2-1)
    ├── RateLimitModels.swift         # NEW: RateLimitData, RateLimitWindow (Tasks: P2-3)
    └── Constants.swift               # Updated: API URL, cache duration (Tasks: P2-2)
```

**KeychainReader.swift spec:**
```swift
import Foundation
import Security

enum KeychainError: Error, LocalizedError {
    case itemNotFound
    case accessDenied
    case unexpectedData
    case malformedJSON
    case missingToken

    var errorDescription: String? {
        switch self {
        case .itemNotFound: return "Claude Code credentials not found in Keychain. Please log in to Claude Code first."
        case .accessDenied: return "Keychain access denied. Please grant access when prompted."
        case .unexpectedData: return "Could not read Keychain data."
        case .malformedJSON: return "Claude Code credentials are corrupted."
        case .missingToken: return "OAuth token not found in Claude Code credentials."
        }
    }
}

struct KeychainReader {
    static func readOAuthToken() throws -> String {
        // 1. Build query for SecItemCopyMatching
        //    - kSecClass: kSecClassGenericPassword
        //    - kSecAttrService: "Claude Code-credentials"
        //    - kSecReturnData: true
        //    - kSecMatchLimit: kSecMatchLimitOne
        // 2. Call SecItemCopyMatching, map OSStatus to KeychainError
        // 3. Decode Data as UTF-8 string
        // 4. Parse JSON: {"claudeAiOauth":{"accessToken":"sk-ant-oat01-..."}}
        // 5. Extract and return accessToken
    }
}
```

- Service name: `"Claude Code-credentials"`
- JSON structure: `{"claudeAiOauth":{"accessToken":"<token>"}}`
- Error mapping: `errSecItemNotFound` -> `.itemNotFound`, `errSecAuthFailed`/`errSecInteractionNotAllowed` -> `.accessDenied`

**AnthropicAPIClient.swift spec:**
```swift
import Foundation

struct AnthropicAPIClient {
    let token: String
    let baseURL = URL(string: "https://api.anthropic.com/v1/messages")!

    func fetchRateLimits() async throws -> RateLimitData {
        // 1. Build URLRequest (POST, auth header, body)
        // 2. Execute with URLSession.shared.data(for:)
        // 3. Check HTTP status: 401 -> token expired, 429 -> rate limited, 5xx -> server error
        // 4. Extract ALL headers matching "anthropic-ratelimit-unified-*"
        // 5. Parse into RateLimitData
    }

    static func parseRateLimitHeaders(_ headers: [AnyHashable: Any]) -> RateLimitData {
        // Parse known windows (5h, 7d, overage)
        // Also capture unrecognized anthropic-ratelimit-unified-* headers
    }
}
```

- HTTP error handling: 401 -> "OAuth token expired — please re-login to Claude Code", 429 -> "Rate limited — try again in a moment", 500+ -> "Anthropic API error — try again later"
- Header keys may be case-insensitive — normalize to lowercase
- Utilization: string "0.39" → Double → multiply by 100
- Reset: string "1711800000" → TimeInterval → Date(timeIntervalSince1970:)

**RateLimitModels.swift spec:**
```swift
import Foundation

enum WindowType: String {
    case session    // 5-hour window ("Current session")
    case weekly     // 7-day window ("Current week (all models)")
    case overage    // Extra usage / overage window
    case other      // Unknown window type
}

struct RateLimitWindow: Identifiable {
    let id = UUID()
    let displayName: String
    let utilization: Double      // 0-100 (percentage)
    let resetsAt: Date
    let windowType: WindowType

    var resetDescription: String {
        // If resets today: "Resets 12:00 PM (timezone)"
        // If resets on another day: "Resets Mar 30 at 10:00 AM (timezone)"
    }
}

enum RateLimitStatus: String {
    case allowed
    case allowedWarning = "allowed_warning"
    case rejected
}

struct RateLimitData {
    let windows: [RateLimitWindow]
    let status: RateLimitStatus?
    let overageDisabledReason: String?
    let fetchedAt: Date

    var isCacheValid: Bool {
        Date().timeIntervalSince(fetchedAt) < 60
    }
}
```

**UsageViewModel.swift update spec:**
```swift
@Observable
class UsageViewModel {
    enum State {
        case loading
        case loaded(RateLimitData)
        case error(String)
    }

    var state: State = .loading
    private var cachedData: RateLimitData?

    func loadUsage() async {
        if let cached = cachedData, cached.isCacheValid {
            state = .loaded(cached)
            return
        }
        state = .loading
        do {
            let token = try KeychainReader.readOAuthToken()
            let client = AnthropicAPIClient(token: token)
            let data = try await client.fetchRateLimits()
            cachedData = data
            state = .loaded(data)
        } catch {
            state = .error(error.localizedDescription)
        }
    }
}
```

**Constants.swift updates:**
```swift
enum Constants {
    static let anthropicAPIURL = URL(string: "https://api.anthropic.com/v1/messages")!
    static let anthropicVersion = "2023-06-01"
    static let prefetchModel = "claude-haiku-4-5-20251001"
    static let keychainService = "Claude Code-credentials"
    static let cacheDuration: TimeInterval = 60
}
```

**Display name mapping:**
- `5h` window -> "Current session"
- `7d` window -> "Current week (all models)"
- Overage window -> "Extra usage"
- Any other discovered windows -> use the header key as fallback name

**Notes for implementation:**
- This builds on an existing working app — read existing files before modifying
- Use `@main` on the App struct, do NOT create a `main.swift` file
- `MenuBarExtra` with `.menuBarExtraStyle(.window)` is the key API (unchanged)
- Security framework: `import Security`, use `SecItemCopyMatching` with `kSecAttrService`
- The Keychain service name has a space: `"Claude Code-credentials"` (not a typo)
- The stored JSON nests the token: `claudeAiOauth.accessToken`
- URLSession response gives headers via `(response as? HTTPURLResponse)?.allHeaderFields`
- Header keys may be case-insensitive depending on the HTTP library — normalize to lowercase before matching
- Utilization headers are strings like "0.39" — parse with `Double()` then multiply by 100
- Reset headers are strings like "1711800000" — parse with `TimeInterval()` then `Date(timeIntervalSince1970:)`
- Build with `swift build -c release`, then wrap binary in .app bundle
- SF Symbol `bolt.fill` for the menu bar icon (unchanged)
- No external dependencies — Foundation, SwiftUI, and Security only
- Verify Keychain access works with: `security find-generic-password -s "Claude Code-credentials" -w`

### File Paths
- **PRD**: .belmont/features/menu-bar-usage/PRD.md
- **PROGRESS**: .belmont/features/menu-bar-usage/PROGRESS.md
- **Feature Notes**: .belmont/features/menu-bar-usage/NOTES.md
- **Global Notes**: .belmont/NOTES.md

### Scope Boundaries
- **In Scope**: Only tasks P2-1, P2-2, P2-3 in this milestone
- **Out of Scope**:
  - Auto-refresh / background polling (data fetches only on click)
  - Historical usage tracking or charting
  - Multiple account support
  - Windows/Linux support
  - Notifications or alerts
  - Customizable refresh intervals
  - Launch at login (can be added later)
- **Milestone Boundary**: Do NOT implement tasks from other milestones (P2-4, P2-5, P2-6 are M5)

### Learnings from Previous Sessions

#### Feature Notes
- `.belmont/` is a symlink in worktrees, so `git add .belmont/` fails with "beyond a symbolic link". Tracking file updates (PRD.md, PROGRESS.md) are saved to disk but cannot be included in worktree commits.
- `@Observable` macro requires macOS 14+ deployment target (not macOS 13). Package.swift was bumped from `.macOS(.v13)` to `.macOS(.v14)`.
- `swift test` fails with "no such module 'XCTest'" when only Command Line Tools are installed (no full Xcode). Tests require Xcode.app to be installed and selected via `xcode-select`.
- Real JSONL model IDs use short form (`claude-opus-4-6`) not dated form.
- `UsageViewModel.loadUsage()` mutates `state` without `@MainActor` — works under Swift 5.9 but may warn under Swift 6 strict concurrency.
- Tests cannot compile without full Xcode (pre-existing environment issue, not a code problem).

### Additional User Instructions
None.

## Codebase Analysis

### Project Stack
| Category        | Technology       | Version          |
|-----------------|------------------|------------------|
| Framework       | SwiftUI          | macOS 14+ SDK    |
| Language        | Swift            | 5.9              |
| Styling         | SwiftUI native   | -                |
| Testing         | XCTest           | (bundled w/ Xcode) |
| Build Tools     | Swift Package Manager | 5.9 tools-version |
| Package Manager | SPM (swift build) | -               |
| Playwright      | not configured   | -                |

No external dependencies — the project uses only Foundation, SwiftUI, and Security (needed for M4).

### Project Structure
```
.
├── Package.swift                          # SPM manifest, macOS 14+ target
├── Info.plist                             # App bundle metadata, LSUIElement=true (menu bar only)
├── build.sh                               # Release build + .app bundle + ad-hoc codesign
├── Sources/
│   └── ClaudeUsage/
│       ├── ClaudeUsageApp.swift           # @main, MenuBarExtra with .window style
│       ├── Constants.swift                # Config constants (dirs, time windows, model names)
│       ├── ContentView.swift              # Main popup view + UsageDataView + ErrorView
│       ├── JSONLParser.swift              # Parses JSONL session files from ~/.claude/projects
│       ├── UsageAggregator.swift          # Aggregates SessionMessage → AggregatedUsage
│       ├── UsageModels.swift              # TokenUsage, SessionMessage, AggregatedUsage, WindowUsage, ModelUsage
│       └── UsageViewModel.swift           # @Observable, State enum (loading/loaded/error)
└── Tests/
    └── ClaudeUsageTests/
        ├── JSONLParserTests.swift          # Parsing, filtering, deduplication tests
        └── UsageAggregationTests.swift     # Aggregation, time window, model breakdown tests
```

### CLAUDE.md Rules
No CLAUDE.md found.

### Related Files Found

#### Direct Task Files
| File | Status | Purpose |
|------|--------|---------|
| `Sources/ClaudeUsage/KeychainReader.swift` | MISSING (NEW) | P2-1: Read OAuth token from macOS Keychain |
| `Sources/ClaudeUsage/AnthropicAPIClient.swift` | MISSING (NEW) | P2-2: API call + header parsing |
| `Sources/ClaudeUsage/RateLimitModels.swift` | MISSING (NEW) | P2-3: RateLimitData, RateLimitWindow, WindowType, RateLimitStatus |
| `Sources/ClaudeUsage/UsageViewModel.swift` | EXISTS | P2-3: Must be updated to use new API-based data flow |
| `Sources/ClaudeUsage/Constants.swift` | EXISTS | P2-2: Must be updated with API URL, model, keychain service, cache duration |

#### Similar/Reference Code
| File | Relevance | Key Patterns |
|------|-----------|--------------|
| `Sources/ClaudeUsage/UsageViewModel.swift` | Direct update target for P2-3 | `@Observable`, `State` enum with `loading/loaded/error`, async `loadUsage()` |
| `Sources/ClaudeUsage/UsageModels.swift` | Old models being replaced | `AggregatedUsage`, `WindowUsage`, `ModelUsage` — the new `RateLimitData`/`RateLimitWindow` replaces these |
| `Sources/ClaudeUsage/ContentView.swift` | References `AggregatedUsage` in `.loaded` case | Will need update in M5 (NOT this milestone) — but the ViewModel state enum change from `.loaded(AggregatedUsage)` to `.loaded(RateLimitData)` will break this view |
| `Sources/ClaudeUsage/JSONLParser.swift` | Old data source being replaced | Will become unused after API-based flow, but removal is M5 scope |
| `Sources/ClaudeUsage/UsageAggregator.swift` | Old aggregation being replaced | Will become unused after API-based flow, but removal is M5 scope |

#### Shared Utilities
| Utility | Location | Usage |
|---------|----------|-------|
| `Constants` enum | `Sources/ClaudeUsage/Constants.swift` | Central config — must add `anthropicAPIURL`, `anthropicVersion`, `prefetchModel`, `keychainService`, `cacheDuration` |

#### Type Definitions
| Type/Interface | Location | Purpose |
|----------------|----------|---------|
| `AggregatedUsage` | `UsageModels.swift` | Current ViewModel state payload — will be replaced by `RateLimitData` |
| `WindowUsage` | `UsageModels.swift` | Per-window token breakdown — replaced by `RateLimitWindow` |
| `ModelUsage` | `UsageModels.swift` | Per-model token counts — no equivalent in new API model |
| `TokenUsage` | `UsageModels.swift` | Codable token counts from JSONL — not needed for API flow |
| `SessionMessage` | `UsageModels.swift` | Parsed JSONL message — not needed for API flow |

### Code Patterns

#### Component Pattern
```swift
// App entry point — Sources/ClaudeUsage/ClaudeUsageApp.swift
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

#### State Management Pattern
```swift
// Sources/ClaudeUsage/UsageViewModel.swift
@Observable
class UsageViewModel {
    enum State {
        case loading
        case loaded(AggregatedUsage)  // Will change to loaded(RateLimitData)
        case error(String)
    }

    var state: State = .loading

    func loadUsage() async {
        state = .loading
        do {
            // ... fetch data ...
            state = .loaded(data)
        } catch {
            state = .error(error.localizedDescription)
        }
    }
}
```

#### Import Pattern
```swift
// Standard imports — Foundation only, no external packages
import Foundation
import SwiftUI  // only in view files and ViewModel
// New for M4:
import Security  // needed in KeychainReader.swift only
```

#### Error Handling Pattern
```swift
// Sources/ClaudeUsage/JSONLParser.swift — enum-based LocalizedError
enum JSONLParserError: LocalizedError {
    case directoryNotFound
    case noUsageData
    case permissionError

    var errorDescription: String? {
        switch self {
        case .directoryNotFound:
            return "Claude Code data directory not found"
        // ...
        }
    }
}
// Errors are caught in ViewModel and displayed via .error(String) state
```

#### Testing Pattern
```swift
// Tests/ClaudeUsageTests/JSONLParserTests.swift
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

    func testSomething() throws {
        // Arrange, Act, Assert pattern
        XCTAssertEqual(result.count, 1)
    }
}
```

### Dependencies to Use
- `Foundation` — URL, URLSession, JSONDecoder, Date, TimeInterval
- `SwiftUI` — `@Observable` macro (ViewModel only)
- `Security` — `SecItemCopyMatching`, `kSecClass`, `kSecAttrService`, `kSecReturnData`, `kSecMatchLimit` (KeychainReader only)

### Files to NOT Modify
- `Sources/ClaudeUsage/ClaudeUsageApp.swift` — App entry point, unchanged for M4
- `Sources/ClaudeUsage/JSONLParser.swift` — Old data source, removal deferred to M5
- `Sources/ClaudeUsage/UsageAggregator.swift` — Old aggregator, removal deferred to M5
- `Sources/ClaudeUsage/UsageModels.swift` — Old models, removal deferred to M5 (keep for now so existing code compiles)

### Warnings/Considerations
- **ContentView.swift will break**: Changing `UsageViewModel.State.loaded` from `AggregatedUsage` to `RateLimitData` will break `ContentView.swift` (line 16: `case .loaded(let usage)` feeds into `UsageDataView(usage:)` which expects `AggregatedUsage`). The milestone notes say UI updates are M5, so the implementation agent must decide: either (a) keep both state variants temporarily, (b) update ContentView minimally to compile, or (c) use a type alias. The orchestrator context's spec shows `State.loaded(RateLimitData)` directly, so a minimal ContentView stub may be needed to keep the app compilable.
- **No entitlements file**: The project has no `.entitlements` file. For ad-hoc signed apps, Keychain access to items created by other apps (Claude Code) should work without explicit entitlements, but if access is denied at runtime, an entitlements file with `keychain-access-groups` may be needed.
- **`@MainActor` concern**: The existing `UsageViewModel.loadUsage()` mutates `state` without `@MainActor` isolation. This works under Swift 5.9 concurrency but may warn under strict mode. The feature notes flag this as a known issue.
- **Build command**: `swift build -c release` (from `build.sh`), then wrap in `.app` bundle. The build script uses ad-hoc codesign (`codesign --force --sign -`).
- **Info.plist has no Keychain entitlements**: `LSUIElement` is `true` (menu bar only app). No `keychain-access-groups` specified — should work for ad-hoc signing but worth testing.
- **Header case sensitivity**: `HTTPURLResponse.allHeaderFields` returns `[AnyHashable: Any]` with case-insensitive keys on Apple platforms, but the tech spec recommends normalizing to lowercase as a safety measure.
- **Tests require full Xcode**: Feature notes confirm `swift test` fails with only Command Line Tools installed. Tests need Xcode.app selected via `xcode-select`.

## Design Specifications

### No Figma Designs Provided

No Figma URLs were provided for any task in this milestone. All three tasks (P2-1, P2-2, P2-3) are backend/data-layer work — Keychain access, HTTP API calls, and data model definitions — with no UI changes.

**UI impact assessment**: None of these tasks introduce new UI. Task P2-3 updates `UsageViewModel` to use new data types, but the UI consuming that ViewModel (ContentView) is scheduled for redesign in M5 (tasks P2-4, P2-5). No visual design specifications are needed for this milestone.

---

### Design: P2-1 — Read OAuth Token from macOS Keychain

**Figma Sources**: None provided — this is a backend-only task (Security framework / Keychain access).

**No design references needed.** This task creates `KeychainReader.swift`, a pure data utility with no UI surface.

**Recommendation**: Follow the existing error pattern in `ContentView.swift` (`ErrorView` component at line 93) for displaying Keychain errors. The `ErrorView` already handles:
- An icon (`exclamationmark.triangle.fill`, `.largeTitle`, `.orange`)
- An error message (`.caption`, `.secondary`)
- A "Try Again" button

The `KeychainError.errorDescription` strings defined in the tech plan will flow through `UsageViewModel.state = .error(error.localizedDescription)` and render via the existing `ErrorView` — no new UI components are required.

---

### Design: P2-2 — API Call and Header Parsing

**Figma Sources**: None provided — this is a backend-only task (URLSession HTTP request and header parsing).

**No design references needed.** This task creates `AnthropicAPIClient.swift`, a pure networking utility with no UI surface.

**Recommendation**: HTTP error messages (401, 429, 5xx) will surface through the same `ErrorView` pathway as Keychain errors. The user-facing error strings from the tech plan ("OAuth token expired — please re-login to Claude Code", etc.) are appropriate for the existing error display pattern.

---

### Design: P2-3 — Rate Limit Data Model

**Figma Sources**: None provided — this is a data model task.

**No design references needed.** This task creates `RateLimitModels.swift` and updates `UsageViewModel.swift` to use the new API-based data flow.

**Recommendation**: The `UsageViewModel.State` enum pattern (`.loading`, `.loaded`, `.error`) is preserved, only changing the associated value of `.loaded` from `AggregatedUsage` to `RateLimitData`. The existing `ContentView.swift` switch statement (line 11) will need to be updated to handle the new type, but that UI redesign is deferred to M5 (P2-4, P2-5). For this milestone, the ViewModel update may temporarily break the ContentView — the implementation agent should either:
1. Add a minimal temporary adapter so the existing UI still compiles, or
2. Coordinate with the orchestrator about whether ContentView changes are in scope.

**Existing components reference (for future M5 use)**:

| Component | File | Current Role |
|---|---|---|
| `ContentView` | `Sources/ClaudeUsage/ContentView.swift` | Main panel layout, state switch |
| `UsageDataView` | `Sources/ClaudeUsage/ContentView.swift` (line 37) | Renders `AggregatedUsage` — will need replacement in M5 |
| `WindowUsageSection` | `Sources/ClaudeUsage/ContentView.swift` (line 49) | Per-window breakdown — will be replaced by `RateLimitBarView` in M5 |
| `ErrorView` | `Sources/ClaudeUsage/ContentView.swift` (line 93) | Error display — reusable as-is |
| `UsageViewModel` | `Sources/ClaudeUsage/UsageViewModel.swift` | State management — updated in this milestone |
| `Constants` | `Sources/ClaudeUsage/Constants.swift` | App constants — extended with API config in this milestone |

## Implementation Log

### Summary
- **Tasks Completed**: 3
- **Tasks Blocked**: 0
- **Total Commits**: 3

---

### Task: P2-1 — Read OAuth Token from macOS Keychain

**Status**: SUCCESS

**Files Created**:
| File | Purpose |
|------|---------|
| `Sources/ClaudeUsage/KeychainReader.swift` | Reads OAuth token from macOS Keychain using SecItemCopyMatching |
| `Tests/ClaudeUsageTests/KeychainReaderTests.swift` | Tests for error descriptions and constants |

**Files Modified**:
| File | Changes |
|------|---------|
| `Sources/ClaudeUsage/Constants.swift` | Added `keychainService` constant |

**Tests Added**:
| Test File | Coverage |
|-----------|---------|
| `Tests/ClaudeUsageTests/KeychainReaderTests.swift` | KeychainError descriptions, keychainService constant value |

**Verification Results**:
- TypeScript: N/A (Swift project)
- Swift Build: pass
- Linting: N/A (no linter configured)
- Tests: Written (require full Xcode to run)
- Build: pass

**Commit**:
- **Hash**: 1c8ec71
- **Message**: P2-1: Read OAuth Token from macOS Keychain

---

### Task: P2-2 — API Call and Header Parsing

**Status**: SUCCESS

**Files Created**:
| File | Purpose |
|------|---------|
| `Sources/ClaudeUsage/AnthropicAPIClient.swift` | Makes minimal POST request and parses rate limit headers |
| `Sources/ClaudeUsage/RateLimitModels.swift` | Data models: RateLimitWindow, RateLimitData, WindowType, RateLimitStatus |
| `Tests/ClaudeUsageTests/AnthropicAPIClientTests.swift` | Tests for header parsing, edge cases, error descriptions |

**Files Modified**:
| File | Changes |
|------|---------|
| `Sources/ClaudeUsage/Constants.swift` | Added `anthropicAPIURL`, `anthropicVersion`, `prefetchModel`, `cacheDuration` |

**Tests Added**:
| Test File | Coverage |
|-----------|---------|
| `Tests/ClaudeUsageTests/AnthropicAPIClientTests.swift` | Header parsing (5h, 7d, overage, unknown windows), case insensitivity, empty headers, error descriptions, API constants |

**Verification Results**:
- Swift Build: pass
- Linting: N/A
- Tests: Written (require full Xcode to run)
- Build: pass

**Commit**:
- **Hash**: 9e6c546
- **Message**: P2-2: API Call and Header Parsing

---

### Task: P2-3 — Rate Limit Data Model

**Status**: SUCCESS

**Files Created**:
| File | Purpose |
|------|---------|
| `Tests/ClaudeUsageTests/RateLimitModelsTests.swift` | Tests for cache validity, reset descriptions, type raw values, identifiable |

**Files Modified**:
| File | Changes |
|------|---------|
| `Sources/ClaudeUsage/UsageViewModel.swift` | Switched from JSONL parsing to API-based flow (KeychainReader + AnthropicAPIClient), added 60s cache |
| `Sources/ClaudeUsage/ContentView.swift` | Updated to use RateLimitData instead of AggregatedUsage, added minimal RateLimitDataView |

**Tests Added**:
| Test File | Coverage |
|-----------|---------|
| `Tests/ClaudeUsageTests/RateLimitModelsTests.swift` | Cache validity (fresh/expired), reset description formatting (today/future), WindowType/RateLimitStatus raw values, UUID uniqueness |

**Verification Results**:
- Swift Build: pass (debug and release)
- Linting: N/A
- Tests: Written (require full Xcode to run)
- Build: pass

**Commit**:
- **Hash**: a091546
- **Message**: P2-3: Rate Limit Data Model

---

### Out-of-Scope Issues Found (across all tasks)
| ID | Found During | Description | Priority |
|----|-------------|-------------|----------|
| None | - | - | - |

### Notes for Verification
- Tests require full Xcode.app installed and selected via `xcode-select` (Command Line Tools alone are insufficient)
- Keychain access requires the app to be run as a `.app` bundle (use `build.sh`); `swift run` may not have Keychain access
- The old JSONL-based code (JSONLParser, UsageAggregator, UsageModels) is still present but unused; removal is scheduled for M5 (P2-6)
- ContentView was updated minimally to compile; the full progress bar UI redesign is M5 (P2-4, P2-5)
- RateLimitModels.swift was created in P2-2 (needed for AnthropicAPIClient return type) rather than P2-3 since the types were required for compilation
