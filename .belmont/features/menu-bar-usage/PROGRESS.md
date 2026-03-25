# Progress: Menu Bar Usage Viewer

## Status: 🟡 In Progress

## PRD Reference
.belmont/features/menu-bar-usage/PRD.md

## Milestones

### ✅ M1: App Shell and Data Layer
- [x] P0-1: Project Setup
- [x] P0-2: Usage Data Fetching
- [x] P1-M1-FWLUP-1: Deduplicate JSONL messages by message ID

### ✅ M2: Dropdown UI (depends: M1)
- [x] P0-3: Dropdown UI — Loading State
- [x] P0-4: Dropdown UI — Usage Data Display
- [x] P0-5: Dropdown UI — Error State
- [x] P0-6: Quit Functionality

### ✅ M3: Polish and Distribution (depends: M2)
- [x] P1-7: Polish and Edge Cases
- [x] P1-8: Build and Distribution

### ⬜ M4: Keychain Auth & Rate Limit API (depends: M3)
- [x] P2-1: Read OAuth Token from macOS Keychain
- [x] P2-2: API Call and Header Parsing
- [x] P2-3: Rate Limit Data Model
- [x] P2-M4-FWLUP-1: Fix AnthropicAPIClientTests compilation errors
- [ ] P2-M4-FWLUP-2: Fix API Authentication Header

### ⬜ M5: Progress Bar UI Redesign (depends: M4)
- [x] P2-4: Progress Bar UI Component
- [x] P2-5: Redesign ContentView with Rate Limit Layout
- [x] P2-6: Remove Old JSONL Token-Counting Code
- [ ] P2-M5-FWLUP-1: Center Loading Spinner in Popover


## Session History
| Session | Date/Time | Context Used | Milestones Completed |
|---------|-----------|--------------|----------------------|

## Decisions Log
1. Static menu bar icon with dropdown on click (no live numbers in bar)
2. Data fetches on click only, no background polling
3. All /usage data displayed (tokens, cost, limits, plan info)
4. Spinner shown during loading
5. Quit option in dropdown
6. Personal use only, single user, macOS Apple Silicon
7. Tech stack deferred to tech-plan

8. Rate limit data sourced from Anthropic API response headers, not local JSONL files
9. Auth via OAuth token from macOS Keychain (service: "Claude Code-credentials")
10. Minimal Haiku API call (max_tokens=1) to fetch rate limit headers cheaply
11. Replace raw token counts with /usage-style percentage progress bars
12. Display all available rate limit windows from headers (5h, 7d, overage, any extras)
13. OAuth token must use `x-api-key` header, NOT `Authorization: Bearer` (Bearer returns 401 "OAuth authentication is currently not supported")

## Blockers
None
