import Foundation
import NoopCloud
import NoopCore
import Observation
import SwiftUI
import WhoopStore

/// Nutrition screens' shared state: server-backed meals plus NOOP strain/steps for energy.
@Observable
@MainActor
final class NoopNutritionAppState {
    let nutrition: NutritionStore
    let backup = NutritionBackupStub()

    var showSettings = false
    var foodRequest: FoodAddRequest?
    var statusMessage: String?
    var errorMessage: String?
    /// Set by `RootTabView` so home cards can jump to the Nutrition tab.
    var openNutritionTab: (() -> Void)?

    private(set) var weights: [WeightEntry] = []
    private(set) var stepsByDay: [String: Int] = [:]
    private(set) var metersByDay: [String: Double] = [:]
    private(set) var sessions: [ManualSession] = []
    private(set) var energyCorrection: EnergyCorrection?
    private(set) var dayActivity: DayActivity?

    private let repo: Repository
    private let accounts: AccountStore
    private var accountKey: String?
    private var repoTask: Task<Void, Never>?

    var showsExamples: Bool { false }

    init(repo: Repository, accounts: AccountStore = .shared) {
        self.repo = repo
        self.accounts = accounts
        nutrition = NutritionStore(accounts: accounts)
        nutrition.onAccountClosed = { [weak self] in self?.clearActivityMemory() }
        nutrition.onEntrySaved = { entry in
            Task { await NutritionHealthWriteController.shared.entrySaved(entry) }
        }
        bindAccounts()
        reloadActivity()
        startRepoObservation()
    }

    // MARK: - Account

    private func bindAccounts() {
        Task { @MainActor [weak self] in
            guard let self else { return }
            var lastKey = accountKey
            for await _ in NotificationCenter.default.notifications(named: .noopAccountSessionChanged) {
                let key = Self.accountKey(credentials: accounts.credentials, sessionEnded: accounts.sessionEnded)
                if key != lastKey {
                    lastKey = key
                    accountKey = key
                    nutrition.bindAccount(key: key, credentials: accounts.credentials, sessionEnded: accounts.sessionEnded)
                    reloadActivity()
                } else {
                    nutrition.bindAccount(key: key, credentials: accounts.credentials, sessionEnded: accounts.sessionEnded)
                }
            }
        }
        let key = Self.accountKey(credentials: accounts.credentials, sessionEnded: accounts.sessionEnded)
        accountKey = key
        nutrition.bindAccount(key: key, credentials: accounts.credentials, sessionEnded: accounts.sessionEnded)
    }

    static func accountKey(credentials: CloudCredentials?, sessionEnded: Bool) -> String? {
        guard let credentials, !sessionEnded else { return nil }
        return "\(credentials.server.absoluteString)|\(credentials.session.email)"
    }

  private func clearActivityMemory() {
        weights = []
        stepsByDay = [:]
        metersByDay = [:]
        sessions = []
        energyCorrection = nil
        dayActivity = nil
    }

    private func reloadActivity() {
        let saved = NutritionActivityPersistence.load(accountKey: accountKey)
        weights = saved.weights
        sessions = saved.sessions
        energyCorrection = saved.energyCorrection
        dayActivity = saved.dayActivity
        mergeStepsFromRepo()
    }

    private func persistActivity() {
        let saved = NutritionActivityPersistence.Saved(
            sessions: sessions, energyCorrection: energyCorrection, dayActivity: dayActivity, weights: weights
        )
        NutritionActivityPersistence.save(saved, accountKey: accountKey)
    }

