import XCTest
@testable import NoopRaw

/// A3: the dedicated raw server client and the upload rules around `RawJournal`.
/// Every byte here is synthetic.
final class RawServerTests: XCTestCase {
    private var root = URL(fileURLWithPath: "/")
    private let baseURL = URL(string: "https://noop.example.com")!

    override func setUp() {
        root = FileManager.default.temporaryDirectory.appendingPathComponent("noop-raw-a3-\(UUID().uuidString)")
        StubURLProtocol.reset()
    }

    override func tearDown() {
        StubURLProtocol.reset()
        try? FileManager.default.removeItem(at: root)
    }

    private func makeJournal() -> RawJournal {
        RawJournal(root: root)
    }

    private func makeFile(_ journal: RawJournal, lane: RawLane = .strap) throws -> RawFile {
        journal.append(.received, channel: 5, lane: lane, payload: Data([1, 2, 3, 4]))
        try journal.sync(lane)
        journal.closeFiles(all: true)
        return try XCTUnwrap(journal.readyFiles().first(where: { $0.lane == lane }))
    }

    private func makeSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        return URLSession(configuration: configuration)
    }

    private func client(token: String? = "test-token") -> RawServerClient {
        RawServerClient(baseURL: baseURL, token: token, session: makeSession())
    }

    // MARK: Files stay until the server confirms

    func testFileRemainsAfterNetworkError() async throws {
        let journal = makeJournal()
        let file = try makeFile(journal, lane: .strap)
        let content = try Data(contentsOf: file.url)
        let engine = RawSyncEngine(journal: journal)

        let result = await engine.upload(file: file, content: content) { _, _ in
            throw RawServerError.offline
        }

        XCTAssertEqual(result, .retry("Serveur injoignable. Vérifie ta connexion, puis réessaie."))
        XCTAssertTrue(FileManager.default.fileExists(atPath: file.url.path))
        XCTAssertEqual(journal.readyFiles().map(\.sha256), [file.sha256])
    }

    func testFileRemainsAfter500() async throws {
        StubURLProtocol.set { _ in (500, Data(#"{"detail":"Erreur interne."}"#.utf8)) }
        let journal = makeJournal()
        let file = try makeFile(journal, lane: .strap)
        let content = try Data(contentsOf: file.url)
        let server = client()
        let engine = RawSyncEngine(journal: journal)

        let result = await engine.upload(file: file, content: content) { file, data in
            try await server.uploadRaw(file, content: data)
        }

        if case .retry = result {} else { XCTFail("Expected retry, got \(result)") }
        XCTAssertTrue(FileManager.default.fileExists(atPath: file.url.path))
        XCTAssertEqual(journal.readyFiles().map(\.sha256), [file.sha256])
    }

    func test401MarksLoginNeededAndKeepsEverything() async throws {
        StubURLProtocol.set { _ in (401, Data(#"{"detail":"Session expirée. Reconnecte-toi."}"#.utf8)) }
        let journal = makeJournal()
        let file = try makeFile(journal, lane: .stream)
        let content = try Data(contentsOf: file.url)
        let server = client()
        let engine = RawSyncEngine(journal: journal)

        let result = await engine.upload(file: file, content: content) { file, data in
            try await server.uploadRaw(file, content: data)
        }

        XCTAssertEqual(result, .needsLogin("Session expirée. Reconnecte-toi."))
        XCTAssertTrue(FileManager.default.fileExists(atPath: file.url.path))
        XCTAssertEqual(journal.readyFiles().map(\.sha256), [file.sha256])
    }

    // MARK: Delete only after 204

    func testFileIsDeletedOnlyAfter204() async throws {
        let journal = makeJournal()
        let file = try makeFile(journal, lane: .stream)
        let content = try Data(contentsOf: file.url)
        let server = client()
        let engine = RawSyncEngine(journal: journal)

        // A 200 is not the server's 204 confirmation: the file must stay.
        StubURLProtocol.set { _ in (200, Data()) }
        let first = await engine.upload(file: file, content: content) { file, data in
            try await server.uploadRaw(file, content: data)
        }
        XCTAssertEqual(first, .retry("Le serveur a répondu quelque chose d'inattendu."))
        XCTAssertTrue(FileManager.default.fileExists(atPath: file.url.path))
        XCTAssertEqual(journal.readyFiles().map(\.sha256), [file.sha256])

        // The real confirmation frees the stream file.
        StubURLProtocol.set { _ in (204, Data()) }
        let second = await engine.upload(file: file, content: content) { file, data in
            try await server.uploadRaw(file, content: data)
        }
        XCTAssertEqual(second, .sent)
        XCTAssertFalse(FileManager.default.fileExists(atPath: file.url.path))
        XCTAssertTrue(journal.readyFiles().isEmpty)
    }

    func testRefusedFileIsSetAsideNotDeleted() async throws {
        StubURLProtocol.set { _ in (422, Data(#"{"detail":"Fichier vide."}"#.utf8)) }
        let journal = makeJournal()
        let file = try makeFile(journal, lane: .strap)
        let content = try Data(contentsOf: file.url)
        let server = client()
        let engine = RawSyncEngine(journal: journal)

        let result = await engine.upload(file: file, content: content) { file, data in
            try await server.uploadRaw(file, content: data)
        }

        XCTAssertEqual(result, .refused("Fichier vide."))
        XCTAssertFalse(FileManager.default.fileExists(atPath: file.url.path))
        XCTAssertEqual(journal.refusedCount(), 1)
        let refused = root.appendingPathComponent("local/refused").appendingPathComponent(file.url.lastPathComponent)
        XCTAssertTrue(FileManager.default.fileExists(atPath: refused.path))
    }

    // MARK: PUT request shape

    func testPutRequestSendsExactParametersAndBearer() async throws {
        let journal = makeJournal()
        let file = try makeFile(journal, lane: .strap)
        let content = try Data(contentsOf: file.url)
        let captured = Locked<URLRequest?>(nil)
        StubURLProtocol.set { request in
            captured.set(request)
            return (204, Data())
        }
        let session = makeSession()
        defer { session.invalidateAndCancel() }
        let server = RawServerClient(baseURL: baseURL, token: "secret-token", session: session)

        try await server.uploadRaw(file, content: content)

        let request = try XCTUnwrap(captured.get())
        XCTAssertEqual(request.httpMethod, "PUT")
        XCTAssertEqual(request.value(forHTTPHeaderField: "Authorization"), "Bearer secret-token")
        XCTAssertEqual(request.value(forHTTPHeaderField: "Content-Type"), "application/octet-stream")
        XCTAssertEqual(try requestBody(request), content)

        let url = try XCTUnwrap(request.url)
        let parts = try XCTUnwrap(URLComponents(url: url, resolvingAgainstBaseURL: false))
        XCTAssertEqual(parts.scheme, "https")
        XCTAssertEqual(parts.host, "noop.example.com")
        XCTAssertEqual(parts.path, "/v1/raw/\(file.sha256)")
        let query = Dictionary(uniqueKeysWithValues: (parts.queryItems ?? []).map { ($0.name, $0.value ?? "") })
        XCTAssertEqual(query, [
            "lane": "strap",
            "started_ms": String(file.startedMs),
            "ended_ms": String(file.endedMs),
            "records": String(file.records),
        ])
    }

    // MARK: Login and summary

    func testLoginSendsCredentialsAndDecodesSession() async throws {
        let captured = Locked<URLRequest?>(nil)
        StubURLProtocol.set { request in
            captured.set(request)
            let body = Data(#"{"token":"abc123","expires_at":"2026-12-27T18:30:00.123456Z","email":"user@example.com"}"#.utf8)
            return (200, body)
        }
        let session = makeSession()
        defer { session.invalidateAndCancel() }
        let server = RawServerClient(baseURL: baseURL, session: session)

        let answer = try await server.login(email: "user@example.com", password: "correct horse")

        XCTAssertEqual(answer.token, "abc123")
        XCTAssertEqual(answer.email, "user@example.com")
        XCTAssertEqual(answer.expiresAt.timeIntervalSince1970, 1_798_396_200.123456, accuracy: 0.001)

        let request = try XCTUnwrap(captured.get())
        XCTAssertEqual(request.httpMethod, "POST")
        XCTAssertEqual(request.url?.path, "/v1/auth/login")
        XCTAssertNil(request.value(forHTTPHeaderField: "Authorization"))
        let body = try XCTUnwrap(JSONSerialization.jsonObject(with: try requestBody(request)) as? [String: String])
        XCTAssertEqual(body, ["email": "user@example.com", "password": "correct horse"])
    }

    func testLogin429IsRateLimited() async throws {
        StubURLProtocol.set { _ in
            (429, Data(#"{"detail":"Trop d'essais. Attends quelques minutes."}"#.utf8))
        }
        let session = makeSession()
        defer { session.invalidateAndCancel() }
        let server = RawServerClient(baseURL: baseURL, session: session)

        do {
            _ = try await server.login(email: "user@example.com", password: "wrong")
            XCTFail("Expected rate limited")
        } catch let error as RawServerError {
            XCTAssertEqual(error, .rateLimited("Trop d'essais. Attends quelques minutes."))
        }
    }

    func testLogin401IsUnauthorized() async throws {
        StubURLProtocol.set { _ in
            (401, Data(#"{"detail":"E-mail ou mot de passe incorrect."}"#.utf8))
        }
        let session = makeSession()
        defer { session.invalidateAndCancel() }
        let server = RawServerClient(baseURL: baseURL, session: session)

        do {
            _ = try await server.login(email: "user@example.com", password: "wrong")
            XCTFail("Expected unauthorized")
        } catch let error as RawServerError {
            XCTAssertEqual(error, .unauthorized("E-mail ou mot de passe incorrect."))
        }
    }

    func testSummarySendsBearerAndDecodes() async throws {
        let captured = Locked<URLRequest?>(nil)
        StubURLProtocol.set { request in
            captured.set(request)
            let body = Data(#"""
            [{"lane":"strap","files":3,"bytes":1024,"records":40,"started_ms":1000,"ended_ms":2000,"received_at":"2026-12-27T18:30:00.123456Z"}]
            """#.utf8)
            return (200, body)
        }
        let session = makeSession()
        defer { session.invalidateAndCancel() }
        let server = RawServerClient(baseURL: baseURL, token: "secret-token", session: session)

        let summary = try await server.rawSummary()

        XCTAssertEqual(summary.count, 1)
        XCTAssertEqual(summary.first?.lane, "strap")
        XCTAssertEqual(summary.first?.files, 3)
        XCTAssertEqual(summary.first?.bytes, 1024)
        XCTAssertEqual(summary.first?.records, 40)
        XCTAssertEqual(summary.first?.startedMs, 1000)
        XCTAssertEqual(summary.first?.endedMs, 2000)
        let request = try XCTUnwrap(captured.get())
        XCTAssertEqual(request.httpMethod, "GET")
        XCTAssertEqual(request.url?.path, "/v1/raw/summary")
        XCTAssertEqual(request.value(forHTTPHeaderField: "Authorization"), "Bearer secret-token")
    }

    func testFileOverFiveMiB() async throws {
        let journal = makeJournal()
        let file = try makeFile(journal, lane: .strap)
        let big = Data(count: RawServerClient.maxFileBytes + 1)
        let server = client()
        do {
            try await server.uploadRaw(file, content: big)
            XCTFail("Expected too large")
        } catch let error as RawServerError {
            XCTAssertEqual(error, .fileTooLarge(RawServerClient.maxFileBytes + 1))
        }
    }

    // MARK: Helpers

    private func requestBody(_ request: URLRequest) throws -> Data {
        if let body = request.httpBody { return body }
        guard let stream = request.httpBodyStream else { return Data() }
        stream.open()
        defer { stream.close() }
        var data = Data()
        var buffer = [UInt8](repeating: 0, count: 64 * 1024)
        while stream.hasBytesAvailable {
            let read = stream.read(&buffer, maxLength: buffer.count)
            if read <= 0 { break }
            data.append(contentsOf: buffer[0..<read])
        }
        return data
    }
}

private final class Locked<Value>: @unchecked Sendable {
    private let lock = NSLock()
    private var value: Value

    init(_ value: Value) {
        self.value = value
    }

    func get() -> Value {
        lock.lock()
        defer { lock.unlock() }
        return value
    }

    func set(_ value: Value) {
        lock.lock()
        defer { lock.unlock() }
        self.value = value
    }
}

/// Stubs the HTTP answer without any network.
private final class StubURLProtocol: URLProtocol, @unchecked Sendable {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var handler: ((URLRequest) throws -> (Int, Data))?

    static func set(_ handler: @escaping (URLRequest) throws -> (Int, Data)) {
        lock.lock()
        self.handler = handler
        lock.unlock()
    }

    static func reset() {
        lock.lock()
        handler = nil
        lock.unlock()
    }

    override class func canInit(with request: URLRequest) -> Bool {
        true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        Self.lock.lock()
        let handler = Self.handler
        Self.lock.unlock()
        guard let handler else {
            client?.urlProtocol(self, didFailWithError: URLError(.unsupportedURL))
            return
        }
        do {
            let (status, data) = try handler(request)
            let url = request.url ?? URL(string: "https://noop.example.com")!
            let response = HTTPURLResponse(
                url: url, statusCode: status, httpVersion: "HTTP/1.1",
                headerFields: ["Content-Type": "application/json"]
            )!
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            if !data.isEmpty { client?.urlProtocol(self, didLoad: data) }
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}
