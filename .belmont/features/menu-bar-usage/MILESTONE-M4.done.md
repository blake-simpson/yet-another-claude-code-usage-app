# Milestone: M4 — Keychain Auth & Rate Limit API (remaining)

## Status
- **Milestone**: M4: Keychain Auth & Rate Limit API
- **Git Baseline**: 0a677c40ce5c65f2cdcaa8b2a56d299c80dd99cb
- **Created**: 2026-03-25
- **Tasks**:
  - [ ] P2-M4-FWLUP-2: Fix API Authentication Header

## Orchestrator Context

### Current Milestone
M4: Keychain Auth & Rate Limit API — one incomplete task remaining:
- P2-M4-FWLUP-2: Fix API Authentication Header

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

**Task Definition (verbatim from PRD)**:

### P2-M4-FWLUP-2: Fix API Authentication Header
**Severity**: CRITICAL
**Source**: verification-agent, code-review-agent

**Task Description**:
The API authentication is broken. `AnthropicAPIClient.swift:32` uses `Authorization: Bearer <token>` but the Claude Code OAuth token (`sk-ant-oat01-...`) requires the `x-api-key` header instead. Every API call returns HTTP 401 "OAuth authentication is currently not supported", making the app completely non-functional for its primary purpose.

**Solution**:
1. In `AnthropicAPIClient.swift`, change line 32 from:
   ```swift
   request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
   ```
   to:
   ```swift
   request.setValue(token, forHTTPHeaderField: "x-api-key")
   ```
2. Update `AnthropicAPIClientTests.swift` if any tests assert on the `Authorization` header.
3. Update the tech plan to document the correct auth header (`x-api-key` not `Authorization: Bearer`).

**Verified locally by orchestrator**:
- `curl -H "Authorization: Bearer <token>"` -> HTTP 401
- `curl -H "x-api-key: <token>"` -> HTTP 200 with all rate limit headers

**Verification**:
1. `swift build` succeeds
2. Run the app — data loads successfully instead of showing "OAuth token expired" error
3. Rate limit headers are returned and displayed as progress bars

### Relevant Technical Context

**From TECH_PLAN.md:**

Authentication: The OAuth token from Keychain must be passed as `x-api-key` header (NOT `Authorization: Bearer`).

AnthropicAPIClient.swift spec:
```swift
struct AnthropicAPIClient {
    let token: String
    let baseURL = URL(string: "https://api.anthropic.com/v1/messages")!

    func fetchRateLimits() async throws -> RateLimitData {
        // Headers: x-api-key: <token>,
        //          anthropic-version: 2023-06-01,
        //          Content-Type: application/json
    }
}
```

HTTP error handling:
- 401: "OAuth token expired — please re-login to Claude Code"
- 429: "Rate limited — try again in a moment"
- 500+: "Anthropic API error — try again later"

Build/test commands:
```bash
swift build
swift test
./build.sh
```

### File Paths
- **PRD**: .belmont/features/menu-bar-usage/PRD.md
- **PROGRESS**: .belmont/features/menu-bar-usage/PROGRESS.md
- **Feature Notes**: .belmont/features/menu-bar-usage/NOTES.md
- **Global Notes**: .belmont/NOTES.md

### Scope Boundaries
- **In Scope**: Only P2-M4-FWLUP-2 (Fix API Authentication Header)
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
- `@Observable` macro requires macOS 14+ deployment target (not macOS 13).
- `swift test` fails with "no such module 'XCTest'" when only Command Line Tools are installed. Tests require Xcode.app.
- `AnthropicAPIClient.swift:63-67` — Redundant `if httpResponse.statusCode >= 500` check in `default` branch.
- `KeychainReader.swift:54-58` — Unnecessary Data->String->Data round trip for JSON parsing.
- OAuth token must use `x-api-key` header, NOT `Authorization: Bearer` (Bearer returns 401).

### Additional User Instructions
None.

## Codebase Analysis

### Project Stack
| Category        | Technology              | Version   |
|-----------------|-------------------------|-----------|
| Framework       | SwiftUI (macOS)         | macOS 14+ |
| Language        | Swift                   | 5.9       |
| Styling         | SwiftUI native          | -         |
| Testing         | XCTest                  | built-in  |
| Package Manager | Swift Package Manager   | -         |
| Playwright      | not configured          | -         |

