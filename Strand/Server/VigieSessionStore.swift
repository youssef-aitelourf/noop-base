import Foundation
import Security

/// Session for Vigie Mac. Token stays in the Keychain. Never log the token or the password.
struct VigieAccount: Codable, Equatable {
    let serverURL: URL
    let email: String
    var token: String
    let expiresAt: Date
}

enum VigieSessionStore {
    private static let service = "noop.vigie.server"
    private static let account = "session"

    private static var query: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
    }

    static func load() -> VigieAccount? {
        var q = query
        q[kSecReturnData as String] = kCFBooleanTrue
        q[kSecMatchLimit as String] = kSecMatchLimitOne
        var item: CFTypeRef?
        guard SecItemCopyMatching(q as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data,
              let value = try? JSONDecoder().decode(VigieAccount.self, from: data)
        else { return nil }
        return value
    }

    static func save(_ value: VigieAccount) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        SecItemDelete(query as CFDictionary)
        var add = query
        add[kSecValueData as String] = data
        add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        SecItemAdd(add as CFDictionary, nil)
    }

    static func clear() {
        SecItemDelete(query as CFDictionary)
    }
}
