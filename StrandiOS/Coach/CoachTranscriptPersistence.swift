#if os(iOS)
import CryptoKit
import Foundation
import NoopCore

/// Per-account coach transcript + archived lines. Wiped from memory on sign-out; files stay on disk.
enum CoachTranscriptPersistence {
    struct File: Codable, Sendable {
        var messages: [CoachMessage] = []
        /// Messages cleared from the live thread but kept for history / older-day feed.
        var archived: [CoachMessage] = []
    }

  static func folder() -> URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = base.appending(path: "noop-coach", directoryHint: .isDirectory)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    static func fileURL(accountKey: String?) -> URL {
        let name: String
        if let accountKey {
            let digest = SHA256Digest.accountFileToken(accountKey)
            name = "transcript-\(digest).json"
        } else {
            name = "transcript-guest.json"
        }
        return folder().appending(path: name)
    }

    static func load(accountKey: String?) -> File {
        let url = fileURL(accountKey: accountKey)
        guard let data = try? Data(contentsOf: url),
              let file = try? JSONDecoder().decode(File.self, from: data) else {
            return File()
        }
        return file
    }

    static func save(_ file: File, accountKey: String?) {
        let url = fileURL(accountKey: accountKey)
        guard let data = try? JSONEncoder().encode(file) else { return }
        try? data.write(to: url, options: .atomic)
    }

    static func delete(accountKey: String?) {
        try? FileManager.default.removeItem(at: fileURL(accountKey: accountKey))
    }
}

private enum SHA256Digest {
    static func accountFileToken(_ accountKey: String) -> String {
        let digest = SHA256.hash(data: Data(accountKey.utf8))
        return digest.prefix(8).map { String(format: "%02x", $0) }.joined()
    }
}
#endif