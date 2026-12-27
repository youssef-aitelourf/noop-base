import Foundation

/// Pure WHOOP 4.0 raw-capture coordinator for Vigie (noop-logger).
///
/// Enforces the WHOOP 4.0-only filter, emits the `connected` / `restored` / `link-closed` session
/// notes that `read_raw.py` needs to rebuild packets, resets `Whoop4RawTap` on every session
/// boundary, records received/read/sent BLE bytes into `RawJournal`, flushes the `strap` lane
/// before a historical ack, and drives the `updateFullSignal` (R10/R11) state machine.
@MainActor
public final class Whoop4RawRecorder {
    public enum FullSignalAction: Equatable, Sendable {
        case none
        case start
        case stop
    }

    /// Without any heavy packet for this long, full signal is asked for again (matches Noop 1).
    public static let fullSignalSilence: TimeInterval = 60

    public static let whoop4ServiceUUID = Whoop4UUID.service.lowercased()
    public static let whoop5ServiceUUID = "fd4b0001-cce1-4033-93ce-002d5875f58a"
    public static let cmdWriteUUID = Whoop4UUID.cmdToStrap.lowercased()
    public static let notifyingUUIDs: Set<String> = [
        Whoop4UUID.cmdFromStrap.lowercased(),
        Whoop4UUID.eventsFromStrap.lowercased(),
        Whoop4UUID.dataFromStrap.lowercased(),
    ]
    public static let standardHRUUID = Whoop4UUID.standardHRMeasurement.lowercased()
    public static let batteryLevelUUID = "2a19"

    public let journal: RawJournal
    private let now: @Sendable () -> Date
    private let timeZoneProvider: @Sendable () -> TimeZone
    private var tap = Whoop4RawTap()

    /// True ONLY while a confirmed WHOOP 4.0 session is open.
    public private(set) var isSessionActive = false
    /// Pending session note (`connected` or `restored`) awaiting GATT service confirmation.
    private var pendingSession: (note: String, strapId: String)?
    /// Standard packets (`2A37`, `2A19`, DIS) buffered while `pendingSession` awaits WHOOP 4.0 confirmation.
    /// Flushed immediately on WHOOP 4.0 confirmation; discarded on rejection so non-4.0 devices write nothing.
    private var pendingReceived: [(normalizedUUID: String, uuidBytes: [UInt8], data: Data)] = []
    private static let maxPendingReceived = 64
    /// Peripheral identifier of the active WHOOP 4.0 session.
    private var activeStrapId: String?

    /// Full-signal (R10/R11 optical + 100 Hz motion) tracking, matching Noop 1.
    public private(set) var fullSignalAsked = false
    public private(set) var lastFullSignalAt: Date?

    /// Notified whenever a raw record is appended from the strap.
    public var onRawReceived: ((RawLane) -> Void)?

    public init(
        journal: RawJournal,
        now: @escaping @Sendable () -> Date = { Date() },
        timeZoneProvider: @escaping @Sendable () -> TimeZone = { .current }
    ) {
        self.journal = journal
        self.now = now
        self.timeZoneProvider = timeZoneProvider
    }

    // MARK: - Session lifecycle

    /// Called on `didConnect` (`"connected"`) or `willRestoreState` when already connected (`"restored"`).
    ///
    /// If `knownServiceUUIDs` already confirms WHOOP 4.0 (e.g. cached services on state restoration),
    /// the session starts immediately. If it confirms WHOOP 5/MG or another non-4.0 device, nothing
    /// is recorded. Otherwise the note stays pending until `confirmServices` runs in
    /// `didDiscoverServices` (or until a WHOOP 4.0 proprietary notification arrives first).
    public func prepareSession(note: String, strapId: String, knownServiceUUIDs: [String]?) {
        if isSessionActive {
            endSession(reason: "reconnected")
        }
        pendingSession = nil
        pendingReceived.removeAll()

        if let knownServiceUUIDs, !knownServiceUUIDs.isEmpty {
            let normalized = Set(knownServiceUUIDs.map { $0.lowercased() })
            if normalized.contains(Self.whoop5ServiceUUID) {
                return
            }
            if normalized.contains(Self.whoop4ServiceUUID) {
                beginSession(note: note, strapId: strapId)
                return
            }
            // Partial cached services (e.g. only 180D/180F during CoreBluetooth state restoration):
            // keep the session pending until `confirmServices` runs or a 61080003/4/5 packet arrives.
        }

        pendingSession = (note: note, strapId: strapId)
    }

