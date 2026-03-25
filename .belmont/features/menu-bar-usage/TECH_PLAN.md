# Technical Plan: Menu Bar Usage Viewer

> **Master Tech Plan**: See `.belmont/TECH_PLAN.md` for stack, conventions, and cross-cutting architecture decisions.

## Overview
Replace the JSONL-based token counting display with API-based rate limit percentage bars. The app reads an OAuth token from macOS Keychain, makes a minimal Anthropic API call, parses rate limit headers, and displays progress bars matching the Claude Code `/usage` view.

## PRD Task Mapping
| Code Section                              | Relevant PRD Tasks | Priority |
|-------------------------------------------|--------------------|----------|
| Sources/ClaudeUsage/KeychainReader.swift  | P2-1               | CRITICAL |
| Sources/ClaudeUsage/AnthropicAPIClient.swift | P2-2            | CRITICAL |
| Sources/ClaudeUsage/RateLimitModels.swift | P2-3               | HIGH     |
| Sources/ClaudeUsage/UsageViewModel.swift  | P2-1, P2-2, P2-3  | CRITICAL |
| Sources/ClaudeUsage/RateLimitBarView.swift | P2-4              | HIGH     |
| Sources/ClaudeUsage/ContentView.swift     | P2-5               | HIGH     |
| (deleted files)                           | P2-6               | MEDIUM   |

---

## File Structure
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
Tests/
└── ClaudeUsageTests/
    ├── RateLimitParsingTests.swift   # NEW: header parsing tests
    └── KeychainReaderTests.swift     # NEW: JSON decoding tests

DELETED in P2-6:
    ├── JSONLParser.swift
    ├── UsageAggregator.swift
    ├── UsageModels.swift
    ├── Tests/ClaudeUsageTests/JSONLParserTests.swift
    └── Tests/ClaudeUsageTests/UsageAggregationTests.swift
```

---

## Design Tokens
- **Menu bar icon**: `bolt.fill` (SF Symbol, unchanged)
- **Progress bar fill**: `.accentColor` (macOS system accent color)
- **Progress bar track**: `.secondary.opacity(0.2)` (subtle background)
- **Progress bar height**: 8pt with rounded corners (`.capsule` clip shape)
- **Colors**: System colors — `.primary`, `.secondary`, `.accentColor`
- **Typography**: `.headline` for window titles, `.body` for percentages, `.caption` + `.secondary` for reset times
- **Spacing**: 16pt between sections, 4pt between bar and reset text
- **Popover width**: 360pt (unchanged)
- **Dark/Light mode**: Automatic via system colors and `.accentColor`
- **No color thresholds**: Same accent color at all utilization levels

---

## Component Specifications

### KeychainReader.swift (NEW)
**PRD Tasks**: P2-1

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

**Key details:**
- Service name: `"Claude Code-credentials"`
- JSON structure: `{"claudeAiOauth":{"accessToken":"<token>"}}`
- Error mapping: `errSecItemNotFound` -> `.itemNotFound`, `errSecAuthFailed`/`errSecInteractionNotAllowed` -> `.accessDenied`
- No account name filter needed (only one entry per service)
- **IMPORTANT**: The OAuth token (`sk-ant-oat01-...`) must be passed via `x-api-key` header, NOT `Authorization: Bearer`. The `Bearer` approach returns HTTP 401 "OAuth authentication is currently not supported."

---

### AnthropicAPIClient.swift (NEW)
**PRD Tasks**: P2-2

```swift
import Foundation

struct AnthropicAPIClient {
    let token: String
    let baseURL = URL(string: "https://api.anthropic.com/v1/messages")!

    func fetchRateLimits() async throws -> RateLimitData {
        // 1. Build URLRequest
        //    - Method: POST
        //    - Headers: x-api-key: <token>,
        //               anthropic-version: 2023-06-01,
        //               Content-Type: application/json
        //    - Body: {"model":"claude-haiku-4-5-20251001","max_tokens":1,
        //             "messages":[{"role":"user","content":"."}]}
        // 2. Execute with URLSession.shared.data(for:)
        // 3. Check HTTP status: 401 -> token expired, 429 -> rate limited, 5xx -> server error
        // 4. Extract ALL headers matching "anthropic-ratelimit-unified-*"
        // 5. Parse into RateLimitData
    }

