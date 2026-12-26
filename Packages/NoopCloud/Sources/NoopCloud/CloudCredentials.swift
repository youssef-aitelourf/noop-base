import Foundation
import Security

/// Who is signed in, and where. Kept in the Keychain only: it holds the session token.
public struct CloudCredentials: Codable, Equatable, Sendable {
    public let server: URL
    public let session: CloudSession

    public init(server: URL, session: CloudSession) {
        self.server = server
        self.session = session
    }
}

public protocol CloudCredentialStore: Sendable {
    func load() -> CloudCredentials?
    func save(_ credentials: CloudCredentials) -> Bool
    func clear()
}

/// Stays on this device: neither an iCloud Keychain nor a backup carries it to another one.
public struct CloudKeychain: CloudCredentialStore {
    private let service: String

    public init(service: String = "com.youssefaitelourf.noop.cloud") {
        self.service = service
    }

    private var query: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: "session",
        ]
    }

    public func load() -> CloudCredentials? {
        var query = query
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess, let data = item as? Data else {
            return nil
        }
        return try? JSONDecoder().decode(CloudCredentials.self, from: data)
    }

    public func save(_ credentials: CloudCredentials) -> Bool {
        guard let data = try? JSONEncoder().encode(credentials) else { return false }
        clear()
        var item = query
        item[kSecValueData as String] = data
        item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        return SecItemAdd(item as CFDictionary, nil) == errSecSuccess
    }

    public func clear() {
        SecItemDelete(query as CFDictionary)
    }
}
