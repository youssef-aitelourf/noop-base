import Foundation

// MARK: - WHOOP 4.0 (Harvard / 41.17.6.0) BLE GATT UUIDs

public enum Whoop4UUID {
    public static let service = "61080001-8d6d-82b8-614a-1c8cb0f8dcc6"
    public static let cmdToStrap = "61080002-8d6d-82b8-614a-1c8cb0f8dcc6"
    public static let cmdFromStrap = "61080003-8d6d-82b8-614a-1c8cb0f8dcc6"
    public static let eventsFromStrap = "61080004-8d6d-82b8-614a-1c8cb0f8dcc6"
    public static let dataFromStrap = "61080005-8d6d-82b8-614a-1c8cb0f8dcc6"
    public static let standardHRService = "180D"
    public static let standardHRMeasurement = "2A37"
}

// MARK: - Checksums (CRC-8 & IEEE 802.3 CRC-32)

public enum Whoop4CRC {
    /// Standard SMBus CRC-8 (poly `0x07`, init `0x00`, MSB-first, no final XOR),
    /// computed over the 2 little-endian length bytes `[lenLo, lenHi]`.
    public static func crc8(_ bytes: [UInt8]) -> UInt8 {
        var crc: UInt8 = 0x00
        for byte in bytes {
            crc ^= byte
            for _ in 0..<8 {
                if (crc & 0x80) != 0 {
                    crc = (crc << 1) ^ 0x07
                } else {
                    crc <<= 1
                }
            }
        }
        return crc
    }

    /// Standard zlib / IEEE 802.3 reflected CRC-32 (poly `0xEDB88320`, init `0xFFFFFFFF`,
    /// final XOR `0xFFFFFFFF`), computed over `frame[4..<length]`.
    public static func crc32(_ bytes: Data) -> UInt32 {
        var crc: UInt32 = 0xFFFF_FFFF
        for byte in bytes {
            crc ^= UInt32(byte)
            for _ in 0..<8 {
                if (crc & 1) != 0 {
                    crc = (crc >> 1) ^ 0xEDB8_8320
                } else {
                    crc >>= 1
                }
            }
        }
        return crc ^ 0xFFFF_FFFF
    }
}

// MARK: - WHOOP 4.0 Wire Frame Envelope

/// Wire frame layout:
/// - `[0]`           = `0xAA` (SOF)
/// - `[1..2]`        = `length` (`UInt16` LE) = `inner.count + 4` (minimum 7)
/// - `[3]`           = `crc8([lenLo, lenHi])`
/// - `[4..<length]`  = `inner` (`[packetType, seq, cmd, payload...]`)
/// - `[length..<length+4]` = `crc32(inner)` (`UInt32` LE)
/// Total frame byte length = `length + 4`.
public struct Whoop4Frame: Sendable, Equatable {
    public static let sof: UInt8 = 0xAA
    public static let minLengthField: Int = 7
    public static let maxLengthField: Int = 4_096

    public let packetType: UInt8
    public let seq: UInt8
    public let cmd: UInt8
    public let payload: Data
    public let rawFrame: Data

    public init(
        packetType: UInt8,
        seq: UInt8,
        cmd: UInt8,
        payload: Data,
        rawFrame: Data
    ) {
        self.packetType = packetType
        self.seq = seq
        self.cmd = cmd
        self.payload = payload
        self.rawFrame = rawFrame
    }

    public var count: Int {
        rawFrame.count
    }

    public subscript(index: Int) -> UInt8 {
        rawFrame[rawFrame.startIndex + index]
    }

    public static func crc8(_ bytes: [UInt8]) -> UInt8 {
        Whoop4CRC.crc8(bytes)
    }

    public static func crc32(_ bytes: Data) -> UInt32 {
        Whoop4CRC.crc32(bytes)
    }

    public static func encode(
        packetType: UInt8,
        seq: UInt8,
        cmd: UInt8,
        payload: Data = Data()
    ) -> Data {
        var inner = Data(capacity: 3 + payload.count)
        inner.append(packetType)
        inner.append(seq)
        inner.append(cmd)
        inner.append(payload)

        let lengthValue = UInt16(clamping: inner.count + 4)
        let lenLo = UInt8(lengthValue & 0xFF)
        let lenHi = UInt8((lengthValue >> 8) & 0xFF)
        let headerCrc = crc8([lenLo, lenHi])
        let bodyCrc = crc32(inner)

        var frame = Data(capacity: Int(lengthValue) + 4)
        frame.append(sof)
        frame.append(lenLo)
        frame.append(lenHi)
        frame.append(headerCrc)
        frame.append(inner)
        frame.append(UInt8(bodyCrc & 0xFF))
        frame.append(UInt8((bodyCrc >> 8) & 0xFF))
        frame.append(UInt8((bodyCrc >> 16) & 0xFF))
        frame.append(UInt8((bodyCrc >> 24) & 0xFF))
        return frame
    }

