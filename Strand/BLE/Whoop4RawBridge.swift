#if canImport(NoopRaw)
import CoreBluetooth
import Foundation
import NoopRaw

/// CoreBluetooth + UserDefaults adapter around `Whoop4RawRecorder` for `BLEManager`.
///
/// Compiled only into targets that link `NoopRaw` (`NOOPiOS`). `Strand` (macOS 13) compiles this
/// file as empty, so macOS builds remain unaffected.
@MainActor
final class Whoop4RawBridge {
    /// Persisted toggle matching Noop 1 (`RawDataSync.Keys.fullSignalOff`).
    /// Stored inverted so full signal defaults to ON until the user turns it off in Settings (A3).
    /// Deliberately separate from NOOP's `enableRawCapture` research setting.
    static let fullSignalOffDefaultsKey = "raw.fullSignalOff"

    let journal: RawJournal
    let recorder: Whoop4RawRecorder
    private let defaults: UserDefaults

    /// Optional extra gate (used by A3's `RawDataSync` for free disk space + connected account).
    var canRecordFullSignal: () -> Bool = { true }

    /// Persisted preference for recording the WHOOP 4.0 optical + 100 Hz motion signal.
    var recordsFullSignal: Bool {
        get { !defaults.bool(forKey: Self.fullSignalOffDefaultsKey) }
        set { defaults.set(!newValue, forKey: Self.fullSignalOffDefaultsKey) }
    }

    /// True while a WHOOP 4.0 session is active and full signal is wanted.
    var wantsFullSignalNow: Bool {
        recorder.isSessionActive && recordsFullSignal && canRecordFullSignal()
    }

    var onRawReceived: ((RawLane) -> Void)? {
        get { recorder.onRawReceived }
        set { recorder.onRawReceived = newValue }
    }

    init(
        rootURL: URL = Whoop4RawBridge.defaultRootURL(),
        defaults: UserDefaults = .standard
    ) {
        self.defaults = defaults
        let journal = RawJournal(root: rootURL)
        self.journal = journal
        self.recorder = Whoop4RawRecorder(journal: journal)
    }

    /// Resilient storage location beside NOOP's database (`<AppSupport>/OpenWhoop/raw`).
    /// Falls back to temporary storage if Application Support cannot be resolved, so init never fails.
    nonisolated static func defaultRootURL(fileManager: FileManager = .default) -> URL {
        if let appSupport = try? fileManager.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        ) {
            return appSupport
                .appendingPathComponent("OpenWhoop", isDirectory: true)
                .appendingPathComponent("raw", isDirectory: true)
        }
        return fileManager.temporaryDirectory
            .appendingPathComponent("OpenWhoop", isDirectory: true)
            .appendingPathComponent("raw", isDirectory: true)
    }

    func prepareSession(note: String, peripheral: CBPeripheral) {
        let services = peripheral.services?.map(\.uuid.uuidString)
        recorder.prepareSession(
            note: note,
            strapId: peripheral.identifier.uuidString,
            knownServiceUUIDs: services
        )
    }

    @discardableResult
    func confirmServices(on peripheral: CBPeripheral) -> Bool {
        let services = peripheral.services?.map(\.uuid.uuidString) ?? []
        return recorder.confirmServices(services, strapId: peripheral.identifier.uuidString)
    }

    func endSession(reason: String, peripheral: CBPeripheral? = nil) {
        recorder.endSession(reason: reason, strapId: peripheral?.identifier.uuidString)
    }

    func recordReceived(characteristic: CBCharacteristic, data: Data, peripheral: CBPeripheral) {
        recorder.recordReceived(
            characteristicUUID: characteristic.uuid.uuidString,
            uuidBytes: [UInt8](characteristic.uuid.data),
            data: data,
            strapId: peripheral.identifier.uuidString
        )
    }

    func recordSent(_ data: Data, characteristic: CBCharacteristic, peripheral: CBPeripheral) {
        recorder.recordSent(
            data,
            characteristicUUID: characteristic.uuid.uuidString,
            strapId: peripheral.identifier.uuidString
        )
    }

    func syncStrapLane() -> Bool {
        recorder.syncStrapLane()
    }

    func evaluateFullSignal(canSendNow: Bool) -> Whoop4RawRecorder.FullSignalAction {
        recorder.evaluateFullSignal(
            wantsFullSignal: recordsFullSignal && canRecordFullSignal(),
            canSendNow: canSendNow
        )
    }
}
#endif
