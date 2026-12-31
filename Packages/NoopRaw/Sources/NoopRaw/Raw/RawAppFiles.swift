import Foundation

/// Rebuilds the app files stored in `.nraw` records of kind `appFile`.
/// Same rule as `read_raw.py --app-files`: the last complete copy of each name wins.
public enum RawAppFiles {
    public struct PartHeader: Codable {
        public let name: String
        public let part: Int
        public let parts: Int
        public let size: Int
    }

    public static func files(in records: [RawRecord]) -> [String: Data] {
        var parts: [String: Data] = [:]
        var done: [String: Data] = [:]
        for record in records where record.kind == .appFile {
            guard let nl = record.payload.firstIndex(of: UInt8(ascii: "\n")) else { continue }
            let headerData = record.payload[..<nl]
            let body = record.payload[record.payload.index(after: nl)...]
            guard let header = try? JSONDecoder().decode(PartHeader.self, from: Data(headerData)) else { continue }
            if header.part == 0 { parts[header.name] = Data() }
            parts[header.name, default: Data()].append(contentsOf: body)
            if header.part == header.parts - 1, let assembled = parts.removeValue(forKey: header.name) {
                let name = (header.name as NSString).lastPathComponent
                done[name] = assembled
            }
        }
        return done
    }

    /// Unpack one stored `.nraw` file and return its records. Empty when the file is damaged.
    public static func records(inPacked file: Data) -> [RawRecord] {
        guard let content = try? RawFormat.unpack(file) else { return [] }
        return RawFormat.records(in: content).records
    }
}
