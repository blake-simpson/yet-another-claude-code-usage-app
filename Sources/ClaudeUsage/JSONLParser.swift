import Foundation

/// Intermediate struct for decoding a full JSONL line.
/// Usage and model are nested under `message`, not top-level.
struct JSONLLine: Decodable {
    let type: String?
    let message: MessagePayload?
    let timestamp: String?

    struct MessagePayload: Decodable {
        let id: String?
        let model: String?
        let usage: TokenUsage?
        let stopReason: String?

        enum CodingKeys: String, CodingKey {
            case id
            case model
            case usage
            case stopReason = "stop_reason"
        }
    }
}

enum JSONLParserError: LocalizedError {
    case directoryNotFound
    case noUsageData
    case permissionError

    var errorDescription: String? {
        switch self {
        case .directoryNotFound:
            return "Claude Code data directory not found"
        case .noUsageData:
            return "No usage data found"
        case .permissionError:
            return "Cannot read Claude Code data — check permissions"
        }
    }
}

struct JSONLParser {
    let claudeDir: URL

    init(claudeDir: URL = Constants.projectsDir) {
        self.claudeDir = claudeDir
    }

    func parseRecentSessions(within timeWindow: TimeInterval = Constants.sevenDayWindow) throws -> [SessionMessage] {
        let fileManager = FileManager.default

        guard fileManager.fileExists(atPath: claudeDir.path) else {
            throw JSONLParserError.directoryNotFound
        }

        let cutoffDate = Date().addingTimeInterval(-timeWindow)
        var allMessages: [SessionMessage] = []

        // Scan project subdirectories
        let projectDirs: [URL]
        do {
            projectDirs = try fileManager.contentsOfDirectory(
                at: claudeDir,
                includingPropertiesForKeys: [.contentModificationDateKey],
                options: [.skipsHiddenFiles]
            )
        } catch {
            throw JSONLParserError.permissionError
        }

        let decoder = JSONDecoder()
        let isoFormatter = ISO8601DateFormatter()
        isoFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]

        for projectDir in projectDirs {
            var isDir: ObjCBool = false
            guard fileManager.fileExists(atPath: projectDir.path, isDirectory: &isDir),
                  isDir.boolValue else { continue }

            let files: [URL]
            do {
                files = try fileManager.contentsOfDirectory(
                    at: projectDir,
                    includingPropertiesForKeys: [.contentModificationDateKey],
                    options: [.skipsHiddenFiles]
                )
            } catch {
                continue // Skip directories we can't read
            }

            let jsonlFiles = files.filter { $0.pathExtension == "jsonl" }

            for file in jsonlFiles {
                // Pre-filter by file modification date
                if let attrs = try? fileManager.attributesOfItem(atPath: file.path),
                   let modDate = attrs[.modificationDate] as? Date,
                   modDate < cutoffDate {
                    continue
                }

                let messages = parseFile(file, cutoffDate: cutoffDate, decoder: decoder, isoFormatter: isoFormatter)
                allMessages.append(contentsOf: messages)
            }
        }

        return allMessages
    }

    private func parseFile(
        _ fileURL: URL,
        cutoffDate: Date,
        decoder: JSONDecoder,
        isoFormatter: ISO8601DateFormatter
    ) -> [SessionMessage] {
        guard let data = try? Data(contentsOf: fileURL),
              let content = String(data: data, encoding: .utf8) else {
            return []
        }

        let lines = content.components(separatedBy: .newlines)

        // Track best entry per message ID for deduplication.
        // Key: message ID, Value: (SessionMessage, hasStopReason)
        var bestByID: [String: (message: SessionMessage, hasStopReason: Bool)] = [:]
        // Messages without an ID are kept as-is (no deduplication possible).
        var messagesWithoutID: [SessionMessage] = []

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard !trimmed.isEmpty else { continue }

            guard let lineData = trimmed.data(using: .utf8),
                  let jsonlLine = try? decoder.decode(JSONLLine.self, from: lineData) else {
                continue // Skip malformed lines
            }

            // Only process assistant messages with usage data
            guard jsonlLine.type == "assistant",
                  let messagePayload = jsonlLine.message,
                  let usage = messagePayload.usage,
                  let model = messagePayload.model,
                  let timestampStr = jsonlLine.timestamp,
                  let timestamp = isoFormatter.date(from: timestampStr) else {
                continue
            }

            // Filter by timestamp
            guard timestamp >= cutoffDate else { continue }

            let sessionMessage = SessionMessage(
                model: model,
                timestamp: timestamp,
                usage: usage
            )

            guard let messageID = messagePayload.id else {
                messagesWithoutID.append(sessionMessage)
                continue
            }

            let hasStopReason = messagePayload.stopReason != nil

            if let existing = bestByID[messageID] {
                // Prefer the entry with a stop_reason; if both or neither have one, keep the later entry
                if hasStopReason || !existing.hasStopReason {
                    bestByID[messageID] = (sessionMessage, hasStopReason)
                }
            } else {
                bestByID[messageID] = (sessionMessage, hasStopReason)
            }
        }

        return bestByID.values.map(\.message) + messagesWithoutID
    }
}
