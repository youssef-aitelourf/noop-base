import Foundation

public enum CloudError: Error, Equatable, Sendable {
    case invalidAddress
    case offline
    /// The session has ended, or the e-mail and password do not match.
    case unauthorized(String?)
    /// The server answered with this HTTP status. The app words it, as it knows what was asked.
    case refused(Int, message: String? = nil)
    case unexpectedAnswer
}

public struct CloudSession: Codable, Equatable, Sendable {
    public let token: String
    public let expiresAt: Date
    public let email: String
}

/// A registration or a recovery: the only times the server shows a recovery code with a session.
public struct NewCloudSession: Equatable, Sendable {
    public let session: CloudSession
    public let recoveryCode: String
}

public struct CloudDevice: Codable, Equatable, Identifiable, Sendable {
    public let id: String
    public let name: String?
    public let createdAt: Date
    public let lastSeenAt: Date?
    public let current: Bool
}

public struct CloudAccount: Codable, Equatable, Sendable {
    public let email: String
    public let createdAt: Date
    public let owner: Bool
    public let hasRecoveryCode: Bool
    public let devices: [CloudDevice]
}

public struct CloudInvitation: Codable, Equatable, Identifiable, Sendable {
    public let code: String
    public let createdAt: Date
    public let expiresAt: Date
    public var id: String { code }
}

public struct CloudPerson: Codable, Equatable, Identifiable, Sendable {
    public let id: String
    public let email: String
    public let createdAt: Date
    public let disabled: Bool
}

/// Invitation and recovery codes, written in groups of four.
public enum CloudCode {
    public static let invitationGroups = 2
    public static let recoveryGroups = 4

    /// What is being typed or pasted, laid out as the server writes it.
    public static func format(_ typed: String, groups: Int) -> String {
        let letters = typed.uppercased().filter { $0.isASCII && ($0.isLetter || $0.isNumber) }.prefix(groups * 4)
        return stride(from: 0, to: letters.count, by: 4)
            .map { letters.dropFirst($0).prefix(4) }
            .joined(separator: "-")
    }

    public static func isComplete(_ typed: String, groups: Int) -> Bool {
        format(typed, groups: groups).count == groups * 5 - 1
    }
}

public enum CloudPassword {
    public static let minimumLength = 12
}