    public static func validateAndParse(_ raw: Data) -> Whoop4Frame? {
        guard raw.count >= minLengthField + 4 else { return nil }
        let base = raw.startIndex
        guard raw[base] == sof else { return nil }

        let lenLo = raw[base + 1]
        let lenHi = raw[base + 2]
        let length = Int(lenLo) | (Int(lenHi) << 8)
        guard length >= minLengthField,
              length <= maxLengthField,
              length + 4 <= raw.count else {
            return nil
        }

        let expectedCrc8 = crc8([lenLo, lenHi])
        guard raw[base + 3] == expectedCrc8 else { return nil }

        let inner = Data(raw[(base + 4)..<(base + length)])
        guard inner.count >= 3 else { return nil }

        let expectedCrc32 = crc32(inner)
        let c0 = UInt32(raw[base + length])
        let c1 = UInt32(raw[base + length + 1]) << 8
        let c2 = UInt32(raw[base + length + 2]) << 16
        let c3 = UInt32(raw[base + length + 3]) << 24
        let actualCrc32 = c0 | c1 | c2 | c3
        guard actualCrc32 == expectedCrc32 else { return nil }

        let cleanFrame = Data(raw[base..<(base + length + 4)])
        let packetType = inner[inner.startIndex]
        let seq = inner[inner.startIndex + 1]
        let cmd = inner[inner.startIndex + 2]
        let payload = inner.count > 3
            ? Data(inner[(inner.startIndex + 3)..<inner.endIndex])
            : Data()

        return Whoop4Frame(
            packetType: packetType,
            seq: seq,
            cmd: cmd,
            payload: payload,
            rawFrame: cleanFrame
        )
    }
}

// MARK: - Streaming BLE MTU Frame Reassembler

public struct Whoop4FrameReassembler: Sendable {
    public static let maxBufferCapacity = 65_536

    private var buffer = Data()
    /// Bytes that belonged to no whole frame: something was damaged or lost on the way.
    public private(set) var skippedBytes = 0

    public init() {}

    public mutating func reset() {
        buffer.removeAll(keepingCapacity: false)
    }

    public mutating func append(_ chunk: Data) -> [Whoop4Frame] {
        guard !chunk.isEmpty else { return [] }
        buffer.append(chunk)

        if buffer.count > Self.maxBufferCapacity {
            let overflow = buffer.count - Self.maxBufferCapacity
            buffer.removeFirst(overflow)
            skippedBytes += overflow
        }

        var emitted: [Whoop4Frame] = []
        var cursor = buffer.startIndex
        let end = buffer.endIndex

        while cursor < end {
            // 1. Scan forward to next SOF (0xAA)
            guard let sofIndex = buffer[cursor..<end].firstIndex(of: Whoop4Frame.sof) else {
                skippedBytes += end - cursor
                cursor = end
                break
            }
            skippedBytes += sofIndex - cursor
            cursor = sofIndex

            // 2. Need at least 4 header bytes [0xAA, lenLo, lenHi, crc8]
            let remaining = end - cursor
            guard remaining >= 4 else {
                break
            }

            let lenLo = buffer[cursor + 1]
            let lenHi = buffer[cursor + 2]
            let length = Int(lenLo) | (Int(lenHi) << 8)
            let headerCrc = buffer[cursor + 3]

            // 3. Validate header length & CRC-8 BEFORE waiting for `length + 4` bytes.
            //    If invalid, advance past this 0xAA byte immediately to resync.
            if length < Whoop4Frame.minLengthField
                || length > Whoop4Frame.maxLengthField
                || Whoop4Frame.crc8([lenLo, lenHi]) != headerCrc {
                cursor += 1
                skippedBytes += 1
                continue
            }

            // 4. Wait until the full `length + 4` frame has arrived across BLE notifications
            let totalFrameSize = length + 4
            guard remaining >= totalFrameSize else {
                break
            }

            // 5. Validate full frame (including IEEE CRC-32)
            let candidate = Data(buffer[cursor..<(cursor + totalFrameSize)])
            if let frame = Whoop4Frame.validateAndParse(candidate) {
                emitted.append(frame)
                cursor += totalFrameSize
            } else {
                // Corrupted payload/CRC-32: advance 1 byte past SOF so any valid frame inside can resync
                cursor += 1
                skippedBytes += 1
            }
        }

        if cursor > buffer.startIndex {
            if cursor >= end {
                buffer.removeAll(keepingCapacity: true)
            } else {
                buffer = Data(buffer[cursor..<end])
            }
        }

        return emitted
    }
}

