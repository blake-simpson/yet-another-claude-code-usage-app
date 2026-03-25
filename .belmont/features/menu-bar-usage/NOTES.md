# Notes

## 2026-03-25

### Environment
- `.belmont/` is a symlink in worktrees, so `git add .belmont/` fails with "beyond a symbolic link". Tracking file updates (PRD.md, PROGRESS.md) are saved to disk but cannot be included in worktree commits.

## 2026-03-24

### Environment
- `@Observable` macro requires macOS 14+ deployment target (not macOS 13). Package.swift was bumped from `.macOS(.v13)` to `.macOS(.v14)`.
- `swift test` fails with "no such module 'XCTest'" when only Command Line Tools are installed (no full Xcode). Tests require Xcode.app to be installed and selected via `xcode-select`.

### Discovery
- Real JSONL model IDs use short form (`claude-opus-4-6`) not dated form (`claude-opus-4-6-20250320`). Constants.modelDisplayNames keys updated accordingly.
- Some JSONL entries have model `<synthetic>` — these are non-standard entries. The parser handles them correctly by falling through to the raw model ID string.
- Verified parser against real data: 3325 assistant messages found in 7-day window across all projects.

## Polish

### Deferred from verification [2026-03-25] (M5 triage)
- P2-M5-FWLUP-1: Center loading spinner in popover — ProgressView is left-aligned due to parent VStack alignment: .leading; add .frame(maxWidth: .infinity) to center (ContentView.swift)

### Deferred from verification [2026-03-25]
- P1-M1-FWLUP-2: Throw noUsageData error when no data found — when directory exists but contains no JSONL files, show "No usage data found" error instead of loaded state with zero values (UsageViewModel.loadUsage)
- P2-FWLUP-2: Fix XCTest import for SPM command-line testing — `swift test` fails because XCTest module cannot be found via SPM CLI. May need `SDKROOT` or `xcodebuild test` instead.
- P2-M4-FWLUP-2: Simplify redundant HTTP status code handling — AnthropicAPIClient.swift:63-67 has redundant conditional in `default` branch; 4xx errors misleadingly reported as "server errors".

### From verification 2026-03-24
- TECH_PLAN Constants example uses date-suffixed model IDs but code correctly uses shorter form. TECH_PLAN is stale on this point.
- Real JSONL usage objects contain additional fields (`service_tier`, `inference_geo`, ephemeral cache fields) not captured. Safely ignored but may be useful later.
- `ContentView.swift` has placeholder UI — expected since P0-3/P0-4 handle the full UI.
- `UsageViewModel.swift` imports `SwiftUI` but only needs `Observation` framework.
- Model display name lookup uses exact string match. Consider prefix-based matching as fallback for versioned model IDs.
- `JSONLParser.parseFile` loads entire file into memory. Consider streaming reads for very large files (mitigated by mod-date pre-filtering).

### From verification 2026-03-25
- `UsageViewModel.loadUsage()` mutates `state` without `@MainActor` — works under Swift 5.9 but may warn under Swift 6 strict concurrency
- `formatTokenCount` is a private method on `WindowUsageSection` — extract to shared utility if needed elsewhere
- `ContentView` uses `let viewModel` instead of `@Bindable var viewModel` per tech plan — functionally equivalent for read-only observation
- Tests cannot compile without full Xcode (pre-existing environment issue, not a code problem)
- Consider "M" suffix formatting for million-level token counts
- `totalTokens` excludes cache tokens — may need documentation or `totalAllTokens` property if confusing

### From verification 2026-03-25 (M4 verification)
- KeychainReader.swift:54-58 — Unnecessary Data→String→Data round trip when parsing JSON. Could parse directly from the Data returned by SecItemCopyMatching.
- ContentView.swift:56 — Unnecessary HStack wrapper around a single Text view for percentage display.
- JSONLParserTests.swift:297 — Redundant Equatable conformance for JSONLParserError; Swift enums without associated values are auto-Equatable.
- AnthropicAPIClient.swift:63-67 — Non-5xx, non-401, non-429 status codes (e.g. 400, 403) are reported as "server errors" which is slightly misleading (partially addressed by FWLUP-2).

### From final verification 2026-03-25 (all milestones)
- `UsageViewModel.swift` imports `SwiftUI` but only needs `import Observation` (SwiftUI re-exports it, so no functional issue)
- `RateLimitBarView` has no spending display for overage windows ("$X / $Y spent") — PRD mentions this but API headers may not provide spending data
- `AnthropicAPIClient` unknown-window discovery loop is silent — PRD suggests logging unknown headers for debugging
- `swift test` still requires full Xcode; tests are syntactically correct but cannot run with Command Line Tools only

### From user-triggered verification 2026-03-25
- `AnthropicAPIClient.swift:63-67` — Redundant `if httpResponse.statusCode >= 500` check in `default` branch; both paths throw same `.serverError`. Simplify to just the `default` case.
- `KeychainReader.swift:54-58` — Unnecessary Data->String->Data round trip for JSON parsing. Could parse `data` directly with `JSONSerialization.jsonObject(with: data)`.
- `ContentView.swift:46-59` — `ErrorView` inherits `.leading` alignment from parent VStack; should also get `.frame(maxWidth: .infinity)` for centering (related to FWLUP but lower priority than spinner).

### From verification 2026-03-25 (post-auth-fix)
- `AnthropicAPIClient.swift` — Tech plan specifies logging unknown rate limit headers for debugging; no logging implemented. Consider adding `print` or `os_log` for unrecognized headers.
- `RateLimitModels.swift` — `DateFormatter` created on every access of `resetDescription`; could be cached as a static property for marginal performance.
- `AnthropicAPIClient.swift:120-121` — Overage utilization hardcoded to 100.0/0.0 based on status; won't pick up future overage utilization headers if API adds them.
