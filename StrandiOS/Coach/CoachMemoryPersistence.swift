#if os(iOS)
import CryptoKit
import Foundation
import NoopCore

/// Per-account coach athlete memory (remember / forget proposals).
enum CoachMemoryPersistence {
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
            name = "memory-\(digest).json"
        } else {
            name = "memory-guest.json"
        }
        return folder().appending(path: name)
    }

    static func load(accountKey: String?) -> [CoachMemoryItem] {
        let url = fileURL(accountKey: accountKey)
        guard let data = try? Data(contentsOf: url),
              let items = try? JSONDecoder().decode([CoachMemoryItem].self, from: data) else {
            return []
        }
        return items
    }

    static func save(_ items: [CoachMemoryItem], accountKey: String?) {
        let url = fileURL(accountKey: accountKey)
        guard let data = try? JSONEncoder().encode(items) else { return }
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