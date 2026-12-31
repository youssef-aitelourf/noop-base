import Foundation

/// Reassembles validated WHOOP 4.0 frames from `.nraw` `strap` records (`kind == .received`),
/// keeping one `Whoop4FrameReassembler` per Bluetooth channel so interleaved characteristics
/// never corrupt each other.
public enum RawStrapFrames {
    /// Extract all valid WHOOP 4.0 frames from a packed `.nraw` file, in record sequence order.
    public static func frames(inPacked file: Data) -> [Whoop4Frame] {
        let records = RawAppFiles.records(inPacked: file)
        return frames(in: records)
    }

    /// Extract all valid WHOOP 4.0 frames from raw records, keeping separate reassembly state
    /// per BLE channel.
    public static func frames(in records: [RawRecord]) -> [Whoop4Frame] {
        let sorted = records.sorted { lhs, rhs in
            if lhs.sequence != rhs.sequence { return lhs.sequence < rhs.sequence }
            return lhs.phoneMs < rhs.phoneMs
        }
        var reassemblers: [UInt16: Whoop4FrameReassembler] = [:]
        var emitted: [Whoop4Frame] = []
        for record in sorted where record.kind == .received {
            var reassembler = reassemblers[record.channel] ?? Whoop4FrameReassembler()
            let found = reassembler.append(record.payload)
            reassemblers[record.channel] = reassembler
            if !found.isEmpty {
                emitted.append(contentsOf: found)
            }
        }
        return emitted
    }
}