### Project Structure
```
.
├── Package.swift
├── build.sh
├── Info.plist
├── Sources/
│   └── ClaudeUsage/
│       ├── AnthropicAPIClient.swift   ← BUG IS HERE (line 32)
│       ├── ClaudeUsageApp.swift
│       ├── Constants.swift
│       ├── ContentView.swift
│       ├── KeychainReader.swift
│       ├── RateLimitBarView.swift
│       ├── RateLimitModels.swift
│       └── UsageViewModel.swift
└── Tests/
    └── ClaudeUsageTests/
        ├── AnthropicAPIClientTests.swift
        ├── KeychainReaderTests.swift
        └── RateLimitModelsTests.swift
```

### CLAUDE.md Rules
No CLAUDE.md found.

### Related Files Found

#### Direct Task Files
| File | Status | Purpose |
|------|--------|---------|
| Sources/ClaudeUsage/AnthropicAPIClient.swift | EXISTS | Contains the broken auth header on line 32 — uses `Authorization: Bearer` instead of `x-api-key` |
| Tests/ClaudeUsageTests/AnthropicAPIClientTests.swift | EXISTS | Tests for header parsing; does NOT assert on the Authorization header — no test changes needed |

#### Similar/Reference Code
| File | Relevance | Key Patterns |
|------|-----------|--------------|
| Sources/ClaudeUsage/UsageViewModel.swift | Calls `AnthropicAPIClient(token:).fetchRateLimits()` — consumer of the fix | Token flows from `KeychainReader.readOAuthToken()` → `AnthropicAPIClient.init` → request header |
| Sources/ClaudeUsage/Constants.swift | Defines `anthropicAPIURL`, `anthropicVersion`, `prefetchModel` used in the request | No changes needed |
| Sources/ClaudeUsage/KeychainReader.swift | Reads the OAuth token (`sk-ant-oat01-...`) from macOS Keychain | Token format requires `x-api-key` header |

#### Shared Utilities
| Utility | Location | Usage |
|---------|----------|-------|
| Constants.anthropicAPIURL | Sources/ClaudeUsage/Constants.swift | `https://api.anthropic.com/v1/messages` |
| Constants.anthropicVersion | Sources/ClaudeUsage/Constants.swift | `"2023-06-01"` — set as `anthropic-version` header |
| Constants.prefetchModel | Sources/ClaudeUsage/Constants.swift | `"claude-haiku-4-5-20251001"` — model in request body |

#### Type Definitions
| Type/Interface | Location | Purpose |
|----------------|----------|---------|
| APIError | Sources/ClaudeUsage/AnthropicAPIClient.swift | Error enum: `.tokenExpired` (401), `.rateLimited` (429), `.serverError`, `.networkError`, `.invalidResponse` |
| AnthropicAPIClient | Sources/ClaudeUsage/AnthropicAPIClient.swift | Struct with `token: String`; `fetchRateLimits()` builds request and parses response headers |
| RateLimitData | Sources/ClaudeUsage/RateLimitModels.swift | Return type of `fetchRateLimits()` |

### Code Patterns

#### The Bug (line 32 of AnthropicAPIClient.swift)
```swift
// CURRENT (BROKEN) — line 32:
request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

// REQUIRED FIX:
request.setValue(token, forHTTPHeaderField: "x-api-key")
```

#### Request Construction Pattern
```swift
var request = URLRequest(url: Constants.anthropicAPIURL)
request.httpMethod = "POST"
request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")  // ← broken line 32
request.setValue(Constants.anthropicVersion, forHTTPHeaderField: "anthropic-version")
request.setValue("application/json", forHTTPHeaderField: "Content-Type")
```

#### Error Handling Pattern
```swift
switch httpResponse.statusCode {
case 200 ..< 300:
    break
case 401:
    throw APIError.tokenExpired
case 429:
    throw APIError.rateLimited
default:
    if httpResponse.statusCode >= 500 {  // Note: redundant check (known issue)
        throw APIError.serverError(httpResponse.statusCode)
    }
    throw APIError.serverError(httpResponse.statusCode)
}
```

