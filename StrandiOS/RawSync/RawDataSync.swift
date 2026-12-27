#if os(iOS)
import CryptoKit
import Foundation
import Network
import NoopRaw
import UIKit
import UserNotifications

/// Sends the raw `.nraw` files to the owner's Noop server and says on screen how far it is.
///
/// While the strap is connected its notifications keep the app awake, so this also runs in the
/// background. A file leaves the iPhone only after the server answered `204`. A `401` keeps every
/// file and asks for the password again; a network error or `5xx` keeps them for a later try.
@MainActor
final class RawDataSync: ObservableObject {
    static let shared = RawDataSync()
    static let serverAddressKey = "raw.serverAddress"

    struct Waiting: Equatable {
        var files = 0
        var bytes = 0
    }

    /// Heart rate, memory of the strap.
    @Published private(set) var waitingLight = Waiting()
    /// Optical signal and movement, plus the daily app copy: both wait for Wi-Fi.
    @Published private(set) var waitingHeavy = Waiting()
    @Published private(set) var refusedFiles = 0
    @Published private(set) var isSending = false
    @Published private(set) var lastSentAt: Date?
    @Published private(set) var lastReceivedAt: Date?
    @Published private(set) var lastHeavyAt: Date?
    @Published private(set) var lastError: String?
    @Published private(set) var hasRoom = true
    @Published private(set) var isOnCheapNetwork = true
    @Published private(set) var session: RawServerAccount?
    @Published private(set) var serverSummary: [RawServerSummary]?
    @Published private(set) var isRefreshingSummary = false
    @Published private(set) var summaryError: String?

    /// The heavy streams (signal complet and app copy) may use mobile data too.
    @Published var sendsHeavyOnMobile: Bool {
        didSet {
            UserDefaults.standard.set(sendsHeavyOnMobile, forKey: Keys.heavyOnMobile)
            Task { [weak self] in await self?.tick() }
        }
    }

    var isConnected: Bool { session != nil }
    var sessionExpired: Bool { session?.expired ?? false }

    /// Without an account nothing leaves the iPhone: the full signal would only fill it.
    var canRecordFullSignal: Bool { hasRoom && isConnected }

    /// The server address given at build time, empty unless set with `NOOP_DEFAULT_SERVER_URL`.
    static var defaultServerAddress: String {
        guard let raw = Bundle.main.object(forInfoDictionaryKey: "NOOPDefaultServerURL") as? String else {
            return ""
        }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !trimmed.hasPrefix("$(") else { return "" }
        return trimmed
    }

    private let sessionStore: RawSessionStore
    private let folder: URL
    private let monitor = NWPathMonitor()
    private(set) var journal: RawJournal?
    private var checkpoint: () async -> Bool = { false }
    private var onFullSignalChanged: () -> Void = {}
    private var hasNetwork = true
    private var lastTickAt = Date.distantPast
    private var lastReminderAt = Date.distantPast
    private var loop: Task<Void, Never>?

    private enum Keys {
        static let heavyOnMobile = "raw.heavyOnMobile"
        static let lastSent = "raw.lastSentAt"
        static let lastCopy = "raw.lastAppCopyAt."
        static let reminder = "noop.raw.silence"
    }

    private static let interval: TimeInterval = 60
    private static let copyInterval: TimeInterval = 24 * 3600
    private static let silence: TimeInterval = 24 * 3600
    private static let minFreeBytes: Int64 = 3 * 1_073_741_824

