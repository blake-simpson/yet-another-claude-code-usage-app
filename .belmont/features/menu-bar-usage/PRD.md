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

### P0-3: Dropdown UI — Loading State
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

### P0-4: Dropdown UI — Usage Data Display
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

### P0-5: Dropdown UI — Error State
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

### P0-6: Quit Functionality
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

### P1-7: Polish and Edge Cases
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

### P1-8: Build and Distribution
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

### P1-M1-FWLUP-1: Deduplicate JSONL messages by message ID 🔵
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

### P1-M1-FWLUP-2: Throw noUsageData error when no data found 🔵
**Severity**: WARNING
**Source**: verification-agent

**Task Description**:
`JSONLParserError.noUsageData` is defined but never thrown. When the directory exists but contains no JSONL files or no recent data, the parser returns an empty array and shows a loaded state with zero values instead of the "No usage data found" error specified in the TECH_PLAN edge cases.

**Solution**:
In `UsageViewModel.loadUsage()`, after parsing returns an empty array, throw or set the `.error("No usage data found")` state instead of showing `.loaded` with zero values.

**Verification**:
1. Run app with no JSONL files in the Claude data directory
2. Verify error message "No usage data found" is displayed
3. Verify "Try Again" button works from this state
