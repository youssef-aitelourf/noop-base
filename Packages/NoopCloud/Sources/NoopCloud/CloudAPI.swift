import Foundation

extension CloudClient {
    // MARK: - Shared JSON API (accounts, nutrition, coach, backup)

    public static let apiEncoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }()

    public static let apiDecoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        decoder.dateDecodingStrategy = .custom(decodeAPIDate)
        return decoder
    }()

    public static let plainEncoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }()

    public static let plainDecoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom(decodeAPIDate)
        return decoder
    }()

    public func fetch<Answer: Decodable>(
        _ method: String, _ path: [String], query: [String: String] = [:], timeout: TimeInterval = 15
    ) async throws -> Answer {
        try Self.apiDecoder.decode(Answer.self, from: try await data(method, path, query: query, body: nil, timeout: timeout))
    }

    public func fetch<Answer: Decodable>(
        _ method: String, _ path: [String], body: some Encodable, timeout: TimeInterval = 15
    ) async throws -> Answer {
        try Self.apiDecoder.decode(
            Answer.self,
            from: try await data(method, path, query: [:], body: Self.apiEncoder.encode(body), timeout: timeout)
        )
    }

    public func submit(_ method: String, _ path: [String], body: (some Encodable)? = nil, timeout: TimeInterval = 15) async throws {
        let encoded = try body.map { try Self.apiEncoder.encode($0) }
        _ = try await data(method, path, query: [:], body: encoded, timeout: timeout)
    }

    public func submitIgnoringAnswer(_ method: String, _ path: [String], timeout: TimeInterval = 15) async throws {
        _ = try await data(method, path, query: [:], body: nil, timeout: timeout)
    }

    public func data(
        _ method: String, _ path: [String], query: [String: String] = [:], body: Data?, timeout: TimeInterval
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
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }

        let answer: (data: Data, response: URLResponse)
        do {
            answer = try await session.data(for: request, delegate: CloudRedirectRefusal.shared)
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as URLError where error.code == .cancelled {
            throw CancellationError()
        } catch {
            throw CloudError.offline
        }
        guard let status = (answer.response as? HTTPURLResponse)?.statusCode else {
            throw CloudError.unexpectedAnswer
        }
        if (200..<300).contains(status) { return answer.data }

        struct Failure: Decodable { let detail: String }
        let message = (try? JSONDecoder().decode(Failure.self, from: answer.data))?.detail
        switch status {
        case 401: throw CloudError.unauthorized(message)
        case 502...504 where message == nil: throw CloudError.offline
        default: throw CloudError.refused(status, message: message)
        }
    }

    /// Python writes fractions of a second only when there are some.
    private static func decodeAPIDate(_ decoder: any Decoder) throws -> Date {
        let container = try decoder.singleValueContainer()
        let text = try container.decode(String.self)
        if let date = try? Date(text, strategy: .iso8601) { return date }
        if let date = try? Date(text, strategy: Date.ISO8601FormatStyle(includingFractionalSeconds: true)) { return date }
        throw DecodingError.dataCorruptedError(in: container, debugDescription: "Not an ISO 8601 date")
    }
}

/// The session token must never follow a redirection to another address.
final class CloudRedirectRefusal: NSObject, URLSessionTaskDelegate, @unchecked Sendable {
    static let shared = CloudRedirectRefusal()
    func urlSession(
        _ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
        newRequest request: URLRequest
    ) async -> URLRequest? {
        nil
    }
}