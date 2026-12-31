import XCTest
@testable import NoopRaw

final class RawAppFilesTests: XCTestCase {
    func testRebuildsSplitAppFile() throws {
        let payload1 = try part(name: "NOOP-backup.noopbak", part: 0, parts: 2, size: 4, body: Data([1, 2]))
        let payload2 = try part(name: "NOOP-backup.noopbak", part: 1, parts: 2, size: 4, body: Data([3, 4]))
        let records = [
            RawRecord(kind: .appFile, channel: 0, sequence: 1, phoneMs: 1, payload: payload1),
            RawRecord(kind: .appFile, channel: 0, sequence: 2, phoneMs: 2, payload: payload2),
        ]
        let files = RawAppFiles.files(in: records)
        XCTAssertEqual(files["NOOP-backup.noopbak"], Data([1, 2, 3, 4]))
    }

    private func part(name: String, part: Int, parts: Int, size: Int, body: Data) throws -> Data {
        let header = try JSONEncoder().encode(RawAppFiles.PartHeader(name: name, part: part, parts: parts, size: size))
        var payload = header
        payload.append(UInt8(ascii: "\n"))
        payload.append(body)
        return payload
    }
}
