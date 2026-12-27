#if os(iOS)
import NoopCloud
import NoopCore
import XCTest

@MainActor
final class AccountStorePerformTests: XCTestCase {
    private struct MemoryKeychain: CloudCredentialStore {
        var stored: CloudCredentials?
        func load() -> CloudCredentials? { stored }
        func save(_ credentials: CloudCredentials) -> Bool { stored = credentials; return true }
        func clear() { stored = nil }
    }

    func testNoopServerUnauthorizedMarksSessionEnded() async {
        let server = URL(string: "https://noop.example.com")!
        let credentials = CloudCredentials(
            server: server,
            session: CloudSession(token: "t1", expiresAt: Date().addingTimeInterval(3600), email: "a@b.c")
        )
        let keychain = MemoryKeychain(stored: credentials)
        let store = AccountStore(keychain: keychain)

        do {
            _ = try await store.perform { _ in
                throw NoopServerError.unauthorized("expired")
            }
            XCTFail("expected throw")
        } catch let error as NoopServerError {
            if case .unauthorized = error {} else { XCTFail("wrong error") }
        } catch {
            XCTFail("unexpected \(error)")
        }
        XCTAssertTrue(store.sessionEnded)
    }
}
#endif