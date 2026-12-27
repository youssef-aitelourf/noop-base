import CryptoKit
import Foundation

/// On-disk nutrition cache for one signed-in account (meals, goals, profile). Sign-out must not
/// rewrite this file with an empty snapshot; only account deletion removes it.
public struct NutritionAccountCachePayload: Codable, Equatable, Sendable {
    public struct AccountRef: Codable, Equatable, Sendable {
        public var serverURL: URL
        public var email: String

        public init(serverURL: URL, email: String) {
            self.serverURL = serverURL
            self.email = email
        }
    }

    public var account: AccountRef?
    public var profile: BodyProfile?
    public var goals: [NutritionGoal]?
    public var days: [String: NutritionDay]?
    public var setupPostponed: Bool?
    public var stepsAsked: Bool?

    public init(
        account: AccountRef? = nil,
        profile: BodyProfile? = nil,
        goals: [NutritionGoal]? = nil,
        days: [String: NutritionDay]? = nil,
        setupPostponed: Bool? = nil,
        stepsAsked: Bool? = nil
    ) {
        self.account = account
        self.profile = profile
        self.goals = goals
        self.days = days
        self.setupPostponed = setupPostponed
        self.stepsAsked = stepsAsked
    }
}

public enum NutritionAccountCacheFile {
    public static let guestFileName = "nutrition-guest.json"

    public static func url(accountKey: String?, in directory: URL) -> URL {
        guard let accountKey else {
            return directory.appending(path: guestFileName)
        }
        let digest = SHA256.hash(data: Data(accountKey.utf8)).prefix(8).map { String(format: "%02x", $0) }.joined()
        return directory.appending(path: "nutrition-\(digest).json")
    }

    public static func read(from url: URL) throws -> NutritionAccountCachePayload? {
        let read = StoredFile.read(at: url) { try JSONDecoder().decode(NutritionAccountCachePayload.self, from: $0) }
        return read.value
    }

    public static func write(_ payload: NutritionAccountCachePayload, to url: URL) throws {
        let data = try JSONEncoder().encode(payload)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: url, options: [.atomic])
    }
}