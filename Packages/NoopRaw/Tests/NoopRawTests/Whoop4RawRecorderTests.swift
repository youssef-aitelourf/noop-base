import CryptoKit
import XCTest
@testable import NoopRaw

/// Unit tests for A2 (`Whoop4RawRecorder`):
/// - WHOOP 4.0-only filter (WHOOP 5/MG, Polar, Oura, generic HR record nothing)
/// - `connected` / `restored` / `link-closed` ordering and `Whoop4RawTap` reset
/// - Received (notified + masked + read-once) and sent command recording
/// - `updateFullSignal` (R10/R11) state machine
/// - `syncStrapLane()` failing when disk refuses and recovering when writable again
///
/// Every byte here is synthetic — none comes from a real person's strap.
final class Whoop4RawRecorderTests: XCTestCase {
    private var root = URL(fileURLWithPath: "/")
    private let clock = Clock()

    private final class Clock: @unchecked Sendable {
        var date = Date(timeIntervalSince1970: 1_800_000_000)
    }

    override func setUp() {
        root = FileManager.default.temporaryDirectory.appendingPathComponent("noop-raw-a2-\(UUID().uuidString)")
    }

    override func tearDown() {
        _ = try? FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: root.path)
        try? FileManager.default.removeItem(at: root)
    }

    @MainActor
    private func makeRecorder() -> (Whoop4RawRecorder, RawJournal) {
        let clock = clock
        let journal = RawJournal(root: root, now: { clock.date })
        let recorder = Whoop4RawRecorder(
            journal: journal,
            now: { clock.date },
            timeZoneProvider: { TimeZone(secondsFromGMT: 3600) ?? .gmt }
        )
        return (recorder, journal)
    }

    private func allRecords(in journal: RawJournal) throws -> [RawRecord] {
        journal.closeFiles(all: true)
        var out: [RawRecord] = []
        for file in journal.readyFiles() {
            let packed = try Data(contentsOf: file.url)
            let content = try RawFormat.unpack(packed)
            out.append(contentsOf: RawFormat.records(in: content).records)
        }
        return out.sorted { $0.sequence < $1.sequence }
    }

    private func noteJSON(_ record: RawRecord) throws -> [String: String] {
        XCTAssertEqual(record.kind, .note)
        return try XCTUnwrap(JSONSerialization.jsonObject(with: record.payload) as? [String: String])
    }

    private func uuidBytes(_ hex: String) -> [UInt8] {
        var bytes: [UInt8] = []
        let clean = hex.replacingOccurrences(of: "-", with: "")
        var i = clean.startIndex
        while i < clean.endIndex {
            let j = clean.index(i, offsetBy: 2)
            bytes.append(UInt8(clean[i..<j], radix: 16)!)
            i = j
        }
        return bytes
    }

    private func makeFrame(type: UInt8, cmd: UInt8 = 1, payloadCount: Int, seed: UInt8 = 1) -> Data {
        Whoop4Frame.encode(
            packetType: type,
            seq: 7,
            cmd: cmd,
            payload: Data((0..<payloadCount).map { seed &+ UInt8(truncatingIfNeeded: $0 % 100) })
        )
    }

    // MARK: - WHOOP 4.0-only filter

    @MainActor func testNonWhoop4DevicesRecordNothing() throws {
        let (recorder, journal) = makeRecorder()

        // 1. WHOOP 5.0 / MG (fd4b0001 service + standard HR/battery/DIS)
        let whoop5Id = "11111111-1111-1111-1111-111111111111"
        recorder.prepareSession(note: "connected", strapId: whoop5Id, knownServiceUUIDs: nil)
        XCTAssertFalse(recorder.confirmServices([
            Whoop4RawRecorder.whoop5ServiceUUID, "180D", "180F", "180A",
        ], strapId: whoop5Id))
        XCTAssertFalse(recorder.isSessionActive)

        recorder.recordSent(Data([0xAA, 0x01]), characteristicUUID: "fd4b0002-cce1-4033-93ce-002d5875f58a", strapId: whoop5Id)
        recorder.recordSent(Data([0xAA, 0x02]), characteristicUUID: Whoop4UUID.cmdToStrap, strapId: whoop5Id)
        recorder.recordReceived(
            characteristicUUID: "fd4b0003-cce1-4033-93ce-002d5875f58a",
            uuidBytes: uuidBytes("fd4b0003-cce1-4033-93ce-002d5875f58a"),
            data: Data([1, 2, 3]),
            strapId: whoop5Id
        )
        recorder.recordReceived(
            characteristicUUID: "2A37",
            uuidBytes: [0x2A, 0x37],
            data: Data([0x10, 62]),
            strapId: whoop5Id
        )
        recorder.recordReceived(
            characteristicUUID: "2A19",
            uuidBytes: [0x2A, 0x19],
            data: Data([90]),
            strapId: whoop5Id
        )
        XCTAssertEqual(recorder.evaluateFullSignal(wantsFullSignal: true, canSendNow: true), .none)
        recorder.endSession(reason: "disconnected", strapId: whoop5Id)

        // 2. Generic HR / Polar / Oura (no WHOOP 4.0 service)
        let polarId = "22222222-2222-2222-2222-222222222222"
        recorder.prepareSession(note: "connected", strapId: polarId, knownServiceUUIDs: ["180D", "180F"])
        XCTAssertFalse(recorder.confirmServices(["180D", "180F"], strapId: polarId))
        recorder.recordReceived(
            characteristicUUID: "2A37",
            uuidBytes: [0x2A, 0x37],
            data: Data([0x00, 75]),
            strapId: polarId
        )
        XCTAssertEqual(recorder.evaluateFullSignal(wantsFullSignal: true, canSendNow: true), .none)
        recorder.endSession(reason: "disconnected", strapId: polarId)

        XCTAssertTrue(try allRecords(in: journal).isEmpty, "Non-WHOOP 4.0 devices must never write any record or note")
    }

    @MainActor func testRestoredWithPartialCachedServicesKeepsEarlyNotificationAndRestoredNote() throws {
        let (recorder, journal) = makeRecorder()
        let strapId = "66666666-6666-6666-6666-666666666666"

        // CoreBluetooth state restoration may expose only standard cached services (180D/180F)
        // before didDiscoverServices discovers 61080001.
        recorder.prepareSession(note: "restored", strapId: strapId, knownServiceUUIDs: ["180D", "180F"])
        XCTAssertFalse(recorder.isSessionActive)

        // Early WHOOP 4.0 data notification arrives before didDiscoverServices finishes.
        let earlyPacket = makeFrame(type: 0x2F, payloadCount: 20, seed: 9)
        recorder.recordReceived(
            characteristicUUID: Whoop4UUID.dataFromStrap,
            uuidBytes: uuidBytes(Whoop4UUID.dataFromStrap),
            data: earlyPacket,
            strapId: strapId
        )
        XCTAssertTrue(recorder.isSessionActive)

        // Subsequent service discovery confirms WHOOP 4.0 without emitting a duplicate note.
        XCTAssertTrue(recorder.confirmServices([Whoop4UUID.service, "180D", "180F"], strapId: strapId))
        recorder.endSession(reason: "disconnected", strapId: strapId)

        let records = try allRecords(in: journal)
        XCTAssertEqual(records.count, 3)
        XCTAssertEqual(try noteJSON(records[0])["note"], "restored")
        XCTAssertEqual(records[1].kind, .received)
        XCTAssertEqual(records[1].channel, 5)
        XCTAssertEqual(records[1].payload, earlyPacket)
        XCTAssertEqual(try noteJSON(records[2])["note"], "link-closed")
    }

    @MainActor func testRestoredBuffersEarlyStandardHRUntilConfirmedAndDropsForNonWhoop4() throws {
        let (recorder, journal) = makeRecorder()
        let whoop4Id = "77777777-7777-7777-7777-777777777777"
        let polarId = "88888888-8888-8888-8888-888888888888"

        // 1. Non-WHOOP 4.0 sends early 2A37 while pending -> rejected on confirmServices -> 0 records written.
        recorder.prepareSession(note: "restored", strapId: polarId, knownServiceUUIDs: ["180D", "180F"])
        recorder.recordReceived(
            characteristicUUID: "2A37",
            uuidBytes: [0x2A, 0x37],
            data: Data([0x00, 70]),
            strapId: polarId
        )
        XCTAssertFalse(recorder.confirmServices(["180D", "180F"], strapId: polarId))
        recorder.endSession(reason: "disconnected", strapId: polarId)
        XCTAssertTrue(try allRecords(in: journal).isEmpty)

        // 2. WHOOP 4.0 sends early 2A37 + 2A19 before didDiscoverServices -> flushed in order after "restored".
        recorder.prepareSession(note: "restored", strapId: whoop4Id, knownServiceUUIDs: ["180D", "180F"])
        let earlyHR = Data([0x10, 61, 0x00, 0x04])
        let earlyBat = Data([88])
        recorder.recordReceived(characteristicUUID: "2A37", uuidBytes: [0x2A, 0x37], data: earlyHR, strapId: whoop4Id)
        recorder.recordReceived(characteristicUUID: "2A19", uuidBytes: [0x2A, 0x19], data: earlyBat, strapId: whoop4Id)
        XCTAssertFalse(recorder.isSessionActive)

        XCTAssertTrue(recorder.confirmServices([Whoop4UUID.service, "180D", "180F"], strapId: whoop4Id))
        recorder.endSession(reason: "disconnected", strapId: whoop4Id)

        let records = try allRecords(in: journal)
        XCTAssertEqual(records.count, 4)
        XCTAssertEqual(try noteJSON(records[0])["note"], "restored")
        XCTAssertEqual(records[1].kind, .received)
        XCTAssertEqual(records[1].channel, 0x2A37)
        XCTAssertEqual(records[1].payload, earlyHR)
        XCTAssertEqual(records[2].kind, .received)
        XCTAssertEqual(records[2].channel, 0x2A19)
        XCTAssertEqual(records[2].payload, earlyBat)
        XCTAssertEqual(try noteJSON(records[3])["note"], "link-closed")
    }

    // MARK: - Session notes ordering, tap reset, received/read/sent kinds

    @MainActor func testSessionLifecycleConnectedRestoredLinkClosedAndTapReset() throws {
        let (recorder, journal) = makeRecorder()
        let strapId = "33333333-3333-3333-3333-333333333333"

        // Session 1: normal connect -> service discovery -> sent cmd -> received (hello masked, data, HR, DIS read) -> link-closed
        recorder.prepareSession(note: "connected", strapId: strapId, knownServiceUUIDs: nil)
        XCTAssertTrue(recorder.confirmServices([Whoop4UUID.service, "180D", "180F", "180A"], strapId: strapId))
        // Repeated confirmServices for the same active strap must NOT emit a duplicate connected note.
        XCTAssertTrue(recorder.confirmServices([Whoop4UUID.service, "180D"], strapId: strapId))

        let bondCmd = Whoop4Command.getBatteryLevel(seq: 1)
        recorder.recordSent(bondCmd, characteristicUUID: Whoop4UUID.cmdToStrap, strapId: strapId)

        // Hello response on channel 3: secret bytes 33..<87 must be zeroed and marked .masked.
        let helloReply = makeFrame(type: 0x24, cmd: 35, payloadCount: 133)
        recorder.recordReceived(
            characteristicUUID: Whoop4UUID.cmdFromStrap,
            uuidBytes: uuidBytes(Whoop4UUID.cmdFromStrap),
            data: helloReply,
            strapId: strapId
        )

        // Truncated type-43 stream fragment on channel 5 at the end of session 1:
        // tests that tap.reset() on disconnect/restore keeps session 2 clean.
        let truncatedStream = Data(makeFrame(type: 43, payloadCount: 200).prefix(30))
        recorder.recordReceived(
            characteristicUUID: Whoop4UUID.dataFromStrap,
            uuidBytes: uuidBytes(Whoop4UUID.dataFromStrap),
            data: truncatedStream,
            strapId: strapId
        )

        // Standard HR notification -> .received on 0x2A37
        recorder.recordReceived(
            characteristicUUID: "2A37",
            uuidBytes: [0x2A, 0x37],
            data: Data([0x10, 64, 0, 4]),
            strapId: strapId
        )

        // DIS Firmware Revision read-once characteristic -> .read on 0x2A26
        recorder.recordReceived(
            characteristicUUID: "2A26",
            uuidBytes: [0x2A, 0x26],
            data: Data("41.17.6.0".utf8),
            strapId: strapId
        )

        // End session twice -> only ONE link-closed note
        recorder.endSession(reason: "manual-disconnect", strapId: strapId)
        recorder.endSession(reason: "disconnected", strapId: strapId)

        // Session 2: iOS state restoration where a 61080005 notification arrives BEFORE didDiscoverServices
        clock.date += 5
        recorder.prepareSession(note: "restored", strapId: strapId, knownServiceUUIDs: nil)
        let histFrame = makeFrame(type: 0x2F, payloadCount: 89)
        recorder.recordReceived(
            characteristicUUID: Whoop4UUID.dataFromStrap,
            uuidBytes: uuidBytes(Whoop4UUID.dataFromStrap),
            data: histFrame,
            strapId: strapId
        )
        // Late didDiscoverServices confirms the already-promoted restored session (must NOT add a duplicate note).
        XCTAssertTrue(recorder.confirmServices([Whoop4UUID.service], strapId: strapId))
        recorder.endSession(reason: "bluetooth-powered-off", strapId: strapId)

        let records = try allRecords(in: journal)
        // Expected exact order:
        // 0: note "connected"
        // 1: sent (ch 2, bondCmd)
        // 2: masked (ch 3, helloReply with secret bytes zeroed)
        // 3: received (ch 5, truncatedStream -> stream lane)
        // 4: received (ch 0x2A37, HR)
        // 5: read (ch 0x2A26, DIS)
        // 6: note "link-closed" ("manual-disconnect")
        // 7: note "restored" (emitted BEFORE the restored notification!)
        // 8: received (ch 5, histFrame -> strap lane)
        // 9: note "link-closed" ("bluetooth-powered-off")
        XCTAssertEqual(records.count, 10)
        XCTAssertEqual(records.map(\.kind), [
            .note, .sent, .masked, .received, .received, .read, .note, .note, .received, .note,
        ])
        XCTAssertEqual(records.map(\.channel), [
            0, 2, 3, 5, 0x2A37, 0x2A26, 0, 0, 5, 0,
        ])
        XCTAssertEqual(records.map(\.sequence), records.map(\.sequence).sorted())

        let note0 = try noteJSON(records[0])
        XCTAssertEqual(note0["note"], "connected")
        XCTAssertEqual(note0["strap"], strapId)
        XCTAssertEqual(note0["secondsFromUTC"], "3600")

        XCTAssertEqual(records[1].payload, bondCmd)
        XCTAssertTrue((33..<87).allSatisfy { records[2].payload[$0] == 0 }, "Hello secret bytes must be zeroed")

        let note6 = try noteJSON(records[6])
        XCTAssertEqual(note6["note"], "link-closed")
        XCTAssertEqual(note6["reason"], "manual-disconnect")

        let note7 = try noteJSON(records[7])
        XCTAssertEqual(note7["note"], "restored")
        XCTAssertEqual(note7["strap"], strapId)

        XCTAssertEqual(records[8].payload, histFrame)

        let note9 = try noteJSON(records[9])
        XCTAssertEqual(note9["note"], "link-closed")
        XCTAssertEqual(note9["reason"], "bluetooth-powered-off")

        // Verify lane routing: truncatedStream landed in .stream; histFrame landed in .strap (tap was reset).
        let ready = journal.readyFiles()
        XCTAssertEqual(ready.filter { $0.lane == .stream }.count, 1)
        XCTAssertEqual(ready.filter { $0.lane == .strap }.count, 1)
    }

    // MARK: - Full signal state machine

    @MainActor func testFullSignalStateMachine() {
        let (recorder, _) = makeRecorder()
        let strapId = "44444444-4444-4444-4444-444444444444"

        // Inactive session -> never sends
        XCTAssertEqual(recorder.evaluateFullSignal(wantsFullSignal: true, canSendNow: true), .none)

        recorder.prepareSession(note: "connected", strapId: strapId, knownServiceUUIDs: [Whoop4UUID.service])

        // During backfill (canSendNow == false) -> leaves the link alone
        XCTAssertEqual(recorder.evaluateFullSignal(wantsFullSignal: true, canSendNow: false), .none)

        // Backfill done -> starts full signal
        XCTAssertEqual(recorder.evaluateFullSignal(wantsFullSignal: true, canSendNow: true), .start)
        XCTAssertTrue(recorder.fullSignalAsked)

        // Receive a stream packet -> flowing, so no duplicate start within 60 s
        let streamFrame = makeFrame(type: 43, payloadCount: 100)
        recorder.recordReceived(
            characteristicUUID: Whoop4UUID.dataFromStrap,
            uuidBytes: uuidBytes(Whoop4UUID.dataFromStrap),
            data: streamFrame,
            strapId: strapId
        )
        clock.date += 30
        XCTAssertEqual(recorder.evaluateFullSignal(wantsFullSignal: true, canSendNow: true), .none)

        // Silence >= 60 s -> asks again
        clock.date += 31
        XCTAssertEqual(recorder.evaluateFullSignal(wantsFullSignal: true, canSendNow: true), .start)

        // User turns it off -> stops once, then stays quiet
        XCTAssertEqual(recorder.evaluateFullSignal(wantsFullSignal: false, canSendNow: true), .stop)
        XCTAssertFalse(recorder.fullSignalAsked)
        XCTAssertEqual(recorder.evaluateFullSignal(wantsFullSignal: false, canSendNow: true), .none)

        // Turning it back on -> starts again; disconnecting resets fullSignalAsked
        XCTAssertEqual(recorder.evaluateFullSignal(wantsFullSignal: true, canSendNow: true), .start)
        recorder.endSession(reason: "disconnected", strapId: strapId)
        XCTAssertFalse(recorder.fullSignalAsked)
        XCTAssertNil(recorder.lastFullSignalAt)
    }

    // MARK: - Durable sync before history ack

    @MainActor func testSyncStrapLaneReflectsDiskFailureAndRecovery() throws {
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        try FileManager.default.setAttributes([.posixPermissions: 0o500], ofItemAtPath: root.path)

        let (recorder, journal) = makeRecorder()
        let strapId = "55555555-5555-5555-5555-555555555555"
        recorder.prepareSession(note: "connected", strapId: strapId, knownServiceUUIDs: [Whoop4UUID.service])
        recorder.recordReceived(
            characteristicUUID: Whoop4UUID.dataFromStrap,
            uuidBytes: uuidBytes(Whoop4UUID.dataFromStrap),
            data: makeFrame(type: 0x2F, payloadCount: 40),
            strapId: strapId
        )

        // Disk read-only -> sync MUST fail so Backfiller sets persistStalled = true and holds the ack
        XCTAssertFalse(recorder.syncStrapLane())

        // Disk writable again -> sync succeeds and data is preserved intact
        try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: root.path)
        XCTAssertTrue(recorder.syncStrapLane())
        let records = try allRecords(in: journal)
        XCTAssertEqual(records.map(\.kind), [.note, .received])
    }

    // MARK: - Channel mapping

    @MainActor func testChannelMappingMatchesRawFormatSpec() {
        XCTAssertEqual(Whoop4RawRecorder.channel(ofUUIDBytes: uuidBytes(Whoop4UUID.cmdToStrap)), 2)
        XCTAssertEqual(Whoop4RawRecorder.channel(ofUUIDBytes: uuidBytes(Whoop4UUID.cmdFromStrap)), 3)
        XCTAssertEqual(Whoop4RawRecorder.channel(ofUUIDBytes: uuidBytes(Whoop4UUID.eventsFromStrap)), 4)
        XCTAssertEqual(Whoop4RawRecorder.channel(ofUUIDBytes: uuidBytes(Whoop4UUID.dataFromStrap)), 5)
        XCTAssertEqual(Whoop4RawRecorder.channel(ofUUIDBytes: [0x2A, 0x37]), 0x2A37)
        XCTAssertEqual(Whoop4RawRecorder.channel(ofUUIDBytes: [0x2A, 0x19]), 0x2A19)
        XCTAssertEqual(Whoop4RawRecorder.channel(ofUUIDBytes: [0x2A, 0x25]), 0x2A25)
    }
}