    private func startRepoObservation() {
        repoTask?.cancel()
        repoTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                self?.mergeStepsFromRepo()
                try? await Task.sleep(for: .seconds(30))
            }
        }
    }

    private func mergeStepsFromRepo() {
        var steps: [String: Int] = [:]
        for day in repo.days {
            if let s = day.steps, s > 0 { steps[day.day] = s }
        }
        stepsByDay = steps
    }

    // MARK: - UI helpers

    func showStatus(_ text: String) {
        errorMessage = nil
        statusMessage = text
        Task {
            try? await Task.sleep(for: .seconds(2))
            if statusMessage == text { statusMessage = nil }
        }
    }

    func showError(_ text: String) {
        statusMessage = nil
        errorMessage = text
    }

    @discardableResult
    func setDayActivity(_ activity: DayActivity) -> Bool {
        guard dayActivity != activity else { return false }
        dayActivity = activity
        if energyCorrection != nil { energyCorrection = nil }
        persistActivity()
        return true
    }

    func saveWeight(_ kilograms: Double, on date: String) {
        let rounded = (kilograms * 10).rounded() / 10
        weights = (weights.filter { $0.date != date } + [WeightEntry(date: date, kilograms: rounded)])
            .sorted { $0.date < $1.date }
        persistActivity()
        Task { await NutritionHealthWriteController.shared.weightSaved(kilograms: rounded, on: date) }
    }

    func mergeSteps(_ steps: [String: Int], meters: [String: Double]) {
        for (day, count) in steps where count > 0 { stepsByDay[day] = max(stepsByDay[day] ?? 0, count) }
        for (day, m) in meters where m > 0 { metersByDay[day] = max(metersByDay[day] ?? 0, m) }
    }

    // MARK: - Sessions

    func sessions(on date: String) -> [ManualSession] {
        sessions.filter { $0.date == date }
    }

    func saveSession(_ session: ManualSession) {
        sessions = (sessions.filter { $0.id != session.id } + [session]).sorted { $0.start < $1.start }
        persistActivity()
        showStatus(String(localized: "Séance enregistrée"))
    }

    func deleteSession(id: UUID) {
        sessions.removeAll { $0.id == id }
        persistActivity()
    }

    // MARK: - Calibration

    func applyCalibration(_ kilocaloriesPerDay: Double) {
        energyCorrection = EnergyCorrection(kilocaloriesPerDay: kilocaloriesPerDay, appliedOn: LocalDay.today)
        persistActivity()
        showStatus(String(localized: "Correction appliquée"))
    }

    func removeCalibration() {
        energyCorrection = nil
        persistActivity()
        showStatus(String(localized: "Correction retirée"))
    }

    @discardableResult
    func dropCalibration() -> Bool {
        guard energyCorrection != nil else { return false }
        energyCorrection = nil
        persistActivity()
        return true
    }

    func uncorrectedEstimate(on date: String) -> EnergyCalibration.DayEstimate? {
        guard stepsByDay.isEmpty || stepsByDay[date] != nil,
              let energy = estimatedEnergy(on: date, sessions: sessions(on: date), now: Date(), correction: 0),
              case .estimated(let resting, _, _, _) = energy
        else { return nil }
        return EnergyCalibration.DayEstimate(total: energy.total, resting: resting)
    }

    func weightForEnergy(on date: String) -> Double? {
        WeightLog.value(on: date, in: weights) ?? weights.last?.kilograms
    }

    // MARK: - Energy

    func energyBurned(on date: String, now: Date = Date()) -> EnergyBurned? {
        let metric = repo.days.first { $0.day == date }
        let daySessions = sessions(on: date)
        return energyBurned(on: date, metric: metric, sessions: daySessions, now: now)
    }

    func energyBurned(on date: String, metric: DailyMetric?, sessions: [ManualSession], now: Date) -> EnergyBurned? {
        EnergyExpenditure.resolve(
            whoop: measuredEnergy(metric),
            estimated: estimatedEnergy(on: date, sessions: sessions, now: now, correction: energyCorrection?.kilocaloriesPerDay ?? 0)
        )
    }

    func chartEnergy(on date: String) -> EnergyBurned? {
        let energy = energyBurned(on: date)
        let activity = CalorieChart.firstActivity(steps: stepsByDay, sessionDays: sessions.map(\.date))
        return CalorieChart.kept(energy, on: date, firstActivity: activity)
    }

    private func measuredEnergy(_ metric: DailyMetric?) -> EnergyBurned? {
        guard let kcal = metric?.activeKcalEst, kcal > 0 else { return nil }
        let sport = sessions(on: metric!.day).reduce(0.0) { partial, session in
            partial + EnergyExpenditure.kilocalories(of: session, kilograms: weightForEnergy(on: metric!.day) ?? 70)
        }
        return .measured(sport: min(kcal, sport), rest: max(0, kcal - min(kcal, sport)))
    }

    private func estimatedEnergy(on date: String, sessions: [ManualSession], now: Date, correction: Double) -> EnergyBurned? {
        guard let profile = nutrition.profile, date <= LocalDay.today,
              let kilograms = weightForEnergy(on: date)
        else { return nil }
        return EnergyExpenditure.estimated(
            profile: profile, kilograms: kilograms, date: date, now: now,
            steps: stepsByDay[date] ?? 0, meters: metersByDay[date], sessions: sessions,
            activity: dayActivity ?? .seated, correction: correction
        )
    }

    // MARK: - Vitals tiles used by energy charts

    func tileValue(_ tile: VitalsTile, on date: String) -> Double? {
        guard tile == .calories else { return nil }
        return energyBurned(on: date)?.total
    }

    func tileHistory(_ tile: VitalsTile, shown: String) -> TrendHistory {
        guard tile == .calories else { return TrendHistory(first: nil) }
        let now = Date()
        let first = CalorieChart.firstActivity(steps: stepsByDay, sessionDays: sessions.map(\.date))
        return TrendHistory(first: first) { date in
            var energy = self.energyBurned(on: date, now: now)
            energy = CalorieChart.kept(energy, on: date, firstActivity: first)
            return energy?.total
        }
    }

    func missingReason(_ tile: VitalsTile, on date: String) -> MissingReason? {
        guard tile == .calories else { return nil }
        return energyBurned(on: date) == nil ? .notCalculated : nil
    }

    // MARK: - Refresh

    func refreshAll(loadsDay: Bool = true, readsSteps: Bool = true) async {
        mergeStepsFromRepo()
        if readsSteps, StepCounter.isAuthorized, let week = try? await StepCounter.lastWeek() {
            mergeSteps(week.steps, meters: week.meters)
        }
        if nutrition.isConnected, !nutrition.needsPassword {
            await nutrition.refreshAccountState()
            if loadsDay { try? await nutrition.loadDay(nutrition.selectedDate) }
        }
    }
}
