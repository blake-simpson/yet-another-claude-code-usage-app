# Technical Plan: Claude Code Usage Menu Bar App

## Overview
A lightweight macOS menu bar app built in Swift using SwiftUI's `MenuBarExtra`. Phase 1 parsed local JSONL session files for raw token counts. Phase 2 replaces this with Anthropic API calls to fetch server-side rate limit utilization percentages, displayed as progress bars matching the Claude Code `/usage` view.

## Stack & Tooling
| Category | Choice | Rationale |
|----------|--------|-----------|
| Language | Swift 5.9+ | Native macOS, user preference, no bridging overhead |
| UI Framework | SwiftUI (MenuBarExtra) | Simplest menu bar app approach, macOS 14+ |
| Build System | Swift Package Manager | No Xcode project files needed, CLI-friendly |
| Bundling | Shell script (.app wrapper) | SPM builds a binary; shell script wraps it in .app bundle with Info.plist |
| Deployment | Local only | Personal use, ad-hoc signing, no App Store |
| Testing | Swift Testing / XCTest | Built-in, no external test dependencies |
| Icons | SF Symbols | Built into macOS, zero custom assets needed |
| Networking | URLSession | Built-in, no external HTTP libraries needed |
| Auth | macOS Security framework | SecItemCopyMatching for Keychain access |

## Project Structure
```
claude-code-usage-app/
├── Package.swift                  # SPM manifest, macOS 14+ target
├── Info.plist                     # LSUIElement=true, bundle metadata
├── build.sh                       # Build + bundle into .app
├── Sources/
│   └── ClaudeUsage/
│       ├── ClaudeUsageApp.swift   # @main App with MenuBarExtra
│       ├── ContentView.swift      # Main popover content (progress bars)
│       ├── RateLimitBarView.swift # Reusable progress bar component
│       ├── UsageViewModel.swift   # Data loading via API + caching
│       ├── AnthropicAPIClient.swift # API call + header parsing
│       ├── KeychainReader.swift   # Read OAuth token from macOS Keychain
│       ├── RateLimitModels.swift  # RateLimitData, RateLimitWindow types
│       └── Constants.swift        # API endpoints, cache duration
├── Tests/
│   └── ClaudeUsageTests/
│       ├── RateLimitParsingTests.swift
│       └── KeychainReaderTests.swift
└── .belmont/                      # Planning files
```

## Architecture Decisions

### Rendering Strategy
Pure SwiftUI with `MenuBarExtra(.window)` style. No AppKit boilerplate. The `@main` attribute on the SwiftUI `App` struct handles the entry point.

### Data Fetching
**Phase 2 approach (current):** Make a minimal API call to `POST /v1/messages` with Haiku model and `max_tokens: 1`. Parse rate limit utilization from `anthropic-ratelimit-unified-*` response headers. This matches how Claude Code itself fetches usage data.

**Authentication:** Read OAuth token from macOS Keychain (service: `Claude Code-credentials`) using Security framework (`SecItemCopyMatching`).

**Caching:** Cache the API response for 60 seconds. If the popover is closed and reopened within 60s, reuse the cached data instead of making a new API call.

### State Management
Single `@Observable` view model (`UsageViewModel`) holds loading state, rate limit data, and errors. SwiftUI's built-in observation handles reactivity. No external state management libraries.

### Routing
N/A — single-view app (popover only).

### i18n
Not applicable — personal use, English only.

## Coding Conventions
- **File naming**: PascalCase for Swift files (Swift convention)
- **Imports**: Foundation, SwiftUI, and Security only (no external dependencies)
- **Component patterns**: SwiftUI views with extracted subviews for readability
- **Error handling**: Swift `do/catch` with typed errors, displayed in UI as user-friendly messages
- **Formatting**: Standard Swift formatting, 4-space indentation

## Testing Strategy
- **Unit**: Swift Testing framework for header parsing logic, Keychain JSON decoding, and data model construction
- **Integration**: Not needed (single-process app)
- **E2E**: Not applicable (native macOS app, Playwright not relevant)
- **E2E Readiness**: Playwright not configured and not applicable for this project
- **Note**: `swift test` requires full Xcode installed (not just Command Line Tools)

## Security Baseline
- OAuth token read from Keychain via Security framework (encrypted at rest by macOS)
- Token sent only to `api.anthropic.com` over HTTPS
- No token stored in memory longer than the API call duration
- No user input beyond clicking the menu bar icon
- Ad-hoc code signing for local use

## CI/CD Pipeline
Not applicable — personal local build only. `build.sh` handles build + bundling.

## Deployment
- **Environments**: Local only (single machine)
- **Build command**: `./build.sh` produces `ClaudeUsage.app`
- **Install**: Drag to `/Applications` or run from build output

## Shared Patterns
- **State machine pattern**: ViewModel uses tri-state enum (loading/loaded/error) for all async operations
- **Number formatting**: Percentage display with "X% used" format
- **Relative time formatting**: Reset times shown as "Resets [time] ([timezone])"
- **Keychain access**: Security framework with graceful error handling for missing/expired tokens

## Decision Log
| Date | Decision | Context | Alternatives Considered |
|------|----------|---------|------------------------|
| 2026-03-24 | Local JSONL parsing for Phase 1 | Quick MVP, no API key needed | Anthropic Admin API, ccusage CLI |
| 2026-03-24 | Swift + SwiftUI MenuBarExtra | Simplest native approach | Electron/Tauri, AppKit NSStatusItem |
| 2026-03-24 | SPM + shell script bundling | No Xcode project files, CLI-friendly | Xcode project, xcodebuild |
| 2026-03-24 | SF Symbols for icons | Built into macOS, no custom assets | Custom PNG icons |
| 2026-03-24 | No external dependencies | Keeps build simple | ccusage npm, Alamofire |
| 2026-03-25 | API-based rate limit display (Phase 2) | Raw token counts are not useful; users need percentage of usage windows | Keep JSONL approach, hybrid |
| 2026-03-25 | Security framework for Keychain | Native Swift API, cleaner than CLI | `security` CLI subprocess, try-framework-then-CLI |
| 2026-03-25 | 60-second response cache | Avoids redundant API calls on quick re-opens | Always fresh (more calls), no cache |
| 2026-03-25 | System accent color for progress bars | Adapts to user macOS preferences automatically | Lavender/purple (match /usage), Claude orange |
| 2026-03-25 | No color thresholds on bars | Keep it simple, single color at all levels | Yellow at 80%/red at 95%, gradual shift |
| 2026-03-25 | Remove JSONL code completely in Phase 2 | Raw token counts are not useful; clean break | Keep as offline fallback |
| 2026-03-25 | Silent data display (no "last updated") | Keep UI clean and focused on usage bars | Show "Updated Xs ago" timestamp |
