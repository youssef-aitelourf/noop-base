import NoopCloud
import NoopCore
import SwiftUI
import UIKit

/// A text of these screens. They have their own table, so that NOOP's catalog stays as upstream ships it.
func accountText(_ key: String.LocalizationValue) -> String {
    String(localized: key, table: "Account")
}

/// Who is signed in to the user's own server. Without an account, the rest of the app works the same.
@MainActor
@Observable
final class AccountStore {
    static let shared = AccountStore()

    private(set) var credentials: CloudCredentials?
    private(set) var account: CloudAccount?
    /// The server no longer accepts the session: the password is needed again.
    private(set) var sessionEnded = false

    @ObservationIgnored private let keychain: any CloudCredentialStore

    init(keychain: any CloudCredentialStore = CloudKeychain(), defaults: UserDefaults = .standard) {
        self.keychain = keychain
        // The Keychain outlives the app: after a new installation, nobody is signed in.
        if !defaults.bool(forKey: "noop.account.installed") {
            keychain.clear()
            defaults.set(true, forKey: "noop.account.installed")
        }
        credentials = keychain.load()
    }

    var email: String? { credentials?.session.email }

    // MARK: Server

    /// Set at build time by NOOP_SERVER, which is not in Git. Nil in a build made without it.
    static var defaultServer: URL? {
        #if DEBUG
        if let address = UserDefaults.standard.string(forKey: "noop.account.testServer") {
            return CloudClient.baseURL(from: address)
        }
        #endif
        return CloudClient.baseURL(from: Bundle.main.object(forInfoDictionaryKey: "NoopServer") as? String ?? "")
    }

    private func signedInClient() throws -> CloudClient {
        guard let credentials, !sessionEnded else { throw CloudError.unauthorized(nil) }
        return CloudClient(baseURL: credentials.server, token: credentials.session.token)
    }

    // MARK: Signing in

    func login(server: URL, email: String, password: String) async throws {
        let session = try await CloudClient(baseURL: server)
            .login(email: email, password: password, device: DeviceModel.name)
        keep(session, server: server)
    }

    /// Returns the recovery code, which the server does not show again.
    func register(server: URL, invitation: String, email: String, password: String) async throws -> String {
        let new = try await CloudClient(baseURL: server)
            .register(invitation: invitation, email: email, password: password, device: DeviceModel.name)
        keep(new.session, server: server)
        return new.recoveryCode
    }

    func recover(server: URL, email: String, recoveryCode: String, password: String) async throws -> String {
        let new = try await CloudClient(baseURL: server)
            .recover(email: email, recoveryCode: recoveryCode, password: password, device: DeviceModel.name)
        keep(new.session, server: server)
        return new.recoveryCode
    }

    private func keep(_ session: CloudSession, server: URL) {
        let new = CloudCredentials(server: server, session: session)
        _ = keychain.save(new)
        credentials = new
        account = nil
        sessionEnded = false
        NotificationCenter.default.post(name: .noopAccountSessionChanged, object: nil)
    }

    private func forget() {
        keychain.clear()
        credentials = nil
        account = nil
        sessionEnded = false
        NotificationCenter.default.post(name: .noopAccountSessionChanged, object: nil)
    }

    // MARK: Account

    func refresh() async throws {
        account = try await perform { try await $0.account() }
    }

    /// Signs out here even without a connection. The server then ends the session on its own date.
    func logout() async {
        let client = try? signedInClient()
        forget()
        try? await client?.logout()
    }

    func delete(password: String) async throws {
        let purgeKey = credentials.map(Self.purgeKey(for:))
        try await perform { try await $0.deleteAccount(password: password) }
        if let purgeKey {
            NotificationCenter.default.post(
                name: .noopAccountDeleted,
                object: nil,
                userInfo: [Self.accountKeyUserInfoKey: purgeKey]
            )
        }
        forget()
    }

    /// Stable on-device key for nutrition and coach files tied to one signed-in account.
    static func purgeKey(for credentials: CloudCredentials) -> String {
        "\(credentials.server.absoluteString)|\(credentials.session.email)"
    }

