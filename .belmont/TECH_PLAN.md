# Technical Plan: Claude Code Usage Menu Bar App

## Overview
A lightweight macOS menu bar app built in Swift using SwiftUI's `MenuBarExtra`. It parses local Claude Code JSONL session files to display token usage in a 5-hour rolling window and 7-day period, with per-model breakdown. No external dependencies, no API keys required.

## Stack & Tooling
| Category | Choice | Rationale |
|----------|--------|-----------|
| Language | Swift 5.9+ | Native macOS, user preference, no bridging overhead |
| UI Framework | SwiftUI (MenuBarExtra) | Simplest menu bar app approach, macOS 13+ |
| Build System | Swift Package Manager | No Xcode project files needed, CLI-friendly |
| Bundling | Shell script (.app wrapper) | SPM builds a binary; shell script wraps it in .app bundle with Info.plist |
| Deployment | Local only | Personal use, ad-hoc signing, no App Store |
| Testing | Swift Testing / XCTest | Built-in, no external test dependencies |
| Icons | SF Symbols | Built into macOS, zero custom assets needed |

## Project Structure
```
claude-code-usage-app/
├── Package.swift                  # SPM manifest, macOS 13+ target
├── Info.plist                     # LSUIElement=true, bundle metadata
├── build.sh                       # Build + bundle into .app
├── Sources/
│   └── ClaudeUsage/
│       ├── ClaudeUsageApp.swift   # @main App with MenuBarExtra
│       ├── ContentView.swift      # Main popover content (usage display)
│       ├── UsageViewModel.swift   # Data loading + aggregation logic
│       ├── JSONLParser.swift      # Parse ~/.claude JSONL session files
│       ├── UsageModels.swift      # Data types (TokenUsage, SessionData, etc.)
│       └── Constants.swift        # Plan limits, pricing, file paths
├── Tests/
│   └── ClaudeUsageTests/
│       ├── JSONLParserTests.swift
│       └── UsageAggregationTests.swift
└── .belmont/                      # Planning files
```

## Architecture Decisions

### Rendering Strategy
Pure SwiftUI with `MenuBarExtra(.window)` style. No AppKit boilerplate. The `@main` attribute on the SwiftUI `App` struct handles the entry point — no `main.swift` file.

### Data Fetching
Parse local JSONL files directly from `~/.claude/projects/`. Each assistant message in a JSONL file contains a `usage` object with token counts. Files are read on-demand when the popover opens (no background polling).

**File discovery:**
1. Scan `~/.claude/projects/` for subdirectories
2. Within each project dir, find `*.jsonl` files
3. For 5-hour window: only parse files modified in the last 5 hours
4. For 7-day window: only parse files modified in the last 7 days
5. Filter messages by timestamp within the exact window

**Performance optimization:** Use file modification dates to skip old files before parsing. For large histories, this avoids reading thousands of files.

### State Management
Single `@Observable` view model (`UsageViewModel`) holds loading state, usage data, and errors. SwiftUI's built-in observation handles reactivity. No external state management libraries.

### Routing
N/A — single-view app (popover only).

### i18n
Not applicable — personal use, English only.

## Coding Conventions
- **File naming**: PascalCase for Swift files (Swift convention)
- **Imports**: Foundation and SwiftUI only (no external dependencies)
- **Component patterns**: SwiftUI views with extracted subviews for readability
- **Error handling**: Swift `do/catch` with typed errors, displayed in UI as user-friendly messages
- **Formatting**: Standard Swift formatting, 4-space indentation

## Testing Strategy
- **Unit**: Swift Testing framework for JSONL parsing logic and usage aggregation (the core logic)
- **Integration**: Not needed (single-process app, no external services)
- **E2E**: Not applicable (native macOS app, Playwright not relevant)
- **E2E Readiness**: Playwright not configured and not applicable for this project

## Security Baseline
- App reads only from `~/.claude/` directory (local files, no network)
- No API keys stored or transmitted
- No network requests
- Ad-hoc code signing for local use
- No user input beyond clicking the menu bar icon

## CI/CD Pipeline
Not applicable — personal local build only. `build.sh` handles build + bundling.

## Deployment
- **Environments**: Local only (single machine)
- **Build command**: `./build.sh` produces `ClaudeUsage.app`
- **Install**: Drag to `/Applications` or run from build output

## Shared Patterns
- JSONL line parsing: read file line-by-line, decode each line as JSON, extract `usage` object
- Time window filtering: reusable function that takes a duration and returns aggregated usage within that window
- Number formatting: consistent token count formatting (e.g., "12.3K tokens") across all displays

## Decision Log
| Date | Decision | Context | Alternatives Considered |
|------|----------|---------|------------------------|
| 2026-03-24 | Local JSONL parsing for data | All existing tools use this approach, no API key needed | Anthropic Admin API (requires org key), ccusage CLI (requires Node.js) |
| 2026-03-24 | Swift + SwiftUI MenuBarExtra | Simplest native approach, user preference for Swift | Electron/Tauri (heavier), AppKit NSStatusItem (more boilerplate) |
| 2026-03-24 | SPM + shell script bundling | No Xcode project files, CLI-friendly build | Xcode project (unnecessary complexity), xcodebuild (finicky with SPM) |
| 2026-03-24 | SF Symbols for icons | Built into macOS, no custom assets | Custom PNG icons (user has no graphics access) |
| 2026-03-24 | No external dependencies | Keeps build simple, Foundation has everything needed | ccusage npm package, Alamofire, etc. |
