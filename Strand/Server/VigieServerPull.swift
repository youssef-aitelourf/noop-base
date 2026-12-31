import Foundation
import NoopRaw
import WhoopProtocol
import WhoopStore

/// Downloads WHOOP 4.0 `.nraw` (`strap`) files and daily steps from Socle into the local
/// `WhoopStore`, then triggers `IntelligenceEngine` + `Repository` so every Mac screen updates live.
/// Read-only: login, list, download. Never uploads, never talks to the strap.
@MainActor
final class VigieServerPull: ObservableObject {
    static let shared = VigieServerPull()

    @Published private(set) var account: VigieAccount?
    @Published private(set) var summary: [RawServerSummary] = []
    @Published private(set) var lastPullAt: Date?
    @Published private(set) var lastBackupName: String?
    @Published private(set) var strapFiles = 0
    @Published private(set) var syncedStrapFiles = 0
    @Published private(set) var importedSamples = 0
    @Published private(set) var importedStepDays = 0
    @Published private(set) var status = ""
    @Published private(set) var busy = false
    @Published var needsRelaunch = false
    /// Stay on the sign-in screen until the first pull of this login finishes.
    @Published private(set) var readyForMain = false

    private let defaults = UserDefaults.standard
    private let lastPullKey = "vigie.lastPullAt"
    private let lastBackupKey = "vigie.lastBackupName"
    private let lastStrapSeqKey = "vigie.lastStrapSeq"
    private let syncedStrapCountKey = "vigie.syncedStrapCount"
    private let importedSamplesKey = "vigie.importedSamples"

    var isConnected: Bool { account != nil }

    init() {
        account = VigieSessionStore.load()
        lastPullAt = defaults.object(forKey: lastPullKey) as? Date
        lastBackupName = defaults.string(forKey: lastBackupKey)
        syncedStrapFiles = defaults.integer(forKey: syncedStrapCountKey)
        importedSamples = defaults.integer(forKey: importedSamplesKey)
        readyForMain = account != nil
    }

    func login(address: String, email: String, password: String) async throws {
        guard let url = RawServerClient.baseURL(from: address) else { throw RawServerError.invalidAddress }
        let session = try await RawServerClient(baseURL: url).login(email: email, password: password)
        let saved = VigieAccount(serverURL: url, email: session.email, token: session.token, expiresAt: session.expiresAt)
        VigieSessionStore.save(saved)
        account = saved
        readyForMain = false
        try await refreshSummary()
    }

    func logout() {
        VigieSessionStore.clear()
        account = nil
        summary = []
        status = ""
        readyForMain = false
        defaults.removeObject(forKey: lastStrapSeqKey)
        defaults.removeObject(forKey: syncedStrapCountKey)
        defaults.removeObject(forKey: importedSamplesKey)
        syncedStrapFiles = 0
        importedSamples = 0
        importedStepDays = 0
    }

    func refreshSummary() async throws {
        guard let account else { return }
        let client = RawServerClient(baseURL: account.serverURL, token: account.token)
        summary = try await client.rawSummary()
        strapFiles = summary.first(where: { $0.lane == "strap" })?.files ?? 0
    }

    /// Preferred label for the latest server update: `strap` receivedAt first (Noop 1 + noop-logger),
    /// else `app` receivedAt, else nil ("absent").
    var displayedLastBackupDate: Date? {
        if let strap = summary.first(where: { $0.lane == "strap" }), strap.files > 0 {
            return strap.receivedAt
        }
        if let app = summary.first(where: { $0.lane == "app" }), app.files > 0 {
            return app.receivedAt
        }
        return lastPullAt
    }