    static let accountKeyUserInfoKey = "accountKey"

    /// Runs a call as the signed-in person, and notices when the session has ended.
    func perform<Answer: Sendable>(_ call: (CloudClient) async throws -> Answer) async throws -> Answer {
        let client = try signedInClient()
        let token = credentials?.session.token
        do {
            return try await call(client)
        } catch CloudError.unauthorized {
            markSessionEndedIfCurrent(token: token)
            throw CloudError.unauthorized(nil)
        } catch let error as NoopServerError {
            if case .unauthorized = error { markSessionEndedIfCurrent(token: token) }
            throw error
        }
    }

    private func markSessionEndedIfCurrent(token: String?) {
        if credentials?.session.token == token {
            sessionEnded = true
            NotificationCenter.default.post(name: .noopAccountSessionChanged, object: nil)
        }
    }
}

// MARK: - What went wrong, in words

enum AccountRequest {
    case login, register, recover, password, other
}

func accountErrorText(_ error: Error, during request: AccountRequest) -> String {
    guard let error = error as? CloudError else { return accountText("Something went wrong. Try again.") }
    switch (error, request) {
    case (.invalidAddress, _): return accountText("This server address is not valid.")
    case (.offline, _): return accountText("The server cannot be reached. Check your connection, then try again.")
    case (.unauthorized(_), .login): return accountText("Wrong email or password.")
    case (.unauthorized(_), .recover): return accountText("Wrong email or recovery code.")
    case (.refused(403, _), .register): return accountText("This invitation code is not valid or has expired.")
    case (.refused(409, _), .register): return accountText("An account already exists with this email.")
    case (.refused(422, _), .register): return accountText("Check the email, and the password: 12 characters at least.")
    case (.refused(422, _), _): return accountText("The password needs 12 characters at least.")
    case (.refused(403, _), .password): return accountText("Wrong password.")
    case (.unauthorized(_), _): return accountText("Your session has ended. Sign in again.")
    case (.refused(429, _), _): return accountText("Too many attempts. Wait a few minutes.")
    case (.refused(409, _), .password): return accountText("Other people use this server, and their access depends on your account.")
    default: return accountText("Something went wrong. Try again.")
    }
}

// MARK: - Device

/// iOS only tells an app "iPhone": the list of devices needs the model to tell two of them apart.
enum DeviceModel {
    private static let names = [
        "iPhone18,1": "iPhone 17 Pro", "iPhone18,2": "iPhone 17 Pro Max", "iPhone18,3": "iPhone 17",
        "iPhone18,4": "iPhone Air", "iPhone17,1": "iPhone 16 Pro", "iPhone17,2": "iPhone 16 Pro Max",
        "iPhone17,3": "iPhone 16", "iPhone17,4": "iPhone 16 Plus", "iPhone17,5": "iPhone 16e",
        "iPhone16,1": "iPhone 15 Pro", "iPhone16,2": "iPhone 15 Pro Max", "iPhone15,4": "iPhone 15",
        "iPhone15,5": "iPhone 15 Plus", "iPhone15,2": "iPhone 14 Pro", "iPhone15,3": "iPhone 14 Pro Max",
        "iPhone14,7": "iPhone 14", "iPhone14,8": "iPhone 14 Plus", "iPhone14,2": "iPhone 13 Pro",
        "iPhone14,3": "iPhone 13 Pro Max", "iPhone14,5": "iPhone 13", "iPhone14,4": "iPhone 13 mini",
        "iPhone14,6": "iPhone SE",
    ]

    @MainActor static var name: String {
        var system = utsname()
        uname(&system)
        let hardware = withUnsafeBytes(of: &system.machine) { bytes in
            String(decoding: bytes.prefix { $0 != 0 }, as: UTF8.self)
        }
        let machine: String = ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"] ?? hardware
        return names[machine] ?? UIDevice.current.model
    }
}

extension Notification.Name {
    static let noopAccountSessionChanged = Notification.Name("noop.account.sessionChanged")
    static let noopAccountDeleted = Notification.Name("noop.account.deleted")
}
