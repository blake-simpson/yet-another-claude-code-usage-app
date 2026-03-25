import XCTest
@testable import ClaudeUsage

final class KeychainReaderTests: XCTestCase {
    func testKeychainErrorDescriptions() {
        XCTAssertEqual(
            KeychainError.itemNotFound.errorDescription,
            "Claude Code credentials not found in Keychain. Please log in to Claude Code first."
        )
        XCTAssertEqual(
            KeychainError.accessDenied.errorDescription,
            "Keychain access denied. Please grant access when prompted."
        )
        XCTAssertEqual(
            KeychainError.unexpectedData.errorDescription,
            "Could not read Keychain data."
        )
        XCTAssertEqual(
            KeychainError.malformedJSON.errorDescription,
            "Claude Code credentials are corrupted."
        )
        XCTAssertEqual(
            KeychainError.missingToken.errorDescription,
            "OAuth token not found in Claude Code credentials."
        )
    }

    func testKeychainServiceConstant() {
        XCTAssertEqual(Constants.keychainService, "Claude Code-credentials")
    }
}
