import Foundation

public struct ServerSession: Codable, Equatable, Sendable {
    public let token: String
    public let expiresAt: Date
    public let email: String
}

/// A block of iPhone data kept on the server. The server stores it without reading it.
public struct BackupBlock<Content: Codable & Sendable>: Codable, Sendable {
    public let updatedAt: Date
    public let schemaVersion: Int
    public let data: Content

    private enum CodingKeys: String, CodingKey {
        case updatedAt = "updated_at"
        case schemaVersion = "schema_version"
        case data
    }

    public init(updatedAt: Date, schemaVersion: Int, data: Content) {
        self.updatedAt = updatedAt
        self.schemaVersion = schemaVersion
        self.data = data
    }
}

public struct BackupBlockInfo: Codable, Equatable, Sendable {
    public let block: String
    public let updatedAt: Date
    public let size: Int
}

/// What a recording is about.
public enum VoicePurpose: String, Encodable, Sendable {
    case meal, coach
}