import Foundation
import NoopRaw

/// A4 end-to-end driver. Generates made-up WHOOP 4.0 packets through `Whoop4RawRecorder`, closes the
/// `.nraw` files, signs in to a Noop server, sends the files through `RawSyncEngine`, and checks the
/// local state after the `204` plus `GET /v1/raw/summary`.
///
/// Usage: raw-e2e <journal-root> <server-url> <email> <password> <report-json>
/// Nothing here comes from a real strap or a real account.

struct E2EFailure: Error, CustomStringConvertible {
    let description: String
    init(_ description: String) { self.description = description }
}

final class Clock: @unchecked Sendable {
    private let lock = NSLock()
    private var current: Date

    init(_ date: Date) { current = date }

    var date: Date {
        lock.lock()
        defer { lock.unlock() }
        return current
    }

    func advance(_ seconds: TimeInterval) {
        lock.lock()
        current = current.addingTimeInterval(seconds)
        lock.unlock()
    }
}

func hex(_ data: Data) -> String {
    data.map { String(format: "%02x", $0) }.joined()
}

func uuidBytes(_ uuid: String) -> [UInt8] {
    let clean = uuid.replacingOccurrences(of: "-", with: "")
    var bytes: [UInt8] = []
    var index = clean.startIndex
    while index < clean.endIndex {
        let end = clean.index(index, offsetBy: 2)
        guard let byte = UInt8(clean[index..<end], radix: 16) else { return [] }
        bytes.append(byte)
        index = end
    }
    return bytes
}

@main
struct RawE2E {
    static func main() async {
        do {
            try await run()
        } catch {
            FileHandle.standardError.write(Data("raw-e2e: \(error)\n".utf8))
            exit(1)
        }
    }

