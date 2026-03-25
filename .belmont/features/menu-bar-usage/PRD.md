# PRD: Menu Bar Usage Viewer

## Overview
A macOS menu bar app that shows Claude Code token usage data in a dropdown, so the user can check usage without opening a Claude Code session and running `/usage`.

## Problem Statement
Checking Claude Code usage currently requires opening a new Claude Code session and typing `/usage`. This is disruptive when you just want a quick glance at your token consumption. A persistent menu bar icon with on-click usage data eliminates this friction entirely.

## Success Criteria (Definition of Done)
- [ ] App appears as an icon in the macOS menu bar on launch
- [ ] Clicking the icon opens a dropdown showing Claude Code usage information (tokens used, cost, rate limits, plan info)
- [ ] Data loads fresh each time the dropdown is opened, with a spinner during loading
- [ ] Dropdown includes a "Quit" option
- [ ] App works on macOS (Apple Silicon)
- [ ] App is for personal/local use only (no auth, no multi-user)

## Acceptance Criteria (BDD)

### Scenario: View usage data
Given the app is running in the menu bar
When the user clicks the menu bar icon
Then a dropdown panel appears
And a loading spinner is shown
And usage data is fetched and displayed (tokens, cost, limits, plan)
And the spinner is replaced with the formatted usage data

### Scenario: Quit the app
Given the dropdown is open
When the user clicks the "Quit" option
Then the app exits and the menu bar icon is removed

### Scenario: App launch
Given the user opens the app
Then a small icon appears in the macOS menu bar
And no window or dock icon is shown

### Scenario: Data fetch failure
Given the app cannot fetch usage data (e.g., no network, auth issue)
When the user clicks the menu bar icon
Then an error message is shown in the dropdown instead of usage data

## Out of Scope
- Auto-refresh / background polling (data fetches only on click)
- Historical usage tracking or charting
- Multiple account support
- Windows/Linux support
- Notifications or alerts
- Customizable refresh intervals
- Launch at login (can be added later)

## Open Questions
- What is the exact data source for `/usage` information? Options: (a) parse local JSONL session files in `~/.claude/projects/`, (b) call an Anthropic API endpoint, (c) run `claude` CLI programmatically. This needs investigation in tech-plan.
- What exact fields does `/usage` display? Need to capture a sample output.

## Clarifications
- App is for personal use only, single user (Blake), macOS Apple Silicon
- Static icon in menu bar (no live numbers in the bar itself)
- Data refreshes on click only, not in background
- Dropdown should show a spinner while loading, then all /usage data
- Include a Quit option in the dropdown
- No preference on tech stack (native Swift vs Electron/Tauri) — defer to tech-plan

## Technical Context (for implementation agents)

### Data source investigation
Claude Code stores session data in `~/.claude/projects/<project-path>/<session-id>.jsonl`. Each assistant message contains a `usage` object with:
- `input_tokens`
- `output_tokens`
- `cache_creation_input_tokens`
- `cache_read_input_tokens`
- `service_tier`

Session metadata lives in `~/.claude/sessions/<pid>.json` with `pid`, `sessionId`, `cwd`, `startedAt`.

The `/usage` command in interactive Claude Code likely calls Anthropic's servers for billing-period-level usage. The tech plan should investigate:
1. Whether there's an API endpoint for account usage (check Anthropic docs)
2. Whether aggregating local JSONL data is sufficient
3. Whether running `claude` CLI with `--print` can extract usage info

### Claude Code installation
- Binary at `/Users/blake/.local/share/claude/versions/2.1.81` (Mach-O arm64)
- CLI at `/Users/blake/.local/bin/claude`
- Version: 2.1.81
- Config dir: `~/.claude/`

### macOS menu bar app requirements
- Must set `LSUIElement = true` (no dock icon)
- Must use NSStatusBar API (or equivalent in chosen framework)
- Must run as a background app

## Tasks

### P0-1: Project Setup ✅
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

### P0-2: Usage Data Fetching ✅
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

### P0-3: Dropdown UI — Loading State ✅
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

### P0-4: Dropdown UI — Usage Data Display ✅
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

### P0-5: Dropdown UI — Error State ✅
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

### P0-6: Quit Functionality ✅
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

### P1-7: Polish and Edge Cases ✅
**Severity**: HIGH

**Task Description**:
Handle edge cases and polish the overall experience.

**Solution**:
- Handle the case where the dropdown is open and the user clicks the icon again (should toggle/close)
- Ensure the dropdown dismisses when clicking outside
- Handle macOS dark mode / light mode appropriately
- Ensure the icon is visually appropriate for the menu bar

**Notes**:
- Follow macOS HIG for menu bar apps
- Test in both light and dark mode
- Icon should be a simple, recognizable symbol (e.g., a small Claude logo or a token/usage icon)

**Verification**:
- Dropdown toggles correctly on icon click
- Clicking outside dismisses the dropdown
- App looks correct in both light and dark mode
- Icon is clear and appropriate

### P1-8: Build and Distribution ✅
**Severity**: HIGH

**Task Description**:
Create a distributable build of the app that can be easily launched on macOS.

