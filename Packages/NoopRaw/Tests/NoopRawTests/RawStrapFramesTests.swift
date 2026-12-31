import Foundation
import XCTest
@testable import NoopRaw

final class RawStrapFramesTests: XCTestCase {
    func testReassemblesFragmentedFramesPerChannelFromPackedNraw() throws {
        let frameA = Whoop4Frame.encode(packetType: 47, seq: 24, cmd: 1, payload: Data(repeating: 0x11, count: 40))
        let frameB = Whoop4Frame.encode(packetType: 47, seq: 24, cmd: 2, payload: Data(repeating: 0x22, count: 40))

        // Split frameA across two BLE notifications on channel 4 and interleave frameB on channel 5.
        let splitA = frameA.count / 2
        let r1 = RawRecord(kind: .received, channel: 4, sequence: 1, phoneMs: 1_700_000_000_000, payload: frameA.prefix(splitA))
        let r2 = RawRecord(kind: .received, channel: 5, sequence: 2, phoneMs: 1_700_000_000_010, payload: frameB)
        let r3 = RawRecord(kind: .note, channel: 0, sequence: 3, phoneMs: 1_700_000_000_020, payload: Data("{\"note\":\"hi\"}".utf8))
        let r4 = RawRecord(kind: .received, channel: 4, sequence: 4, phoneMs: 1_700_000_000_030, payload: frameA.dropFirst(splitA))

        var rawBody = RawFormat.magic
        for r in [r1, r2, r3, r4] { rawBody.append(r.encoded()) }
        let packed = try RawFormat.pack(rawBody)

        let decoded = RawStrapFrames.frames(inPacked: packed)
        XCTAssertEqual(decoded.count, 2)
        XCTAssertEqual(decoded[0].cmd, 2)
        XCTAssertEqual(decoded[1].cmd, 1)
        XCTAssertEqual(decoded[0].rawFrame, frameB)
        XCTAssertEqual(decoded[1].rawFrame, frameA)
    }
}