    /// Incrementally pull `strap` `.nraw` files + `/v1/backup/steps` into `WhoopStore`,
    /// then run `IntelligenceEngine` and `Repository.refresh()` so all screens update live.
    func pull(forceFull: Bool = false) async {
        guard let account, !busy else { return }
        busy = true
        status = String(localized: "Checking server…")
        defer {
            busy = false
            readyForMain = account != nil
        }
        do {
            guard let model = AppModel.shared, let store = await model.repo.storeHandle() else {
                status = String(localized: "Local database not ready yet. Try again in a moment.")
                return
            }

            let client = RawServerClient(baseURL: account.serverURL, token: account.token)
            let startAfter = forceFull ? 0 : defaults.integer(forKey: lastStrapSeqKey)
            var files: [RawServerFile] = []
            var after = startAfter
            while true {
                let page = try await client.listRaw(after: after, limit: 500, lane: "strap")
                if page.isEmpty { break }
                files.append(contentsOf: page)
                guard let lastSeq = page.last?.seq, lastSeq > after else { break }
                after = lastSeq
                if page.count < 500 { break }
            }

            let folder = try Self.cacheFolder()
            let deviceId = model.deviceId
            var newlyImportedSamples = 0
            var newestSeq = startAfter
            var processedFiles = 0

            for (index, file) in files.enumerated() {
                status = String(localized: "Importing strap files (\(index + 1)/\(files.count))…")
                let dest = folder.appendingPathComponent("strap-\(file.sha256).nraw")
                let bytes: Data
                if let cached = try? Data(contentsOf: dest), !cached.isEmpty {
                    bytes = cached
                } else {
                    bytes = try await client.downloadRaw(sha256: file.sha256)
                    try bytes.write(to: dest, options: .atomic)
                }

                let streams = await Task.detached(priority: .utility) { () -> Streams in
                    let frames = RawStrapFrames.frames(inPacked: bytes)
                    guard !frames.isEmpty else { return Streams() }
                    let parsed = frames.map { parseFrame(Array($0.rawFrame), family: .whoop4) }
                    return extractHistoricalStreams(
                        parsed,
                        deviceClockRef: 0,
                        wallClockRef: 0,
                        family: .whoop4,
                        subLagInterp: false
                    )
                }.value

                let sampleCount = max(streams.hr.count, streams.gravity.count)
                if sampleCount > 0 || !streams.rr.isEmpty || !streams.skinTemp.isEmpty {
                    try await store.insert(streams, deviceId: deviceId)
                    newlyImportedSamples += sampleCount
                }

                newestSeq = max(newestSeq, file.seq)
                processedFiles += 1
                defaults.set(newestSeq, forKey: lastStrapSeqKey)
            }

            if forceFull {
                syncedStrapFiles = processedFiles
                importedSamples = newlyImportedSamples
            } else {
                syncedStrapFiles += processedFiles
                importedSamples += newlyImportedSamples
            }
            defaults.set(syncedStrapFiles, forKey: syncedStrapCountKey)
            defaults.set(importedSamples, forKey: importedSamplesKey)

            // Also pull daily step totals saved by Noop 1 (`GET /v1/backup/steps`, read-only).
            status = String(localized: "Importing daily steps…")
            if let stepsBackup = try? await client.fetchStepsBackup(), !stepsBackup.stepsByDay.isEmpty {
                let rows: [DailyMetric] = stepsBackup.stepsByDay.compactMap { day, steps in
                    guard steps > 0 else { return nil }
                    return DailyMetric(
                        day: day,
                        totalSleepMin: nil,
                        efficiency: nil,
                        deepMin: nil,
                        remMin: nil,
                        lightMin: nil,
                        disturbances: nil,
                        restingHr: nil,
                        avgHrv: nil,
                        recovery: nil,
                        strain: nil,
                        exerciseCount: nil,
                        steps: steps
                    )
                }.sorted { $0.day < $1.day }
                if !rows.isEmpty {
                    _ = try await store.upsertDailyMetrics(rows, deviceId: model.appleDeviceId)
                    importedStepDays = rows.count
                }
            }

            status = String(localized: "Computing sleep, recovery & trends…")
            await model.intelligence.analyzeRecent(maxDays: 30, force: true)
            await model.repo.refresh()

            lastPullAt = Date()
            defaults.set(lastPullAt, forKey: lastPullKey)
            try await refreshSummary()

            if processedFiles > 0 {
                status = String(localized: "Up to date — \(processedFiles) new strap files (\(newlyImportedSamples) samples), \(importedStepDays) step days.")
            } else {
                status = String(localized: "Up to date — \(strapFiles) strap files on server, \(importedStepDays) step days.")
            }
        } catch {
            status = error.localizedDescription
        }
    }

    private static func cacheFolder() throws -> URL {
        let base = try FileManager.default.url(
            for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true
        ).appendingPathComponent("VigieRaw", isDirectory: true)
        try FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        return base
    }
}
