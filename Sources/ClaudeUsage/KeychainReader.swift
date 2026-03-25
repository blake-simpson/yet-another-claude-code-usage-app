import Foundation
import Security

enum KeychainError: Error, LocalizedError {
    case itemNotFound
    case accessDenied
    case unexpectedData
    case malformedJSON
    case missingToken

    var errorDescription: String? {
        switch self {
        case .itemNotFound:
            return "Claude Code credentials not found in Keychain. Please log in to Claude Code first."
        case .accessDenied:
            return "Keychain access denied. Please grant access when prompted."
        case .unexpectedData:
            return "Could not read Keychain data."
        case .malformedJSON:
            return "Claude Code credentials are corrupted."
        case .missingToken:
            return "OAuth token not found in Claude Code credentials."
        }
    }
}

struct KeychainReader {
    static func readOAuthToken() throws -> String {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: Constants.keychainService,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        switch status {
        case errSecSuccess:
            break
        case errSecItemNotFound:
            throw KeychainError.itemNotFound
        case errSecAuthFailed, errSecInteractionNotAllowed:
            throw KeychainError.accessDenied
        default:
            throw KeychainError.unexpectedData
        }

        guard let data = result as? Data else {
            throw KeychainError.unexpectedData
        }

        guard let jsonString = String(data: data, encoding: .utf8) else {
            throw KeychainError.unexpectedData
        }

        guard let jsonData = jsonString.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: jsonData) as? [String: Any]
        else {
            throw KeychainError.malformedJSON
        }

        guard let oauthDict = json["claudeAiOauth"] as? [String: Any],
              let accessToken = oauthDict["accessToken"] as? String,
              !accessToken.isEmpty
        else {
            throw KeychainError.missingToken
        }

        return accessToken
    }
}
