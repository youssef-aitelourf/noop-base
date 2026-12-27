import CryptoKit
import Foundation
import NoopCore

/// Per-account manual sessions, calibration, and day activity for energy screens.
enum NutritionActivityPersistence {
    struct Saved: Codable {
        var sessions: [ManualSession]?
        var energyCorrection: EnergyCorrection?
        var dayActivity: DayActivity?
        var weights: [WeightEntry]?
    }

    enum LoadOutcome: Sendable {
        case absent
        case loaded(Saved)
        case unreadable
        case corrupt

        var value: Saved {
            switch self {
            case .loaded(let saved): saved
            default: Saved()
            }
        }

        var mayWrite: Bool {
            switch self {
            case .loaded, .absent: true
            case .unreadable, .corrupt: false
            }
        }
    }

    static func fileURL(accountKey: String?) -> URL {
        let base = NoopPersistence.shared.fileURL.deletingLastPathComponent()
        guard let accountKey else { return base.appending(path: "nutrition-activity-guest.json") }
        let digest = SHA256.hash(data: Data(accountKey.utf8)).prefix(8).map { String(format: "%02x", $0) }.joined()
        return base.appending(path: "nutrition-activity-\(digest).json")
    }

    static func load(accountKey: String?) -> LoadOutcome {
        let url = fileURL(accountKey: accountKey)
        let read = StoredFile.read(at: url) { try JSONDecoder().decode(Saved.self, from: $0) }
        switch read {
        case .absent: return .absent
        case .loaded(let saved): return .loaded(saved)
        case .unreadable: return .unreadable
        case .corrupt: return .corrupt
        }
    }

    @discardableResult
    static func save(_ saved: Saved, accountKey: String?) -> Bool {
        let url = fileURL(accountKey: accountKey)
        guard let data = try? JSONEncoder().encode(saved) else { return false }
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try data.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            return true
        } catch {
            return false
        }
    }
}