**Solution**:
Set up the build pipeline to produce a `.app` bundle (or equivalent) that can be placed in `/Applications` or run from anywhere. Ensure the app is properly signed for local use (ad-hoc signing is fine for personal use).

**Notes**:
- Personal use only, no App Store distribution needed
- Ad-hoc code signing is sufficient
- Should produce a drag-and-drop `.app` bundle or similar

**Verification**:
- Build produces a runnable `.app` or equivalent
- App launches correctly from the built artifact
- No code signing warnings for local use


### P1-M1-FWLUP-1: Deduplicate JSONL messages by message ID ✅
**Severity**: CRITICAL
**Source**: verification-agent

**Task Description**:
The JSONL parser counts ALL assistant messages with usage data, but JSONL files contain multiple entries per logical response (intermediate streaming chunks and the final message). The same `message.id` appears with different `stop_reason` values and cumulative token counts. This inflates all token counts.

**Solution**:
Deduplicate messages by `message.id`, keeping only the final entry (the one with a non-nil `stop_reason` like `"end_turn"` or `"tool_use"`). If no `stop_reason` is present for any entry with a given ID, keep the last occurrence.

**Verification**:
1. Parse a JSONL file with known duplicate message IDs
2. Verify only the final entry per message ID is counted
3. Compare token totals against manual calculation

---

## Phase 2: API-Based Rate Limit Display

The current app shows raw token counts from local JSONL files. The Claude Code `/usage` command shows server-side rate limit percentages with progress bars and reset times. This phase replaces the token-counting view with the `/usage`-style percentage bar display.

### Data Source Research (for implementation agents)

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

**Claim abbreviations (from Claude Code source):**
- `5h` = `five_hour` (18000 seconds / 5 hours) — maps to "Current session"
- `7d` = `seven_day` (604800 seconds / 7 days) — maps to "Current week (all models)"

**Note:** The `/usage` view also shows "Current week (Sonnet only)" — this may use additional model-specific headers or be derived from `seven_day_sonnet` rate limit type. Implementation should check for any additional `anthropic-ratelimit-unified-*` headers in the response and log/display them if found.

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
This costs < $0.001 per request. The response headers contain all rate limit data.

### P2-1: Read OAuth Token from macOS Keychain ✅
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

### P2-2: API Call and Header Parsing ✅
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

### P2-3: Rate Limit Data Model ✅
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

### P2-M4-FWLUP-1: Fix AnthropicAPIClientTests compilation errors ✅
**Severity**: CRITICAL
**Source**: code-review-agent

**Task Description**:
`XCTAssertEqual(_:_:accuracy:)` does not accept optional `Double?` values. The tests use `sessionWindow?.utilization` which is `Double?`, but the `accuracy:` overload requires non-optional `Double`. This causes 5 compilation errors at lines 21, 27, 48, 71, 94, preventing the entire test suite from running.

**Solution**:
Unwrap the optional before asserting. Use force-unwrap after the preceding `XCTAssertNotNil` check (e.g., `XCTAssertEqual(sessionWindow!.utilization, 39.0, accuracy: 0.01)`), or use a `guard let` / `if let` with `XCTFail` fallback.

**Verification**:
1. `swift test` compiles without errors
2. All tests in `AnthropicAPIClientTests.swift` pass
3. No other test regressions

---

### P2-4: Progress Bar UI Component ✅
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

### P2-5: Redesign ContentView with Rate Limit Layout ✅
**Severity**: HIGH

**Task Description**:
Replace the current token-counting display in `ContentView` with the new progress bar layout showing rate limit windows.

**Solution**:
Update `UsageDataView` (or replace it) to:
1. Show each `RateLimitWindow` as a `RateLimitBarView`, stacked vertically with spacing
2. Display windows in order: session (5h) → weekly (7d) → any model-specific → overage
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

### P2-6: Remove Old JSONL Token-Counting Code ✅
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

### P2-M4-FWLUP-2: Fix API Authentication Header 🔵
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
- `curl -H "Authorization: Bearer <token>"` → HTTP 401
- `curl -H "x-api-key: <token>"` → HTTP 200 with all rate limit headers

**Verification**:
1. `swift build` succeeds
2. Run the app — data loads successfully instead of showing "OAuth token expired" error
3. Rate limit headers are returned and displayed as progress bars

### P2-M5-FWLUP-1: Center Loading Spinner in Popover 🔵
**Severity**: HIGH
**Source**: verification-agent, code-review-agent

**Task Description**:
The loading spinner (`ProgressView`) is left-aligned in the popover because the parent `VStack` uses `alignment: .leading` (ContentView.swift:7). The spinner should be horizontally centered.

**Solution**:
Add `.frame(maxWidth: .infinity)` to the `ProgressView` in the `.loading` case to center it within the popover width. Also apply the same fix to the `ErrorView` in the `.error` case for consistency.

**Verification**:
1. Launch app and observe the loading spinner is horizontally centered
2. Simulate an error and verify the error view is also centered
3. Loaded state (progress bars) should remain left-aligned as designed

