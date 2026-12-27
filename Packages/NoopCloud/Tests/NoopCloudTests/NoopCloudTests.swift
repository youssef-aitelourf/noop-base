import XCTest
@testable import NoopCloud

final class NoopCloudTests: XCTestCase {
    private let server = URL(string: "https://noop.example.com")!

    private func client(token: String? = nil) -> CloudClient {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [FakeServer.self]
        return CloudClient(baseURL: server, token: token, session: URLSession(configuration: configuration))
    }

    override func tearDown() {
        FakeServer.answer = nil
        super.tearDown()
    }

    func testAddresses() {
        XCTAssertEqual(CloudClient.baseURL(from: " Noop.Example.com/x?y=1 ")?.absoluteString, "https://noop.example.com")
        XCTAssertEqual(CloudClient.baseURL(from: "http://localhost:8767")?.absoluteString, "http://localhost:8767")
        for wrong in ["", "noop", "http://noop.example.com", "https://me:secret@noop.example.com"] {
            XCTAssertNil(CloudClient.baseURL(from: wrong), wrong)
        }
    }

    func testCodesAreLaidOutWhileTyping() {
        XCTAssertEqual(CloudCode.format("k7qf3", groups: 2), "K7QF-3")
        XCTAssertEqual(CloudCode.format(" k7qf 3mxa zz", groups: 2), "K7QF-3MXA")
        XCTAssertEqual(CloudCode.format("K7QF-3MXA", groups: 2), "K7QF-3MXA")
        XCTAssertEqual(CloudCode.format("", groups: 4), "")
        XCTAssertTrue(CloudCode.isComplete("K7QF-3MXA", groups: 2))
        XCTAssertTrue(CloudCode.isComplete("k7qf3mxa", groups: 2))
        XCTAssertFalse(CloudCode.isComplete("K7QF-3MX", groups: 2))
        XCTAssertTrue(CloudCode.isComplete("R4TN-8WKD-2HYP-J6VC", groups: 4))
    }

    func testRegistration() async throws {
        FakeServer.answer = (201, #"{"token":"t","expires_at":"2027-03-26T10:00:00.123456Z","email":"alex@example.com","recovery_code":"R4TN-8WKD-2HYP-J6VC"}"#)
        let new = try await client().register(
            invitation: "K7QF-3MXA", email: "alex@example.com", password: "secret", device: "iPhone"
        )
        XCTAssertEqual(new.recoveryCode, "R4TN-8WKD-2HYP-J6VC")
        XCTAssertEqual(new.session.token, "t")
        let request = try XCTUnwrap(FakeServer.last)
        XCTAssertEqual(request.url?.absoluteString, "https://noop.example.com/v1/auth/register")
        XCTAssertNil(request.value(forHTTPHeaderField: "Authorization"))
    }

    func testAccount() async throws {
        FakeServer.answer = (200, #"""
        {"email":"alex@example.com","created_at":"2026-12-26T10:00:00Z","owner":true,"has_recovery_code":false,
         "devices":[{"id":"1","name":null,"created_at":"2026-12-26T10:00:00.5Z","last_seen_at":null,"current":true}]}
        """#)
        let account = try await client(token: "t").account()
        XCTAssertTrue(account.owner)
        XCTAssertFalse(account.hasRecoveryCode)
        XCTAssertNil(account.devices[0].name)
        XCTAssertEqual(FakeServer.last?.value(forHTTPHeaderField: "Authorization"), "Bearer t")
    }

    func testRefusals() async {
        for (status, expected) in [(401, CloudError.unauthorized(nil)), (502, .offline), (200, .unexpectedAnswer)] {
            FakeServer.answer = (status, "{}")
            do {
                _ = try await client(token: "t").account()
                XCTFail("\(status) must fail")
            } catch {
                XCTAssertEqual(error as? CloudError, expected)
            }
        }
    }

    func testKeychain() throws {
        let keychain = CloudKeychain(service: "noop.tests.\(UUID().uuidString)")
        defer { keychain.clear() }
        XCTAssertNil(keychain.load())
        let session = CloudSession(token: "t", expiresAt: Date(timeIntervalSince1970: 2_000_000_000), email: "alex@example.com")
        let credentials = CloudCredentials(server: server, session: session)
        try XCTSkipUnless(keychain.save(credentials), "No Keychain here")
        XCTAssertEqual(keychain.load(), credentials)
        keychain.clear()
        XCTAssertNil(keychain.load())
    }
}

private final class FakeServer: URLProtocol {
    nonisolated(unsafe) static var answer: (status: Int, body: String)?
    nonisolated(unsafe) static var last: URLRequest?

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}

    override func startLoading() {
        Self.last = request
        guard let answer = Self.answer, let url = request.url,
              let response = HTTPURLResponse(url: url, statusCode: answer.status, httpVersion: nil, headerFields: nil)
        else { return }
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(answer.body.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }
}
