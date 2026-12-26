import Foundation

/// Calls to the user's own server. The routes are those of server/app/routers in noop-whoop.
public struct CloudClient: Sendable {
    public let baseURL: URL
    private let token: String?
    private let session: URLSession

    public init(baseURL: URL, token: String? = nil, session: URLSession = CloudClient.privateSession) {
        self.baseURL = baseURL
        self.token = token
        self.session = session
    }

    /// Keeps no cookie and writes no answer to disk.
    public static let privateSession: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 15
        configuration.urlCache = nil
        configuration.httpCookieStorage = nil
        return URLSession(configuration: configuration)
    }()

    /// Accepts "noop.example.com" as well as a full address. Only a server on this machine may do without HTTPS.
    public static func baseURL(from text: String) -> URL? {
        var address = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !address.isEmpty else { return nil }
        if !address.contains("://") { address = "https://" + address }
        guard var parts = URLComponents(string: address), let host = parts.host?.lowercased(), !host.isEmpty,
              parts.user == nil, parts.password == nil
        else { return nil }
        let isLocal = host == "localhost" || host == "127.0.0.1"
        guard parts.scheme == "https" || (parts.scheme == "http" && isLocal) else { return nil }
        guard isLocal || host.contains(".") else { return nil }
        parts.host = host
        parts.path = ""
        parts.query = nil
        parts.fragment = nil
        return parts.url
    }

    // MARK: Signing in

    public func login(email: String, password: String, device: String) async throws -> CloudSession {
        try decode(await send("POST", ["auth", "login"], ["email": email, "password": password, "device": device]))
    }

    public func register(
        invitation: String, email: String, password: String, device: String
    ) async throws -> NewCloudSession {
        try newSession(await send("POST", ["auth", "register"], [
            "invitation": invitation, "email": email, "password": password, "device": device,
        ]))
    }

    /// `password` is the new one.
    public func recover(
        email: String, recoveryCode: String, password: String, device: String
    ) async throws -> NewCloudSession {
        try newSession(await send("POST", ["auth", "recover"], [
            "email": email, "recovery_code": recoveryCode, "password": password, "device": device,
        ]))
    }

    public func logout() async throws {
        _ = try await send("POST", ["auth", "logout"])
    }

    // MARK: Account

    public func account() async throws -> CloudAccount {
        try decode(await send("GET", ["account"]))
    }

    public func changePassword(from current: String, to password: String) async throws {
        _ = try await send("POST", ["account", "password"], ["current_password": current, "password": password])
    }

    public func newRecoveryCode(password: String) async throws -> String {
        try recoveryCode(await send("POST", ["account", "recovery-code"], ["password": password]))
    }

    public func signOut(deviceID: String) async throws {
        _ = try await send("DELETE", ["account", "devices", deviceID])
    }

    public func deleteAccount(password: String) async throws {
        _ = try await send("POST", ["account", "delete"], ["password": password])
    }

    public func export() async throws -> Data {
        try await send("GET", ["export"], timeout: 60)
    }

    // MARK: Invitations, for the person who runs the server

    public func invitations() async throws -> [CloudInvitation] {
        try decode(await send("GET", ["invitations"]))
    }

    public func invite() async throws -> CloudInvitation {
        try decode(await send("POST", ["invitations"]))
    }

    public func cancelInvitation(_ code: String) async throws {
        _ = try await send("DELETE", ["invitations", code])
    }

    public func people() async throws -> [CloudPerson] {
        try decode(await send("GET", ["people"]))
    }

    public func setAccess(personID: String, allowed: Bool) async throws {
        _ = try await send("POST", ["people", personID, allowed ? "enable" : "disable"])
    }

    public func newRecoveryCode(personID: String) async throws -> String {
        try recoveryCode(await send("POST", ["people", personID, "recovery-code"]))
    }

    // MARK: Requests

    private struct RecoveryCode: Decodable {
        let recoveryCode: String
    }

    private func recoveryCode(_ data: Data) throws -> String {
        let answer: RecoveryCode = try decode(data)
        return answer.recoveryCode
    }

    private func newSession(_ data: Data) throws -> NewCloudSession {
        NewCloudSession(session: try decode(data), recoveryCode: try recoveryCode(data))
    }

    private func decode<Answer: Decodable>(_ data: Data) throws -> Answer {
        do {
            return try Self.decoder.decode(Answer.self, from: data)
        } catch {
            throw CloudError.unexpectedAnswer
        }
    }

    private func send(
        _ method: String, _ path: [String], _ body: [String: String]? = nil, timeout: TimeInterval = 15
    ) async throws -> Data {
        var url = baseURL.appendingPathComponent("v1")
        for part in path { url.appendPathComponent(part) }
        var request = URLRequest(url: url, timeoutInterval: timeout)
        request.httpMethod = method
        if let token { request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization") }
        if let body {
            request.httpBody = try JSONEncoder().encode(body)
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        let answer: (data: Data, response: URLResponse)
        do {
            answer = try await session.data(for: request, delegate: RedirectRefusal())
        } catch let error as URLError where error.code == .cancelled {
            throw CancellationError()
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw CloudError.offline
        }
        guard let status = (answer.response as? HTTPURLResponse)?.statusCode else { throw CloudError.unexpectedAnswer }
        switch status {
        case 200..<300: return answer.data
        // The proxy answers these when the server behind it is stopped.
        case 502...504: throw CloudError.offline
        default: throw CloudError.refused(status)
        }
    }

    static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let text = try container.decode(String.self)
            // Python writes fractions of a second only when there are some.
            for fractions in [true, false] {
                let style = Date.ISO8601FormatStyle(includingFractionalSeconds: fractions)
                if let date = try? Date(text, strategy: style) { return date }
            }
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Not an ISO 8601 date")
        }
        return decoder
    }()
}

/// The session token must never follow a redirection to another address.
private final class RedirectRefusal: NSObject, URLSessionTaskDelegate {
    func urlSession(
        _ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
        newRequest request: URLRequest
    ) async -> URLRequest? {
        nil
    }
}