    private init() {
        let store = RawSessionStore()
        sessionStore = store
        session = store.load()
        folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory())
        sendsHeavyOnMobile = UserDefaults.standard.bool(forKey: Keys.heavyOnMobile)
        lastSentAt = UserDefaults.standard.object(forKey: Keys.lastSent) as? Date
    }

    // MARK: Wiring

    /// Connects the service to the `BLEManager`'s shared `.nraw` journal and full-signal gate.
    func attach(ble: BLEManager, checkpoint: @escaping () async -> Bool) {
        guard journal == nil else { return }
        journal = ble.rawJournal
        self.checkpoint = checkpoint
        ble.onRawReceived = { [weak self] lane in self?.received(lane) }
        ble.canRecordFullSignal = { [weak self] in self?.canRecordFullSignal ?? false }
        onFullSignalChanged = { [weak ble] in ble?.updateFullSignal() }
        refresh()
    }

    func start() {
        guard loop == nil else { return }
        journal?.note("app-started", [
            "app": Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "",
            "system": UIDevice.current.systemVersion,
            "timeZone": TimeZone.current.identifier,
            "secondsFromUTC": String(TimeZone.current.secondsFromGMT()),
        ])
        monitor.pathUpdateHandler = { [weak self] path in
            let isUp = path.status == .satisfied
            let isCheap = isUp && !path.isExpensive && !path.isConstrained
            Task { @MainActor in self?.networkChanged(isUp: isUp, isCheap: isCheap) }
        }
        monitor.start(queue: DispatchQueue(label: "noop.raw.network", qos: .utility))
        if isConnected, !sessionExpired { armReminder() }
        loop = Task { [weak self] in
            while !Task.isCancelled {
                await self?.tick()
                try? await Task.sleep(for: .seconds(Self.interval))
            }
        }
    }

    // MARK: From the strap

    func received(_ lane: RawLane) {
        let now = Date()
        // The screen does not need more than one change a second.
        if now.timeIntervalSince(lastReceivedAt ?? .distantPast) > 1 { lastReceivedAt = now }
        if lane == .stream, now.timeIntervalSince(lastHeavyAt ?? .distantPast) > 1 { lastHeavyAt = now }
        // In the background the loop above may be asleep: the strap sets the pace.
        if now.timeIntervalSince(lastTickAt) > Self.interval { Task { [weak self] in await self?.tick() } }
    }

    // MARK: Account

    /// Signs in with the owner's Noop account and saves the session in the Keychain.
    func login(address: String, email: String, password: String) async throws {
        guard let url = RawServerClient.baseURL(from: address) else { throw RawServerError.invalidAddress }
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        let answer = try await RawServerClient(baseURL: url).login(email: trimmedEmail, password: password)
        let account = RawServerAccount(
            serverURL: url, email: answer.email, token: answer.token, expiresAt: answer.expiresAt, expired: false
        )
        try sessionStore.save(account)
        UserDefaults.standard.set(url.absoluteString, forKey: Self.serverAddressKey)
        session = account
        lastError = nil
        summaryError = nil
        onFullSignalChanged()
        refresh()
        Task { [weak self] in
            await self?.tick()
            await self?.refreshSummary()
        }
        askForReminders()
    }

    /// Forgets the session on this iPhone. Files already sent stay on the server; pending files stay
    /// on disk under the account folder until that account signs in again.
    func logout() {
        sessionStore.clear()
        session = nil
        lastError = nil
        summaryError = nil
        serverSummary = nil
        cancelReminder()
        onFullSignalChanged()
        Task { [weak self] in await self?.tick() }
    }

    /// Marks the session as expired after a `401` and keeps every file. Saves the flag so a relaunch
    /// still asks for the password instead of retrying with a dead token.
    private func expireSession() {
        guard var current = session else { return }
        current.expired = true
        current.token = ""
        try? sessionStore.save(current)
        session = current
        lastError = rawCopy("Your session has ended. Enter your password to resume: nothing is erased.")
    }

    // MARK: Sending

    func sendNow() async {
        journal?.closeFiles(all: true)
        await tick()
        await refreshSummary()
    }

    private func networkChanged(isUp: Bool, isCheap: Bool) {
        let isBetter = (isUp && !hasNetwork) || (isCheap && !isOnCheapNetwork)
        hasNetwork = isUp
        isOnCheapNetwork = isCheap
        if isBetter { Task { [weak self] in await self?.tick() } }
    }

    private func tick() async {
        guard !isSending, let journal else { return }
        isSending = true
        lastTickAt = Date()
        defer { isSending = false }
        var background = UIBackgroundTaskIdentifier.invalid
        background = UIApplication.shared.beginBackgroundTask(withName: "raw") {
            UIApplication.shared.endBackgroundTask(background)
            background = .invalid
        }
        defer { if background != .invalid { UIApplication.shared.endBackgroundTask(background) } }

        checkRoom()
        await Task.detached(priority: .utility) { journal.closeFiles() }.value
        // The Keychain is unreadable before the first unlock: try again on a later tick.
        if session == nil, let loaded = sessionStore.load() {
            session = loaded
            onFullSignalChanged()
        }
        // Without an account, records go to the local folder until the first account signs in.
        guard journal.setOwner(session.map { Self.ownerKey($0) }) else { return }
        await copyAppDataIfDue()
        await send()
        refresh()
    }

    private func send() async {
        guard let session, !session.expired, !session.token.isEmpty, let journal else { return }
        let server = RawServerClient(baseURL: session.serverURL, token: session.token)
        let engine = RawSyncEngine(journal: journal)
        let files = refresh()
        for file in files {
            // The account changed while a file was on its way: the rest is not for the new one.
            guard self.session == session else { return }
            // Read again each time: Wi-Fi can go in the middle.
            if (file.lane == .stream || file.lane == .app), !isOnCheapNetwork, !sendsHeavyOnMobile { continue }
            guard let content = try? await Task.detached(
                priority: .utility, operation: { try Data(contentsOf: file.url) }
            ).value
            else { continue }
            guard self.session == session else { return }
            let outcome = await engine.upload(file: file, content: content) { file, data in
                try await server.uploadRaw(file, content: data)
            }
            switch outcome {
            case .sent:
                confirmed()
            case .needsLogin:
                expireSession()
                refresh()
                return
            case .refused(let message):
                lastError = rawErrorMessage(message)
            case .serverOutdated:
                lastError = rawCopy("Your server doesn't know raw data yet. Update it.")
                refresh()
                return
            case .retry(let message):
                lastError = rawErrorMessage(message)
                refresh()
                return
            case .cancelled:
                return
            }
            refresh()
        }
    }

    private func confirmed() {
        lastError = nil
        lastSentAt = Date()
        UserDefaults.standard.set(lastSentAt, forKey: Keys.lastSent)
        if Date().timeIntervalSince(lastReminderAt) > 600 { armReminder() }
    }

    @discardableResult
    private func refresh() -> [RawFile] {
        let files = journal?.readyFiles() ?? []
        var light = Waiting()
        var heavy = Waiting()
        for file in files {
            if file.lane == .stream || file.lane == .app {
                heavy.files += 1
                heavy.bytes += file.size
            } else {
                light.files += 1
                light.bytes += file.size
            }
        }
        if light != waitingLight { waitingLight = light }
        if heavy != waitingHeavy { waitingHeavy = heavy }
        let refused = journal?.refusedCount() ?? 0
        if refused != refusedFiles { refusedFiles = refused }
        return files
    }

    private func checkRoom() {
        let values = try? folder.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey])
        // Unknown, or zero while the iPhone is locked: no reason to stop.
        guard let free = values?.volumeAvailableCapacityForImportantUsage, free > 0 else { return }
        let enough = free > Self.minFreeBytes
        guard enough != hasRoom else { return }
        hasRoom = enough
        journal?.note(enough ? "room-back" : "room-missing", ["freeBytes": String(free)])
        onFullSignalChanged()
    }

    private static func ownerKey(_ account: RawServerAccount) -> String {
        let text = "\(account.serverURL.absoluteString)|\(account.email.lowercased())"
        return SHA256.hash(data: Data(text.utf8)).prefix(8).map { String(format: "%02x", $0) }.joined()
    }

    // MARK: Server summary

    /// Refreshes what `GET /v1/raw/summary` says the server has received.
    func refreshSummary() async {
        guard let session, !session.expired, !session.token.isEmpty, !isRefreshingSummary else { return }
        isRefreshingSummary = true
        defer { isRefreshingSummary = false }
        do {
            let answer = try await RawServerClient(baseURL: session.serverURL, token: session.token).rawSummary()
            guard self.session == session else { return }
            serverSummary = answer
            summaryError = nil
        } catch is CancellationError {
        } catch let error as RawServerError {
            guard self.session == session else { return }
            if case .unauthorized = error {
                expireSession()
            } else {
                summaryError = rawErrorMessage(error.localizedDescription)
            }
        } catch {
            guard self.session == session else { return }
            summaryError = rawErrorMessage(error.localizedDescription)
        }
    }

    // MARK: Copy of the app's data

    /// Once a day, on Wi-Fi: the `.noopbak` backup that NOOP already knows how to write, put on the
    /// `app` lane of the journal. It holds the computed measurements and the settings.
    private func copyAppDataIfDue() async {
        guard let session, !session.expired, let journal, isOnCheapNetwork else { return }
        let key = Keys.lastCopy + Self.ownerKey(session)
        let last = UserDefaults.standard.object(forKey: key) as? Date ?? .distantPast
        guard abs(Date().timeIntervalSince(last)) > Self.copyInterval else { return }

        let destination = FileManager.default.temporaryDirectory.appendingPathComponent(Self.backupName(for: Date()))
        try? FileManager.default.removeItem(at: destination)
        defer { try? FileManager.default.removeItem(at: destination) }

        let result = await DataBackup.writeBackup(checkpoint: checkpoint, to: destination)
        switch result {
        case .exported, .exportedOversize:
            let url = destination
            guard let content = await Task.detached(
                priority: .utility, operation: { () -> Data? in try? Data(contentsOf: url) }
            ).value, !content.isEmpty
            else { return }
            journal.appendAppFile(name: destination.lastPathComponent, content: content)
            let synced = await Task.detached(priority: .utility) { (try? journal.sync(.app)) != nil }.value
            if synced { UserDefaults.standard.set(Date(), forKey: key) }
        default:
            break
        }
    }

    private static func backupName(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return "NOOP-backup-\(formatter.string(from: date)).noopbak"
    }

    // MARK: Reminder

    /// Asked after signing in: from then on, silence is worth a warning.
    func askForReminders() {
        Task {
            _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
            armReminder()
        }
    }

    /// Pushed back by each file sent: it only shows after a whole day without any.
    private func armReminder() {
        guard isConnected, !sessionExpired,
              UserDefaults.standard.string(forKey: BLEManager.lastConnectedPeripheralKey) != nil
        else { return }
        lastReminderAt = Date()
        let content = UNMutableNotificationContent()
        content.title = rawCopy("Strap data")
        content.body = rawCopy("Nothing has been sent to your server for 24 hours. Open NOOP near your strap.")
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: Self.silence, repeats: false)
        let request = UNNotificationRequest(identifier: Keys.reminder, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }

    func cancelReminder() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [Keys.reminder])
    }
}
#endif