    static func parseRateLimitHeaders(_ headers: [AnyHashable: Any]) -> RateLimitData {
        // Parse known windows:
        //   anthropic-ratelimit-unified-5h-utilization -> Float 0-1
        //   anthropic-ratelimit-unified-5h-reset -> Unix epoch seconds
        //   anthropic-ratelimit-unified-7d-utilization -> Float 0-1
        //   anthropic-ratelimit-unified-7d-reset -> Unix epoch seconds
        //   anthropic-ratelimit-unified-overage-status -> String
        //   anthropic-ratelimit-unified-overage-reset -> Unix epoch seconds
        //   anthropic-ratelimit-unified-overage-disabled-reason -> String
        //   anthropic-ratelimit-unified-status -> String ("allowed", "rejected", "allowed_warning")
        //   anthropic-ratelimit-unified-reset -> Unix epoch seconds
        //
        // Also capture any unrecognized anthropic-ratelimit-unified-* headers
        // and log them for debugging (helps discover model-specific windows)
    }
}
```

**HTTP error handling:**
- 401: "OAuth token expired — please re-login to Claude Code"
- 429: "Rate limited — try again in a moment"
- 500+: "Anthropic API error — try again later"
- Network error: "No internet connection"

**Header parsing strategy:**
- Iterate ALL response headers, filter by `anthropic-ratelimit-unified-` prefix
- Parse known patterns (`*-5h-utilization`, `*-7d-utilization`, etc.) into typed fields
- Store any unknown headers in a catch-all dictionary for future extensibility
- Utilization values: multiply by 100 for percentage display
- Reset values: convert Unix epoch to `Date`

---

### RateLimitModels.swift (NEW)
**PRD Tasks**: P2-3

```swift
import Foundation

/// Which type of rate limit window this represents
enum WindowType: String {
    case session    // 5-hour window ("Current session")
    case weekly     // 7-day window ("Current week (all models)")
    case overage    // Extra usage / overage window
    case other      // Unknown window type
}

/// A single rate limit window with utilization and reset time
struct RateLimitWindow: Identifiable {
    let id = UUID()
    let displayName: String      // "Current session", "Current week (all models)"
    let utilization: Double      // 0-100 (percentage)
    let resetsAt: Date
    let windowType: WindowType

    /// Formatted reset time: "Resets 12:00 PM (PDT)" or "Resets Mar 30 at 10:00 AM (PDT)"
    var resetDescription: String {
        // If resets today: "Resets 12:00 PM (timezone)"
        // If resets on another day: "Resets Mar 30 at 10:00 AM (timezone)"
    }
}

/// Overall rate limit status
enum RateLimitStatus: String {
    case allowed
    case allowedWarning = "allowed_warning"
    case rejected
}

/// Collection of all rate limit data from a single API response
struct RateLimitData {
    let windows: [RateLimitWindow]    // Ordered: session -> weekly -> overage
    let status: RateLimitStatus?
    let overageDisabledReason: String? // e.g. "out_of_credits"
    let fetchedAt: Date               // For cache staleness check

