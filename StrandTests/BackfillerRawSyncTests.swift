import XCTest
@testable import Strand
import WhoopProtocol
import WhoopStore

/// Unit tests for the A2 critical durability invariant in `Backfiller`:
/// - When `rawSync` fails on a WHOOP 4.0 chunk, `Backfiller` MUST NOT write `strap_trim` and
///   MUST NOT call `ackTrim`, and MUST latch `persistStalled = true` so subsequent empty
///   `HISTORY_END` chunks in the same session cannot advance past the un-synced batch either.
/// - When `rawSync` succeeds on WHOOP 4.0, `rawSync` runs BEFORE `setCursor("strap_trim")` and
///   `ackTrim`.
/// - For a non-WHOOP 4.0 family (`.whoop5`), `rawSync` is NEVER called and NEVER blocks the ack.
final class BackfillerRawSyncTests: XCTestCase {

    private final class SpyStore: BackfillStoreWriting {
        var events: [String] = []
        var cursors: [(name: String, value: Int)] = []

        @discardableResult
        func insert(_ streams: Streams, deviceId: String) async throws
            -> (hr: Int, rr: Int, events: Int, battery: Int,
                spo2: Int, skinTemp: Int, resp: Int, gravity: Int) {
            events.append("insert")
            return (streams.hr.count, streams.rr.count, 0, 0,
                    streams.spo2.count, streams.skinTemp.count, streams.resp.count, streams.gravity.count)
        }

        func enqueueRawBatch(_ meta: RawBatchMeta, frames: [[UInt8]]) async throws {
            events.append("enqueueRaw")
        }

        func setCursor(_ name: String, _ value: Int) async throws {
            events.append("setCursor:\(name)=\(value)")
            cursors.append((name, value))
        }

        func cursor(_ name: String) async throws -> Int? { nil }
    }

    private func le32(_ v: UInt32) -> [UInt8] {
        [UInt8(v & 0xFF), UInt8((v >> 8) & 0xFF), UInt8((v >> 16) & 0xFF), UInt8((v >> 24) & 0xFF)]
    }

    private func hexBytes(_ s: String) -> [UInt8] {
        var out: [UInt8] = []
        out.reserveCapacity(s.count / 2)
        var i = s.startIndex
        while i < s.endIndex {
            let j = s.index(i, offsetBy: 2)
            out.append(UInt8(s[i..<j], radix: 16)!)
            i = j
        }
        return out
    }

    private func whoop4HistoryEnd(trim: UInt32, unix: UInt32 = 1_700_000_000) -> [UInt8] {
        frameFromPayload(le32(unix) + [0, 0] + le32(0) + le32(trim), type: 49, seq: 0, cmd: 2)
    }

    /// Real WHOOP 5 METADATA HISTORY_END frame (trim = 112193, from Whoop5HistoricalTests).
    private var whoop5HistoryEnd: [UInt8] {
        hexBytes("aa011c00010023d1316a0284a3266a0a373d00000041b601001000000000000044d21e3d")
    }

    /// Synthetic WHOOP 4.0 v25 historical record frame (from BackfillerSessionTallyTests).
    private var whoop4RecordFrame: [UInt8] {
        hexBytes("aa50000c2f190013390000140d2b6a4075010068a2010032fdbcfd98fdd3fdccfd47ffb00366064f073e06c103d3016cffa2fc87fa2ffae5fdbe03140675060c0510012dff1bfec0018f3c500500010068dc8f44")
    }

    @MainActor func testWhoop4HoldsCursorAndAckWhenRawSyncFails() async {
        let store = SpyStore()
        var acked: [UInt32] = []
        var rawSyncCalls = 0
        let backfiller = Backfiller(
            store: store,
            deviceId: "test",
            ackTrim: { trim, _ in acked.append(trim) },
            rawSync: {
                rawSyncCalls += 1
                return false
            }
        )

        backfiller.begin(family: .whoop4)
        await backfiller.ingest(whoop4RecordFrame)
        await backfiller.ingest(whoop4HistoryEnd(trim: 100))

        XCTAssertEqual(rawSyncCalls, 1)
        XCTAssertTrue(backfiller.persistStalled, "rawSync failure must latch persistStalled")
        XCTAssertTrue(store.cursors.isEmpty, "strap_trim cursor must NOT advance when rawSync fails")
        XCTAssertTrue(acked.isEmpty, "HISTORY_END must NOT be acked when rawSync fails")

        // A subsequent empty HISTORY_END in the same session must also stay stalled and NOT ack.
        await backfiller.ingest(whoop4HistoryEnd(trim: 200))
        XCTAssertEqual(rawSyncCalls, 1, "stalled session must bail out before re-running rawSync")
        XCTAssertTrue(store.cursors.isEmpty)
        XCTAssertTrue(acked.isEmpty)
    }

    @MainActor func testWhoop4RunsRawSyncBeforeSetCursorAndAckWhenItSucceeds() async {
        let store = SpyStore()
        var acked: [UInt32] = []
        let backfiller = Backfiller(
            store: store,
            deviceId: "test",
            ackTrim: { trim, _ in
                store.events.append("ack:\(trim)")
                acked.append(trim)
            },
            rawSync: {
                store.events.append("rawSync")
                return true
            }
        )

        backfiller.begin(family: .whoop4)
        await backfiller.ingest(whoop4RecordFrame)
        await backfiller.ingest(whoop4HistoryEnd(trim: 100))

        XCTAssertFalse(backfiller.persistStalled)
        XCTAssertEqual(store.cursors.map(\.name), ["strap_trim"])
        XCTAssertEqual(store.cursors.map(\.value), [100])
        XCTAssertEqual(acked, [100])
        XCTAssertEqual(store.events, ["insert", "rawSync", "setCursor:strap_trim=100", "ack:100"])
    }

    @MainActor func testWhoop5NeverCallsOrBlocksOnRawSync() async {
        let store = SpyStore()
        var acked: [UInt32] = []
        var rawSyncCalled = false
        let backfiller = Backfiller(
            store: store,
            deviceId: "test",
            ackTrim: { trim, _ in acked.append(trim) },
            rawSync: {
                rawSyncCalled = true
                return false
            }
        )

        backfiller.begin(family: .whoop5)
        await backfiller.ingest(whoop5HistoryEnd)

        XCTAssertFalse(rawSyncCalled, "WHOOP 5/MG must never invoke WHOOP 4.0 rawSync")
        XCTAssertFalse(backfiller.persistStalled)
        XCTAssertEqual(store.cursors.map(\.value), [112_193])
        XCTAssertEqual(acked, [112_193])
    }
}
