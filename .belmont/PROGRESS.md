# Progress: Claude Code Usage Menu Bar App

## Status: 🟡 In Progress

## Features

| Feature | Slug | Status | Milestones | Tasks | Blockers |
|---------|------|--------|------------|-------|----------|
| Menu Bar Usage Viewer | menu-bar-usage | 🟡 In Progress | 4/5 | 17/18 | None |

## Recent Activity
| Date | Feature | Activity |
|------|---------|----------|
| 2026-03-24 | menu-bar-usage | Feature created during product planning |
| 2026-03-24 | menu-bar-usage | M1 (App Shell and Data Layer) completed: project setup + JSONL parser |
| 2026-03-24 | menu-bar-usage | Verification: 1 critical (token double-counting), 1 warning (noUsageData never thrown). M1 reopened with 2 FWLUPs. |
| 2026-03-25 | menu-bar-usage | P1-M1-FWLUP-1: Deduplicated JSONL messages by message ID. M1 complete. |
| 2026-03-25 | menu-bar-usage | Re-verification: ALL PASSED. Build passes, dedup logic correct, no issues. |
| 2026-03-25 | menu-bar-usage | M2 (Dropdown UI) completed: loading state, usage data display, error state, quit functionality |
| 2026-03-25 | menu-bar-usage | Verification M1+M2: ALL PASSED. No critical or warning issues. 6 polish items recorded in NOTES.md. |
| 2026-03-25 | menu-bar-usage | M3 (Polish and Distribution) completed: P1-7 verified native SwiftUI behavior, P1-8 created build.sh with .app bundling and ad-hoc signing |
| 2026-03-25 | menu-bar-usage | Final verification: ALL PASSED. Build succeeds, 14/14 acceptance criteria met, code review clean. Code review flagged model name mismatch as Critical but verified against real data — false positive (real JSONL uses short-form IDs matching Constants.swift). |
| 2026-03-25 | menu-bar-usage | Phase 2 planned: Replace raw token display with /usage-style percentage bars. New milestones M4 (Keychain Auth & Rate Limit API) and M5 (Progress Bar UI Redesign) added. Data will come from Anthropic API response headers via minimal Haiku call. |
| 2026-03-25 | menu-bar-usage | M4 (Keychain Auth & Rate Limit API) completed: KeychainReader, AnthropicAPIClient, RateLimitModels, ViewModel updated to API-based flow with 60s cache |
| 2026-03-25 | menu-bar-usage | M4 verification: 1 Critical (test compilation errors in AnthropicAPIClientTests), 1 Warning (redundant HTTP status handling). M4 reopened with 2 FWLUPs. |
| 2026-03-25 | menu-bar-usage | P2-M4-FWLUP-1: Fixed AnthropicAPIClientTests compilation errors (optional unwrap). M4 complete. |
| 2026-03-25 | menu-bar-usage | Re-verification after FWLUP-1 fix: ALL PASSED. Build passes, test fix correct, no new issues. M4 verified complete. |
| 2026-03-25 | menu-bar-usage | M5 (Progress Bar UI Redesign) completed: RateLimitBarView component, ContentView redesigned with progress bars, old JSONL code removed (719 lines deleted). All milestones complete. |
| 2026-03-25 | menu-bar-usage | Final verification (all milestones): ALL PASSED. 16/16 acceptance criteria met, build passes, code review approved. No critical or warning issues. 4 polish items recorded in NOTES.md. Feature complete. |
| 2026-03-25 | menu-bar-usage | User-triggered verification: CRITICAL — API auth broken (Bearer token returns 401, must use x-api-key header). Also: loading spinner not centered. M4 and M5 reopened with 2 FWLUPs. |
| 2026-03-25 | menu-bar-usage | M4 completed: P2-M4-FWLUP-2 fixed API auth header (x-api-key instead of Bearer). |
| 2026-03-25 | menu-bar-usage | Verification (post-auth-fix): ALL PASSED. 16/17 tasks verified, 1 pending (P2-M5-FWLUP-1). No critical or warning issues. Code review approved. |