// MARK: - WHOOP 4.0 Outbound Commands (Characteristic 61080002)

public enum Whoop4Command {
    private static let commandPacketType: UInt8 = 0x23

    public static func toggleRealtimeHR(enabled: Bool, seq: UInt8) -> Data {
        Whoop4Frame.encode(
            packetType: commandPacketType,
            seq: seq,
            cmd: 3,
            payload: Data([enabled ? 0x01 : 0x00])
        )
    }

    public static func getBatteryLevel(seq: UInt8) -> Data {
        Whoop4Frame.encode(
            packetType: commandPacketType,
            seq: seq,
            cmd: 26
        )
    }

    /// The two clock forms WHOOP 4.0 firmwares accept: seconds then four zero bytes, or five on 41.17.x.
    /// Each firmware ignores the other form, so both are sent with the same second.
    public static func setClock(unix: UInt32, legacy: Bool, seq: UInt8) -> Data {
        var payload = Data((0..<4).map { UInt8(truncatingIfNeeded: unix >> (8 * UInt32($0))) })
        payload.append(Data(repeating: 0x00, count: legacy ? 5 : 4))
        return Whoop4Frame.encode(packetType: commandPacketType, seq: seq, cmd: 10, payload: payload)
    }

    public static func getHelloHarvard(seq: UInt8) -> Data {
        Whoop4Frame.encode(
            packetType: commandPacketType,
            seq: seq,
            cmd: 35
        )
    }

    public static func stopRawR10R11(seq: UInt8) -> Data {
        Whoop4Frame.encode(
            packetType: commandPacketType,
            seq: seq,
            cmd: 63,
            payload: Data([0x00])
        )
    }

    /// The optical signal and the movement at 100 Hz. Turning it on is `stopRawR10R11` with a one.
    public static func startRawR10R11(seq: UInt8) -> Data {
        Whoop4Frame.encode(packetType: commandPacketType, seq: seq, cmd: 63, payload: Data([0x01]))
    }

    /// Commands that only read: versions, stored range, position, battery details.
    public static let readOnlyCommands: [UInt8] = [7, 34, 84, 98]

    public static func readOnly(_ command: UInt8, seq: UInt8) -> Data? {
        guard readOnlyCommands.contains(command) else { return nil }
        return Whoop4Frame.encode(packetType: commandPacketType, seq: seq, cmd: command, payload: Data([0x00]))
    }

    public static func getDataRange(seq: UInt8) -> Data {
        Whoop4Frame.encode(
            packetType: commandPacketType,
            seq: seq,
            cmd: 34
        )
    }

    public static func sendHistoricalData(seq: UInt8) -> Data {
        Whoop4Frame.encode(
            packetType: commandPacketType,
            seq: seq,
            cmd: 22,
            payload: Data([0x00])
        )
    }

    /// Acknowledges a committed historical chunk back to the strap.
    /// Preserves the exact 8-byte `ackBlock8` captured from `HISTORY_END` (`frame[17..<25]`).
    public static func historicalDataResult(ackBlock8: Data, seq: UInt8) -> Data {
        var payload = Data(capacity: 9)
        payload.append(0x01)
        if ackBlock8.count == 8 {
            payload.append(ackBlock8)
        } else if ackBlock8.count > 8 {
            payload.append(ackBlock8.prefix(8))
        } else {
            payload.append(ackBlock8)
            payload.append(Data(repeating: 0x00, count: 8 - ackBlock8.count))
        }
        return Whoop4Frame.encode(
            packetType: commandPacketType,
            seq: seq,
            cmd: 23,
            payload: payload
        )
    }

    public static func abortHistoricalTransmits(seq: UInt8) -> Data {
        Whoop4Frame.encode(
            packetType: commandPacketType,
            seq: seq,
            cmd: 20
        )
    }
}

// MARK: - Decoded WHOOP 4.0 Packets

