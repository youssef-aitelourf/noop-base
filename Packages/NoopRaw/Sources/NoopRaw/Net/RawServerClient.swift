import Foundation

public enum RawServerError: LocalizedError, Equatable, Sendable {
    case invalidAddress
    case offline
    /// The session has ended, or the e-mail and password do not match.
    case unauthorized(String)
    /// 15 attempts per 5 minutes on the server.
    case rateLimited(String)
    case refused(status: Int, message: String)
    case fileTooLarge(Int)
    case unexpectedAnswer

    public var errorDescription: String? {
        switch self {
        case .invalidAddress: "Adresse invalide. Exemple : noop.example.com"
        case .offline: "Serveur injoignable. Vérifie ta connexion, puis réessaie."
        case .unauthorized(let message), .rateLimited(let message), .refused(_, let message): message
        case .fileTooLarge: "Envoi trop volumineux."
        case .unexpectedAnswer: "Le serveur a répondu quelque chose d'inattendu."
        }
    }
}

/// The three fields the server answers to `POST /v1/auth/login`.
public struct RawServerSession: Codable, Equatable, Sendable {
    public let token: String
    public let expiresAt: Date
    public let email: String

    public init(token: String, expiresAt: Date, email: String) {
        self.token = token
        self.expiresAt = expiresAt
        self.email = email
    }
}

/// One lane's totals from `GET /v1/raw/summary`.
public struct RawServerSummary: Codable, Equatable, Sendable {
    public let lane: String
    public let files: Int
    public let bytes: Int
    public let records: Int
    public let startedMs: Int64
    public let endedMs: Int64
    public let receivedAt: Date

    public init(
        lane: String, files: Int, bytes: Int, records: Int, startedMs: Int64, endedMs: Int64,
        receivedAt: Date
    ) {
        self.lane = lane
        self.files = files
        self.bytes = bytes
        self.records = records
        self.startedMs = startedMs
        self.endedMs = endedMs
        self.receivedAt = receivedAt
    }
}

/// One row from `GET /v1/raw`.
public struct RawServerFile: Codable, Equatable, Sendable {
    public let seq: Int
    public let sha256: String
    public let lane: String
    public let startedMs: Int64
    public let endedMs: Int64
    public let records: Int
    public let size: Int
    public let receivedAt: Date
}

/// Read-only payload of `GET /v1/backup/steps`.
public struct RawStepsBackup: Equatable, Sendable {
    public let updatedAt: Date?
    public let stepsByDay: [String: Int]
    public let metersByDay: [String: Double]

    public init(updatedAt: Date?, stepsByDay: [String: Int], metersByDay: [String: Double]) {
        self.updatedAt = updatedAt
        self.stepsByDay = stepsByDay
        self.metersByDay = metersByDay
    }
}

/// Calls to the owner's Noop server for raw files only.
///
/// Replaces the nutrition account client for the raw copy: exactly three calls — login, raw upload
/// and raw summary — and nothing shared with `NutritionStore`.
public struct RawServerClient: Sendable {
    /// The server refuses any raw body larger than 5 MiB.
    public static let maxFileBytes = 5 * 1024 * 1024

    public let baseURL: URL
    private let token: String?
    private let session: URLSession

