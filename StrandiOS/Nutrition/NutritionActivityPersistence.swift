import CryptoKit
import Foundation
import NoopCore

/// Per-account manual sessions, calibration, and day activity for energy screens.
enum NutritionActivityPersistence {
    struct Saved: Codable {
        var sessions: [ManualSession] = []
        var energyCorrection: EnergyCorrection?
        var dayActivity: DayActivity?
        var weights: [WeightEntry] = []
    }

    static func fileURL(accountKey: String?) -> URL {
        let base = NoopPersistence.shared.fileURL.deletingLastPathComponent()
        guard let accountKey else { return base.appending(path: "nutrition-activity-guest.json") }
        let digest = SHA256.hash(data: Data(accountKey.utf8)).prefix(8).map { String(format: "%02x", $0) }.joined()
        return base.appending(path: "nutrition-activity-\(digest).json")
    }

    static func load(accountKey: String?) -> Saved {
        let url = fileURL(accountKey: accountKey)
        guard let data = try? Data(contentsOf: url),
              let saved = try? JSONDecoder().decode(Saved.self, from: data) else { return Saved() }
        return saved
    }

    static func save(_ saved: Saved, accountKey: String?) {
        let url = fileURL(accountKey: accountKey)
        guard let data = try? JSONEncoder().encode(saved) else { return }
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? data.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }
}