    /// Called from `didDiscoverServices`. Confirms whether the connected peripheral is a WHOOP 4.0
    /// (exposes `61080001-...` and NOT `fd4b0001-...`). Returns true iff a WHOOP 4.0 session is now active.
    @discardableResult
    public func confirmServices(_ serviceUUIDs: [String], strapId: String) -> Bool {
        let normalized = Set(serviceUUIDs.map { $0.lowercased() })
        let isWhoop4 = normalized.contains(Self.whoop4ServiceUUID)
            && !normalized.contains(Self.whoop5ServiceUUID)

        guard isWhoop4 else {
            if pendingSession?.strapId == strapId {
                pendingSession = nil
                pendingReceived.removeAll()
            }
            if isSessionActive, activeStrapId == strapId {
                endSession(reason: "non-whoop4", strapId: strapId)
            }
            return false
        }

        if let pending = pendingSession, pending.strapId == strapId {
            pendingSession = nil
            beginSession(note: pending.note, strapId: strapId)
        } else if !isSessionActive || activeStrapId != strapId {
            if isSessionActive {
                endSession(reason: "reconnected")
            }
            beginSession(note: "connected", strapId: strapId)
        }
        return true
    }

    /// Closes the active WHOOP 4.0 session and emits `link-closed` exactly once.
    /// No-op for non-WHOOP 4.0 devices or already-closed sessions.
    public func endSession(reason: String, strapId: String? = nil) {
        if let strapId, pendingSession?.strapId == strapId {
            pendingSession = nil
            pendingReceived.removeAll()
        } else if strapId == nil {
            pendingSession = nil
            pendingReceived.removeAll()
        }

        guard isSessionActive else { return }
        if let strapId, let activeStrapId, strapId != activeStrapId {
            return
        }

        isSessionActive = false
        activeStrapId = nil
        fullSignalAsked = false
        lastFullSignalAt = nil
        tap.reset()
        journal.note("link-closed", ["reason": reason])
    }

    private func beginSession(note: String, strapId: String) {
        tap.reset()
        fullSignalAsked = false
        lastFullSignalAt = nil
        isSessionActive = true
        activeStrapId = strapId
        let tz = timeZoneProvider()
        journal.note(note, [
            "strap": strapId,
            "timeZone": tz.identifier,
            "secondsFromUTC": String(tz.secondsFromGMT(for: now())),
        ])
        if !pendingReceived.isEmpty {
            let buffered = pendingReceived
            pendingReceived.removeAll()
            for item in buffered {
                appendReceived(normalized: item.normalizedUUID, uuidBytes: item.uuidBytes, data: item.data)
            }
        }
    }

    // MARK: - BLE traffic