    var isCacheValid: Bool {
        Date().timeIntervalSince(fetchedAt) < 60  // 60-second cache
    }
}
```

**Display name mapping:**
- `5h` window -> "Current session"
- `7d` window -> "Current week (all models)"
- Overage window -> "Extra usage"
- Any other discovered windows -> use the header key as fallback name

---

### UsageViewModel.swift (UPDATED)
**PRD Tasks**: P2-1, P2-2, P2-3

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
        // 1. Check cache: if cachedData?.isCacheValid == true, use it
        if let cached = cachedData, cached.isCacheValid {
            state = .loaded(cached)
            return
        }

        // 2. Otherwise fetch fresh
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

**Key changes from Phase 1:**
- Replaces `JSONLParser` + `UsageAggregator` with `KeychainReader` + `AnthropicAPIClient`
- Adds 60-second in-memory cache (`cachedData` with `isCacheValid` check)
- State enum now holds `RateLimitData` instead of `AggregatedUsage`
- Cache is per-app-lifecycle (resets when app restarts)

---

### RateLimitBarView.swift (NEW)
**PRD Tasks**: P2-4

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
                    // Track (background)
                    Capsule()
                        .fill(Color.secondary.opacity(0.2))
                        .frame(height: 8)

                    // Fill (foreground)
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

**Styling notes:**
- System accent color (`.accentColor`) for fill — adapts to user's macOS preferences
- Track: `.secondary.opacity(0.2)` for subtle contrast in both light/dark mode
- Capsule shape (fully rounded ends) at 8pt height
- No animation on fill (static display, data is already loaded)
- Utilization clamped to 100% max for bar width (can display >100% in text)

---

### ContentView.swift (UPDATED)
**PRD Tasks**: P2-5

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

**Key changes from Phase 1:**
- Replaces `UsageDataView` (token breakdown tables) with `ForEach` over `RateLimitBarView`
- Removes `WindowUsageSection` subview entirely
- `ErrorView` remains unchanged (still works for API errors)
- Layout: title -> progress bars (16pt spacing between) -> divider -> quit
- `ErrorView` gets a closure-based retry instead of holding the viewModel

---

### Constants.swift (UPDATED)
**PRD Tasks**: P2-2

```swift
enum Constants {
    static let anthropicAPIURL = URL(string: "https://api.anthropic.com/v1/messages")!
    static let anthropicVersion = "2023-06-01"
    static let prefetchModel = "claude-haiku-4-5-20251001"
    static let keychainService = "Claude Code-credentials"
    static let cacheDuration: TimeInterval = 60  // seconds
}
```

**Removed constants** (in P2-6):
- `claudeBaseDir`, `projectsDir` (no longer reading local files)
- `fiveHourWindow`, `sevenDayWindow` (windows come from API headers now)
- `modelDisplayNames` (no longer displaying per-model breakdown)

---

## API Integration

### Endpoints Used
| Endpoint | Method | Purpose | Tasks |
|----------|--------|---------|-------|
| `POST /v1/messages` | POST | Minimal API call to retrieve rate limit headers | P2-2 |

### Authentication
The OAuth token from Keychain must be passed as `x-api-key` header (NOT `Authorization: Bearer`).

### Request Format
```json
{
    "model": "claude-haiku-4-5-20251001",
    "max_tokens": 1,
    "messages": [{"role": "user", "content": "."}]
}
```

### Response Headers (parsed)
| Header | Type | Maps To |
|--------|------|---------|
| `anthropic-ratelimit-unified-5h-utilization` | Float 0-1 | Session window utilization |
| `anthropic-ratelimit-unified-5h-reset` | Unix epoch | Session window reset time |
| `anthropic-ratelimit-unified-7d-utilization` | Float 0-1 | Weekly window utilization |
| `anthropic-ratelimit-unified-7d-reset` | Unix epoch | Weekly window reset time |
| `anthropic-ratelimit-unified-overage-status` | String | Overage window presence |
| `anthropic-ratelimit-unified-overage-reset` | Unix epoch | Overage reset time |
| `anthropic-ratelimit-unified-overage-disabled-reason` | String | e.g. "out_of_credits" |
| `anthropic-ratelimit-unified-status` | String | Overall status |
| `anthropic-ratelimit-unified-reset` | Unix epoch | Overall reset time |

### Data Types
See `RateLimitModels.swift` above — `RateLimitData` and `RateLimitWindow`.

---

## Existing Components to Reuse
| Component | Location | Usage |
|-----------|----------|-------|
| ClaudeUsageApp.swift | Sources/ClaudeUsage/ | Unchanged — MenuBarExtra shell |
| ErrorView (in ContentView.swift) | Sources/ClaudeUsage/ | Reuse for API error display (update to closure-based retry) |
| build.sh | Root | Unchanged — same build + bundle process |
| Info.plist | Root | Unchanged |

---

## State Management
- **Server state**: API response cached in memory for 60 seconds (`cachedData` in ViewModel)
- **Client state**: Single `@Observable` view model with tri-state enum (loading/loaded/error)
- **Data flow**: `ContentView.task` -> `UsageViewModel.loadUsage()` -> cache check -> `KeychainReader` -> `AnthropicAPIClient` -> API -> parse headers
- **Refresh**: Data reloads every time the popover opens (via `.task`), but serves cache if <60s old

---

## Verification Checklist

### Per-Component Checks
- [ ] Keychain reader successfully reads OAuth token
- [ ] Keychain reader shows helpful error when not logged in
- [ ] API call succeeds and returns rate limit headers
- [ ] 5h utilization parsed and displayed as progress bar
- [ ] 7d utilization parsed and displayed as progress bar
- [ ] Overage window displayed when present in headers
- [ ] Reset times formatted correctly with timezone
- [ ] Progress bars use system accent color
- [ ] Progress bars render correctly at 0%, 50%, 100%
- [ ] 60-second cache prevents redundant API calls
- [ ] Error state shows when token expired (401)
- [ ] Error state shows when no network
- [ ] "Try Again" button works in error state
- [ ] Quit button terminates the app
- [ ] Works in both light and dark mode
- [ ] Old JSONL code fully removed (no dead code)

### Unit Tests
- [ ] Header parsing extracts 5h and 7d utilization correctly
- [ ] Header parsing handles missing headers gracefully
- [ ] Header parsing handles overage headers
- [ ] Keychain JSON decoding extracts access token
- [ ] Keychain JSON decoding handles malformed JSON
- [ ] RateLimitWindow reset description formats correctly (same day vs future day)
- [ ] Cache validity check works at boundary (59s valid, 61s stale)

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

# Verify Keychain entry exists
security find-generic-password -s "Claude Code-credentials" -w
```