    @MainActor
    static func run() async throws {
        let args = CommandLine.arguments
        guard args.count == 6 else {
            throw E2EFailure("usage: raw-e2e <journal-root> <server-url> <email> <password> <report-json>")
        }
        let journalRoot = URL(fileURLWithPath: args[1], isDirectory: true)
        guard let baseURL = RawServerClient.baseURL(from: args[2]) else {
            throw E2EFailure("invalid server address: \(args[2])")
        }
        let email = args[3]
        let password = args[4]
        let reportURL = URL(fileURLWithPath: args[5])

        // Known clock: 2026-12-27 12:00:00 UTC. Every packet below is invented.
        let start = Date(timeIntervalSince1970: 1_798_372_800)
        let clock = Clock(start)
        let journal = RawJournal(root: journalRoot, now: { clock.date })
        let recorder = Whoop4RawRecorder(
            journal: journal,
            now: { clock.date },
            timeZoneProvider: { TimeZone(secondsFromGMT: 0) ?? .gmt }
        )

        let strapId = "12121212-3434-5656-7878-9a9a9a9a9a9a"
        let cmdFromBytes = uuidBytes(Whoop4UUID.cmdFromStrap)
        let dataFromBytes = uuidBytes(Whoop4UUID.dataFromStrap)

        // 1. Session start note.
        recorder.prepareSession(note: "connected", strapId: strapId, knownServiceUUIDs: [Whoop4UUID.service])

        // 2. Command sent: hello request on channel 2.
        clock.advance(1)
        let helloRequest = Whoop4Command.getHelloHarvard(seq: 1)
        recorder.recordSent(helloRequest, characteristicUUID: Whoop4UUID.cmdToStrap, strapId: strapId)

        // 3. Reply to command 35 with a made-up key/signature in frame bytes 33..<87.
        clock.advance(1)
        let fakeSecretBytes: [UInt8] = (0..<54).map { UInt8(0x80 + (($0 * 3 + 1) % 0x70)) }
        let fakeSecret = Data(fakeSecretBytes)
        precondition(fakeSecretBytes.allSatisfy { $0 != 0 }, "synthetic key must be non-zero to prove masking")
        var helloPayload = Data()
        for index in 0..<133 {
            if (26..<80).contains(index) {
                helloPayload.append(fakeSecretBytes[index - 26])
            } else {
                helloPayload.append(UInt8((index * 5 + 17) % 251 + 1))
            }
        }
        let helloFrame = Whoop4Frame.encode(packetType: 0x24, seq: 0x12, cmd: 35, payload: helloPayload)
        precondition(helloFrame.count == 144)
        recorder.recordReceived(
            characteristicUUID: Whoop4UUID.cmdFromStrap,
            uuidBytes: cmdFromBytes,
            data: helloFrame,
            strapId: strapId
        )

        // 4. Realistic v24 historical record (0x2F), HR = 72 bpm, known timestamp, plausible R-R.
        clock.advance(1)
        let heartRate = 72
        let histUnix: UInt32 = 1_798_372_800
        let histPhoneMs = Int64((clock.date.timeIntervalSince1970 * 1000).rounded())
        var inner = [UInt8](repeating: 0, count: 80)
        inner[0] = 0x2F // packet type HISTORICAL_DATA
        inner[1] = 24   // layout v24
        inner[2] = 0x00 // cmd
        func writeU16(_ value: UInt16, frameOffset: Int) {
            inner[frameOffset - 4] = UInt8(value & 0xFF)
            inner[frameOffset - 3] = UInt8((value >> 8) & 0xFF)
        }
        func writeU32(_ value: UInt32, frameOffset: Int) {
            inner[frameOffset - 4] = UInt8(value & 0xFF)
            inner[frameOffset - 3] = UInt8((value >> 8) & 0xFF)
            inner[frameOffset - 2] = UInt8((value >> 16) & 0xFF)
            inner[frameOffset - 1] = UInt8((value >> 24) & 0xFF)
        }
        func writeF32(_ value: Float, frameOffset: Int) {
            writeU32(value.bitPattern, frameOffset: frameOffset)
        }
        writeU32(histUnix, frameOffset: 11)
        inner[21 - 4] = UInt8(heartRate) // HR @ frame[21]
        inner[22 - 4] = 2                // rrCount @ frame[22]
        writeU16(830, frameOffset: 23)   // R-R 830 ms (60000 / 833 ≈ 72 bpm)
        writeU16(836, frameOffset: 25)   // R-R 836 ms
        writeF32(0.6, frameOffset: 40)   // gravity ~1 g
        writeF32(0.8, frameOffset: 44)
        writeF32(0.0, frameOffset: 48)
        inner[55 - 4] = 1                // skin contact
        writeU16(9_800, frameOffset: 68) // spo2RawRed
        writeU16(10_000, frameOffset: 70) // spo2RawIr
        writeU16(3_345, frameOffset: 72) // skinTempRaw
        writeU16(1_440, frameOffset: 80) // respirationRaw
        let histFrame = Whoop4Frame.encode(
            packetType: inner[0], seq: inner[1], cmd: inner[2], payload: Data(inner.dropFirst(3))
        )
        recorder.recordReceived(
            characteristicUUID: Whoop4UUID.dataFromStrap,
            uuidBytes: dataFromBytes,
            data: histFrame,
            strapId: strapId
        )

        // 5. One made-up heavy packet (type 43) so the stream lane can prove deletion after 204.
        clock.advance(1)
        let streamPayload = Data((0..<1_917).map { UInt8(($0 * 7 + 3) % 251) })
        let streamFrame = Whoop4Frame.encode(packetType: 43, seq: 5, cmd: 1, payload: streamPayload)
        recorder.recordReceived(
            characteristicUUID: Whoop4UUID.dataFromStrap,
            uuidBytes: dataFromBytes,
            data: streamFrame,
            strapId: strapId
        )

        // 6. Session close note.
        clock.advance(1)
        recorder.endSession(reason: "e2e", strapId: strapId)

        try journal.sync(.strap)
        try journal.sync(.stream)
        journal.closeFiles(all: true)
        let ready = journal.readyFiles()
        let strapFiles = ready.filter { $0.lane == .strap }
        let streamFiles = ready.filter { $0.lane == .stream }
        guard strapFiles.count == 1, streamFiles.count == 1 else {
            throw E2EFailure("expected one strap file and one stream file, got \(ready.map(\.url.lastPathComponent))")
        }
        let strapFile = strapFiles[0]
        let streamFile = streamFiles[0]
        guard strapFile.records == 5, streamFile.records == 1 else {
            throw E2EFailure("unexpected record counts: strap=\(strapFile.records), stream=\(streamFile.records)")
        }

        // Upload through the real client and the real sync engine.
        let loginClient = RawServerClient(baseURL: baseURL)
        let session = try await loginClient.login(email: email, password: password)
        guard session.email == email, !session.token.isEmpty else {
            throw E2EFailure("login answer did not match the test account")
        }
        let server = RawServerClient(baseURL: baseURL, token: session.token)
        let engine = RawSyncEngine(journal: journal)

        for file in [strapFile, streamFile] {
            let content = try Data(contentsOf: file.url)
            let result = await engine.upload(file: file, content: content) { file, data in
                try await server.uploadRaw(file, content: data)
            }
            guard result == .sent else {
                throw E2EFailure("upload of \(file.url.lastPathComponent) failed: \(result)")
            }
        }

        // After 204: nothing stays in ready. The stream file is deleted; the strap file is kept under sent.
        guard journal.readyFiles().isEmpty else {
            throw E2EFailure("ready queue still has files after 204")
        }
        let manager = FileManager.default
        guard !manager.fileExists(atPath: strapFile.url.path) else {
            throw E2EFailure("strap file is still in ready after 204")
        }
        let sentFolder = journalRoot.appendingPathComponent("local/sent")
        let sentStrap = sentFolder.appendingPathComponent(strapFile.url.lastPathComponent)
        guard manager.fileExists(atPath: sentStrap.path) else {
            throw E2EFailure("strap file was not kept under local/sent after 204")
        }
        guard !manager.fileExists(atPath: streamFile.url.path) else {
            throw E2EFailure("stream file is still in ready after 204")
        }
        let sentStream = sentFolder.appendingPathComponent(streamFile.url.lastPathComponent)
        guard !manager.fileExists(atPath: sentStream.path) else {
            throw E2EFailure("stream file should be deleted after 204, not kept under local/sent")
        }

        // GET /v1/raw/summary must reflect both files.
        let summary = try await server.rawSummary()
        guard let strapSummary = summary.first(where: { $0.lane == "strap" }),
              let streamSummary = summary.first(where: { $0.lane == "stream" })
        else {
            throw E2EFailure("summary is missing a lane: \(summary)")
        }
        guard strapSummary.files == 1, strapSummary.records == strapFile.records,
              strapSummary.bytes == strapFile.size,
              strapSummary.startedMs == strapFile.startedMs, strapSummary.endedMs == strapFile.endedMs
        else {
            throw E2EFailure("strap summary does not match the uploaded file: \(strapSummary)")
        }
        guard streamSummary.files == 1, streamSummary.records == streamFile.records,
              streamSummary.bytes == streamFile.size,
              streamSummary.startedMs == streamFile.startedMs, streamSummary.endedMs == streamFile.endedMs
        else {
            throw E2EFailure("stream summary does not match the uploaded file: \(streamSummary)")
        }

        let report: [String: Any] = [
            "email": session.email,
            "heart_rate": heartRate,
            "hist_unix": Int(histUnix),
            "hist_phone_ms": histPhoneMs,
            "fake_secret_hex": hex(fakeSecret),
            "strap_filename": strapFile.url.lastPathComponent,
            "strap_sha256": strapFile.sha256,
            "strap_records": strapFile.records,
            "strap_bytes": strapFile.size,
            "strap_kept_under_sent": true,
            "stream_filename": streamFile.url.lastPathComponent,
            "stream_sha256": streamFile.sha256,
            "stream_records": streamFile.records,
            "stream_bytes": streamFile.size,
            "stream_deleted": true,
            "summary": [
                [
                    "lane": strapSummary.lane, "files": strapSummary.files, "bytes": strapSummary.bytes,
                    "records": strapSummary.records, "started_ms": strapSummary.startedMs,
                    "ended_ms": strapSummary.endedMs,
                ],
                [
                    "lane": streamSummary.lane, "files": streamSummary.files, "bytes": streamSummary.bytes,
                    "records": streamSummary.records, "started_ms": streamSummary.startedMs,
                    "ended_ms": streamSummary.endedMs,
                ],
            ],
        ]
        let reportData = try JSONSerialization.data(withJSONObject: report, options: [.prettyPrinted, .sortedKeys])
        try reportData.write(to: reportURL, options: .atomic)

        print("raw-e2e: generated \(strapFile.url.lastPathComponent) (\(strapFile.records) records)")
        print("raw-e2e: generated \(streamFile.url.lastPathComponent) (\(streamFile.records) record)")
        print("raw-e2e: login ok for \(session.email)")
        print("raw-e2e: PUT strap -> 204, ready queue empty, file moved to local/sent")
        print("raw-e2e: PUT stream -> 204, file deleted from ready")
        print("raw-e2e: GET /v1/raw/summary strap files=\(strapSummary.files) records=\(strapSummary.records) bytes=\(strapSummary.bytes)")
        print("raw-e2e: GET /v1/raw/summary stream files=\(streamSummary.files) records=\(streamSummary.records) bytes=\(streamSummary.bytes)")
    }
}
