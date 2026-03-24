# Progress: Menu Bar Usage Viewer

## Status: 🔴 Not Started

## PRD Reference
.belmont/features/menu-bar-usage/PRD.md

## Milestones

### ⬜ M1: App Shell and Data Layer
- [ ] P0-1: Project Setup
- [ ] P0-2: Usage Data Fetching

### ⬜ M2: Dropdown UI (depends: M1)
- [ ] P0-3: Dropdown UI — Loading State
- [ ] P0-4: Dropdown UI — Usage Data Display
- [ ] P0-5: Dropdown UI — Error State
- [ ] P0-6: Quit Functionality

### ⬜ M3: Polish and Distribution (depends: M2)
- [ ] P1-7: Polish and Edge Cases
- [ ] P1-8: Build and Distribution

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

## Blockers
- Data source investigation needed in tech-plan (how to get /usage equivalent data)
