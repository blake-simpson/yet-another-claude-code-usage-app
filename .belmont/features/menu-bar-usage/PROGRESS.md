# Progress: Menu Bar Usage Viewer

## Status: ✅ Complete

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

### ⬜ M4: Follow-ups
- [ ] P2-FWLUP-2: Fix XCTest import for SPM command-line testing

## Blockers
None
