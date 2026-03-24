# Notes

## 2026-03-24

### Environment
- `@Observable` macro requires macOS 14+ deployment target (not macOS 13). Package.swift was bumped from `.macOS(.v13)` to `.macOS(.v14)`.
- `swift test` fails with "no such module 'XCTest'" when only Command Line Tools are installed (no full Xcode). Tests require Xcode.app to be installed and selected via `xcode-select`.

### Discovery
- Real JSONL model IDs use short form (`claude-opus-4-6`) not dated form (`claude-opus-4-6-20250320`). Constants.modelDisplayNames keys updated accordingly.
- Some JSONL entries have model `<synthetic>` — these are non-standard entries. The parser handles them correctly by falling through to the raw model ID string.
- Verified parser against real data: 3325 assistant messages found in 7-day window across all projects.
