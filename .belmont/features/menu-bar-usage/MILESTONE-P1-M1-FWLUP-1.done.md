# Milestone: M1 — App Shell and Data Layer (Single Task)

## Status
- **Milestone**: M1: App Shell and Data Layer
- **Git Baseline**: 97604e6934a0842e4d118628e568120ebb5177db
- **Mode**: Lightweight (next skill — single task, no analysis agents)
- **Created**: 2026-03-25
- **Tasks**:
  - [x] P1-M1-FWLUP-1: Deduplicate JSONL messages by message ID

## Orchestrator Context

### Current Task
P1-M1-FWLUP-1: Deduplicate JSONL messages by message ID

### Task Definition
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

### Relevant Technical Context
From TECH_PLAN.md:

**JSONLParser.swift** (PRD Tasks: P0-2) — Core logic for reading Claude Code's local JSONL data. The parser reads `~/.claude/projects/` subdirectories, finds `*.jsonl` files, decodes lines, and extracts messages with `usage` objects. The `JSONLLine` struct currently decodes `type`, `message` (with `model` and `usage`), and `timestamp`. The `message.id` and `stop_reason` fields need to be added to the decoding struct for deduplication.

**JSONL line format**:
```json
{
  "type": "assistant",
  "message": {
    "id": "msg_...",
    "model": "claude-opus-4-6-20250320",
    "usage": { "input_tokens": 1234, "output_tokens": 567, ... },
    "stop_reason": "end_turn"
  },
  "timestamp": "2026-03-24T10:30:00.000Z"
}
```

### File Paths
- **PRD**: .belmont/features/menu-bar-usage/PRD.md
- **PROGRESS**: .belmont/features/menu-bar-usage/PROGRESS.md
- **Feature Notes**: .belmont/features/menu-bar-usage/NOTES.md
- **Global Notes**: .belmont/NOTES.md

### Scope Boundaries
- **In Scope**: Only the single task listed above — deduplicating JSONL messages by message ID in JSONLParser.swift
- **Out of Scope**:
  - Auto-refresh / background polling (data fetches only on click)
  - Historical usage tracking or charting
  - Multiple account support
  - Windows/Linux support
  - Notifications or alerts
  - Customizable refresh intervals
  - Launch at login (can be added later)

### Learnings from Previous Sessions
No previous learnings found.

## Codebase Analysis
Not populated — lightweight mode skips the codebase agent. The implementation agent will explore the codebase as needed.

## Design Specifications
Not populated — lightweight mode skips the design agent.

## Implementation Log

### Summary
- **Tasks Completed**: 1
- **Tasks Blocked**: 0
- **Total Commits**: 1

---

### Task: P1-M1-FWLUP-1 — Deduplicate JSONL messages by message ID

**Status**: SUCCESS

**Files Modified**:
| File | Changes |
|------|---------|
| Sources/ClaudeUsage/JSONLParser.swift | Added `id` and `stopReason` fields to `MessagePayload` with CodingKeys; rewrote `parseFile` to deduplicate by message ID, preferring entries with a non-nil `stop_reason` |
| Tests/ClaudeUsageTests/JSONLParserTests.swift | Added 5 deduplication test cases: keeps stop_reason entry, keeps last when no stop_reason, different IDs kept separately, stop_reason preferred over later chunk, messages without ID not deduplicated |

**Tests Added**:
| Test File | Coverage |
|-----------|----------|
| Tests/ClaudeUsageTests/JSONLParserTests.swift | Deduplication by message ID: stop_reason preference, last-occurrence fallback, multi-ID separation, edge case for missing ID field |

**Verification Results**:
- TypeScript: N/A (Swift project)
- Swift Build: pass
- Linting: N/A (no linter configured)
- Tests: could not run (`swift test` fails — no Xcode installed, only CommandLineTools; pre-existing issue)
- Build: pass

**Commit**:
- **Hash**: 94e7b77
- **Message**: P1-M1-FWLUP-1: Deduplicate JSONL messages by message ID

---

### Out-of-Scope Issues Found (across all tasks)
None.

### Notes for Verification
- Tests cannot be run in this environment due to missing Xcode (only CommandLineTools installed). This is a pre-existing issue documented in NOTES.md.
- The deduplication logic preserves messages without an `id` field for backward compatibility with any older JSONL formats.
- When a message ID has an entry with `stop_reason` and a later entry without it, the `stop_reason` entry is kept (it represents the final response, not a subsequent streaming artifact).