---

## Edge Cases
| Scenario | Handling |
|----------|----------|
| Not logged into Claude Code | Show error: "Claude Code credentials not found in Keychain. Please log in to Claude Code first." |
| OAuth token expired | API returns 401 -> show error: "OAuth token expired — please re-login to Claude Code" |
| No internet connection | URLSession throws -> show error: "No internet connection" |
| API rate limited (429) | Show error: "Rate limited — try again in a moment" |
| API server error (5xx) | Show error: "Anthropic API error — try again later" |
| Keychain access denied | Security framework returns errSecAuthFailed -> show access denied error |
| No 5h/7d headers in response | Show empty state or only the windows that are present |
| Utilization > 100% | Display percentage as-is in text, but clamp bar width to 100% |
| Overage window not present | Simply don't show an overage bar (only show windows that exist) |
| Unknown rate limit headers | Log for debugging, don't display (helps future discovery) |
| Cache stale after 60s | Fetch fresh on next popover open |
| App restarted | Cache cleared, fresh fetch on first open |
| Keychain JSON missing accessToken | Show error: "OAuth token not found in Claude Code credentials." |

---

## Implementation Order

### M4: Keychain Auth & Rate Limit API (depends: M3)
1. **P2-1**: `KeychainReader.swift` — Security framework Keychain access
2. **P2-2**: `AnthropicAPIClient.swift` — API call + header parsing
3. **P2-3**: `RateLimitModels.swift` — data types + updated `UsageViewModel.swift` with cache

### M5: Progress Bar UI Redesign (depends: M4)
4. **P2-4**: `RateLimitBarView.swift` — progress bar component
5. **P2-5**: Update `ContentView.swift` — replace token tables with progress bars
6. **P2-6**: Delete `JSONLParser.swift`, `UsageAggregator.swift`, `UsageModels.swift`, old tests, clean up `Constants.swift`

---

## Notes for Implementing Agent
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
- Skills to load: none needed (pure Swift, no web frameworks)
- Verify Keychain access works with: `security find-generic-password -s "Claude Code-credentials" -w`