    public init(baseURL: URL, token: String? = nil, session: URLSession = RawServerClient.privateSession) {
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

    // MARK: The three calls

    /// `POST /v1/auth/login`: `{email, password}` → `{token, expires_at, email}`.
    public func login(email: String, password: String) async throws -> RawServerSession {
        struct Body: Encodable {
            let email: String
            let password: String
        }
        let body = try JSONEncoder().encode(Body(email: email, password: password))
        let answer = try await data("POST", ["auth", "login"], query: [:], body: body, timeout: 15)
        do {
            return try Self.decoder.decode(RawServerSession.self, from: answer)
        } catch {
            throw RawServerError.unexpectedAnswer
        }
    }

    /// `PUT /v1/raw/{sha256}?lane&started_ms&ended_ms&records`: the `.nraw` file as the body.
    /// Returns only once the server answered `204`: the whole file is on its disk.
    public func uploadRaw(_ file: RawFile, content: Data) async throws {
        guard content.count <= Self.maxFileBytes else { throw RawServerError.fileTooLarge(content.count) }
        let query = [
            "lane": file.lane.rawValue,
            "started_ms": String(file.startedMs),
            "ended_ms": String(file.endedMs),
            "records": String(file.records),
        ]
        _ = try await data(
            "PUT", ["raw", file.sha256], query: query, body: content, timeout: 120,
            contentType: "application/octet-stream", expectedStatus: 204
        )
    }

    /// `GET /v1/raw/summary`: what the server has received, one row per lane.
    public func rawSummary() async throws -> [RawServerSummary] {
        let answer = try await data("GET", ["raw", "summary"], query: [:], body: nil, timeout: 15)
        do {
            return try Self.decoder.decode([RawServerSummary].self, from: answer)
        } catch {
            throw RawServerError.unexpectedAnswer
        }
    }

    /// `GET /v1/raw`: one page of files, oldest first. `after` is the last `seq` already seen.
    public func listRaw(after: Int = 0, limit: Int = 500, lane: String? = nil) async throws -> [RawServerFile] {
        var query = ["after": String(after), "limit": String(limit)]
        if let lane { query["lane"] = lane }
        let answer = try await data("GET", ["raw"], query: query, body: nil, timeout: 30)
        do {
            return try Self.decoder.decode([RawServerFile].self, from: answer)
        } catch {
            throw RawServerError.unexpectedAnswer
        }
    }

    /// `GET /v1/raw/{sha256}`: the stored `.nraw` bytes.
    public func downloadRaw(sha256: String) async throws -> Data {
        try await data("GET", ["raw", sha256], query: [:], body: nil, timeout: 120)
    }

    /// `GET /v1/backup/steps`: read-only daily step totals saved by the iPhone app.
    /// Returns nil if the server has no steps backup yet (`404`).
    public func fetchStepsBackup() async throws -> RawStepsBackup? {
        struct Envelope: Decodable {
            struct Payload: Decodable {
                let steps: [String: Int]?
                let meters: [String: Double]?
            }
            let updatedAt: Date?
            let data: Payload?
        }
        let body: Data
        do {
            body = try await data("GET", ["backup", "steps"], query: [:], body: nil, timeout: 30)
        } catch RawServerError.refused(status: 404, message: _) {
            return nil
        }
        do {
            let env = try Self.decoder.decode(Envelope.self, from: body)
            return RawStepsBackup(
                updatedAt: env.updatedAt,
                stepsByDay: env.data?.steps ?? [:],
                metersByDay: env.data?.meters ?? [:]
            )
        } catch {
            throw RawServerError.unexpectedAnswer
        }
    }

    // MARK: Request

    private func data(
        _ method: String, _ path: [String], query: [String: String], body: Data?, timeout: TimeInterval,
        contentType: String = "application/json", expectedStatus: Int? = nil
    ) async throws -> Data {
        var url = baseURL.appending(path: "v1")
        for part in path { url.append(component: part) }
        if !query.isEmpty {
            url.append(queryItems: query.sorted { $0.key < $1.key }.map { URLQueryItem(name: $0.key, value: $0.value) })
        }
        var request = URLRequest(url: url, timeoutInterval: timeout)
        request.httpMethod = method
        if let token { request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization") }
        if let body {
            request.httpBody = body
            request.setValue(contentType, forHTTPHeaderField: "Content-Type")
        }

        let answer: (data: Data, response: URLResponse)
        do {
            answer = try await session.data(for: request, delegate: RedirectRefusal())
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as URLError where error.code == .cancelled {
            throw CancellationError()
        } catch {
            throw RawServerError.offline
        }
        guard let status = (answer.response as? HTTPURLResponse)?.statusCode else {
            throw RawServerError.unexpectedAnswer
        }
        if let expectedStatus {
            if status == expectedStatus { return answer.data }
            if (200..<300).contains(status) { throw RawServerError.unexpectedAnswer }
        } else if (200..<300).contains(status) {
            return answer.data
        }

        struct Failure: Decodable {
            let detail: String
        }
        let message = (try? JSONDecoder().decode(Failure.self, from: answer.data))?.detail
        switch status {
        case 401:
            throw RawServerError.unauthorized(message ?? "Session terminée.")
        case 429:
            throw RawServerError.rateLimited(message ?? "Trop d'essais. Attends quelques minutes.")
        // The proxy answers these when the server behind it is stopped.
        case 502...504 where message == nil:
            throw RawServerError.offline
        default:
            throw RawServerError.refused(
                status: status, message: message ?? "Le serveur a refusé la demande (\(status))."
            )
        }
    }

    // MARK: Formats

    static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        decoder.dateDecodingStrategy = .custom(decodeDate)
        return decoder
    }()

    /// Python writes fractions of a second only when there are some.
    @Sendable private static func decodeDate(_ decoder: any Decoder) throws -> Date {
        let container = try decoder.singleValueContainer()
        let text = try container.decode(String.self)
        if let date = try? Date(text, strategy: .iso8601) { return date }
        if let date = try? Date(text, strategy: Date.ISO8601FormatStyle(includingFractionalSeconds: true)) {
            return date
        }
        throw DecodingError.dataCorruptedError(in: container, debugDescription: "Not an ISO 8601 date")
    }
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
