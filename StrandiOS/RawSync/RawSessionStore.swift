#if os(iOS)
import Foundation
import Security

/// Everything the raw copy needs to reach the owner's Noop server. Kept in the Keychain so an upload
/// works while the iPhone is locked in the background (`kSecAttrAccessibleAfterFirstUnlock`).
/// Never log `token` or any password.
struct RawServerAccount: Codable, Equatable, Sendable {
    let serverURL: URL
    let email: String
    var token: String
    let expiresAt: Date
    /// Set on a `401`: the server refused the token. The e-mail and server stay so the login form can
    /// ask only for the password, and nothing on disk is erased.
    var expired: Bool
}

enum RawSessionStoreError: LocalizedError, Equatable {
    case encodingFailed
    case keychainFailed(OSStatus)

    var errorDescription: String? {
        switch self {
        case .encodingFailed:
            "Impossible de préparer la session pour le trousseau."
        case .keychainFailed(let status):
            "Impossible d'enregistrer la session dans le trousseau (\(status))."
        }
    }
}

/// One generic-password item in the Keychain holding server address, e-mail, token and expiry.
struct RawSessionStore {
    private let service = "noop.raw.server"
    private let account = "session"

    private var baseQuery: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
    }

    func load() -> RawServerAccount? {
        var query = baseQuery
        query[kSecReturnData as String] = kCFBooleanTrue
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data,
              let account = try? JSONDecoder().decode(RawServerAccount.self, from: data)
        else { return nil }
        return account
    }

    func save(_ account: RawServerAccount) throws {
        guard let data = try? JSONEncoder().encode(account) else {
            throw RawSessionStoreError.encodingFailed
        }
        SecItemDelete(baseQuery as CFDictionary)
        var attributes = baseQuery
        attributes[kSecValueData as String] = data
        // Available after the first unlock so the copy keeps working while the iPhone is locked.
        attributes[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        let status = SecItemAdd(attributes as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw RawSessionStoreError.keychainFailed(status)
        }
    }

    func clear() {
        SecItemDelete(baseQuery as CFDictionary)
    }
}
#endif