#### Testing Pattern
```swift
import XCTest
@testable import ClaudeUsage

final class AnthropicAPIClientTests: XCTestCase {
    func testSomething() {
        // Tests call static parseRateLimitHeaders() directly
        // No tests assert on request construction or the Authorization header
        let data = AnthropicAPIClient.parseRateLimitHeaders(headers)
        XCTAssertEqual(data.windows.count, 2)
    }
}
```

### Dependencies to Use
- `Foundation` — URLRequest, URLSession (already imported)
- No new dependencies needed; this is a one-line fix

### Files to NOT Modify
- `Sources/ClaudeUsage/RateLimitModels.swift` — unrelated to auth
- `Sources/ClaudeUsage/ContentView.swift` — UI layer, unrelated
- `Sources/ClaudeUsage/RateLimitBarView.swift` — UI layer, unrelated
- `Sources/ClaudeUsage/ClaudeUsageApp.swift` — app entry point, unrelated
- `Sources/ClaudeUsage/KeychainReader.swift` — reads token correctly, unrelated

### Warnings/Considerations
- **Single-line fix**: Only line 32 of `AnthropicAPIClient.swift` needs to change. Replace `request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")` with `request.setValue(token, forHTTPHeaderField: "x-api-key")`.
- **No test changes needed**: Grep confirms no test asserts on the `Authorization` header. All 6 existing tests in `AnthropicAPIClientTests.swift` call `parseRateLimitHeaders()` statically and do not construct HTTP requests.
- **Redundant status code check**: Lines 63-67 have a redundant `if httpResponse.statusCode >= 500` inside the `default` branch — known issue from learnings but OUT OF SCOPE for this task.
- **Build commands**: `swift build` and `swift test` (note: `swift test` requires Xcode.app, not just Command Line Tools).

## Design Specifications

### Shared Design Tokens (if applicable)

No shared design tokens applicable — this milestone contains only a backend API fix with no UI changes.

---

### Design: P2-M4-FWLUP-2 — Fix API Authentication Header

**No design references provided.** This task is a backend/API-level fix (changing the HTTP authentication header from `Authorization: Bearer` to `x-api-key` in `AnthropicAPIClient.swift`). It has no UI, visual, or design component.

**Figma Sources**: None — no Figma URLs were provided for this task, which is expected since this is a non-UI code fix.

**Recommendation**: No design work is needed. The implementation agent should follow the solution steps outlined in the task definition:
1. Change the auth header in `AnthropicAPIClient.swift` from `Authorization: Bearer <token>` to `x-api-key: <token>`
2. Update any tests that assert on the old `Authorization` header
3. Verify with `swift build` and confirm the app loads data successfully

**UI Impact**: None. The existing UI (error messages for 401/429/500+ responses) remains unchanged. The fix will cause the app to stop showing the "OAuth token expired" error and instead display the actual rate limit data, but this uses existing UI components already implemented in prior milestones.

## Implementation Log

### Summary
- **Tasks Completed**: 1
- **Tasks Blocked**: 0
- **Total Commits**: 1

---

### Task: P2-M4-FWLUP-2 — Fix API Authentication Header

**Status**: SUCCESS

**Files Created**:
None.

**Files Modified**:
| File | Changes |
|------|---------|
| Sources/ClaudeUsage/AnthropicAPIClient.swift | Line 32: Changed `request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")` to `request.setValue(token, forHTTPHeaderField: "x-api-key")` |

**Tests Added**:
None required. Existing tests in `AnthropicAPIClientTests.swift` test `parseRateLimitHeaders()` statically and do not assert on request construction or auth headers.

**Verification Results**:
- TypeScript: N/A (Swift project)
- Swift Build: pass
- Tests: skipped (known environment issue — `swift test` requires Xcode.app, only Command Line Tools installed)
- Build: pass

**Commit**:
- **Hash**: 907f356
- **Message**: P2-M4-FWLUP-2: Fix API authentication header

---

### Out-of-Scope Issues Found (across all tasks)
None.

### Notes for Verification
- The fix is a single-line change on line 32 of `AnthropicAPIClient.swift`
- `swift test` cannot run in this environment (no Xcode.app), but no test changes were needed since no tests assert on the auth header
- The redundant `if httpResponse.statusCode >= 500` check (lines 63-67) was noted but is out of scope for this task