    /// Keeps raw bytes received on a WHOOP 4.0 characteristic before any decoding runs.
    /// Non-WHOOP 4.0 devices and WHOOP 5/MG (`fd4b...`) characteristics are ignored completely.
    public func recordReceived(
        characteristicUUID: String,
        uuidBytes: [UInt8],
        data: Data,
        strapId: String
    ) {
        let normalized = characteristicUUID.lowercased()
        // Never record WHOOP 5/MG puffin characteristics under any circumstance.
        guard !normalized.hasPrefix("fd4b") else { return }

        // On iOS state restoration, notifications can arrive before `didDiscoverServices` finishes.
        // Proprietary 61080003/4/5 UUIDs belong exclusively to WHOOP 4.0, so they confirm the session
        // immediately. Standard characteristics (2A37/2A19/DIS) are buffered in memory until WHOOP 4.0
        // is confirmed, and discarded if the device turns out not to be a WHOOP 4.0.
        if !isSessionActive, let pending = pendingSession, pending.strapId == strapId {
            if Self.notifyingUUIDs.contains(normalized) {
                pendingSession = nil
                beginSession(note: pending.note, strapId: strapId)
            } else {
                if pendingReceived.count < Self.maxPendingReceived {
                    pendingReceived.append((normalizedUUID: normalized, uuidBytes: uuidBytes, data: data))
                }
                return
            }
        }

        guard isSessionActive, activeStrapId == strapId else { return }
        appendReceived(normalized: normalized, uuidBytes: uuidBytes, data: data)
    }

    private func appendReceived(normalized: String, uuidBytes: [UInt8], data: Data) {
        let channel = Self.channel(ofUUIDBytes: uuidBytes)
        let tapped = tap.tap(channel: channel, data)
        let isAnswer = normalized != Self.standardHRUUID
            && normalized != Self.batteryLevelUUID
            && !Self.notifyingUUIDs.contains(normalized)
        journal.append(
            isAnswer ? .read : tapped.kind,
            channel: channel,
            lane: tapped.lane,
            payload: tapped.payload
        )
        if tapped.lane == .stream {
            lastFullSignalAt = now()
        }
        onRawReceived?(tapped.lane)
    }

    /// Records an outbound WHOOP 4.0 command right before `writeValue` on `61080002`.
    public func recordSent(_ data: Data, characteristicUUID: String, strapId: String) {
        guard characteristicUUID.lowercased() == Self.cmdWriteUUID else { return }
        guard isSessionActive, activeStrapId == strapId else { return }
        journal.append(.sent, channel: 2, payload: data)
    }

    // MARK: - Durable history sync

    /// Flushes the `strap` lane to disk before acknowledging a `HISTORY_END` chunk.
    /// Returns `false` if disk sync fails so `Backfiller` sets `persistStalled = true` and holds the ack.
    public func syncStrapLane() -> Bool {
        do {
            try journal.sync(.strap)
            return true
        } catch {
            return false
        }
    }

    // MARK: - Full signal (optical + 100 Hz motion)

    /// Mirrors Noop 1's `updateFullSignal`:
    /// - Returns `.none` unless a WHOOP 4.0 session is active and `canSendNow` is true
    ///   (connected, handshake finished, not backfilling).
    /// - When `wantsFullSignal` is true, asks to start if not yet asked OR if the heavy stream has
    ///   been silent for at least `fullSignalSilence` (60 s).
    /// - When `wantsFullSignal` is false, asks to stop only if previously asked.
    public func evaluateFullSignal(wantsFullSignal: Bool, canSendNow: Bool) -> FullSignalAction {
        guard isSessionActive, canSendNow else { return .none }
        if wantsFullSignal {
            let isFlowing = lastFullSignalAt.map { now().timeIntervalSince($0) < Self.fullSignalSilence } ?? false
            guard !fullSignalAsked || !isFlowing else { return .none }
            fullSignalAsked = true
            return .start
        } else if fullSignalAsked {
            fullSignalAsked = false
            return .stop
        }
        return .none
    }

    // MARK: - Helpers

    /// `6108000N` gives `N`; a 16-bit standard characteristic gives its 16-bit number (`0x2A37`, `0x2A19`, ...).
    /// Byte-identical to Noop 1's `Whoop4BLEManager.channel(of:)`.
    public static func channel(ofUUIDBytes bytes: [UInt8]) -> UInt16 {
        let last = bytes.count >= 4 ? 2 : 0
        guard bytes.count >= last + 2 else { return 0 }
        return UInt16(bytes[last]) << 8 | UInt16(bytes[last + 1])
    }
}
