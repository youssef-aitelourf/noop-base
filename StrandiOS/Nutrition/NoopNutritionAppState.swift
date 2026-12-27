import Foundation
import NoopCloud
import NoopCore
import Observation
import SwiftUI
import UIKit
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

    private let activity: RepositoryNutritionHost
    private let accounts: AccountStore
    private var accountKey: String?
    private var repoTask: Task<Void, Never>?
    /// Bumped when `activity` mutates so `@Observable` surfaces fresh host-backed values.
    private var activityGeneration = 0

    var showsExamples: Bool { false }

    var weights: [WeightEntry] {
        _ = activityGeneration
        return activity.weights
    }

    var stepsByDay: [String: Int] {
        _ = activityGeneration
        return activity.stepsByDay
    }

    var metersByDay: [String: Double] {
        _ = activityGeneration
        return activity.metersByDay
    }

    var sessions: [ManualSession] {
        _ = activityGeneration
        return activity.sessions
    }

    var energyCorrection: EnergyCorrection? {
        _ = activityGeneration
        return activity.energyCorrection
    }

    var dayActivity: DayActivity? {
        _ = activityGeneration
        return activity.dayActivity
    }

    init(repo: Repository, accounts: AccountStore) {
        self.accounts = accounts
        let nutrition = NutritionStore(accounts: accounts)
        self.nutrition = nutrition
        activity = RepositoryNutritionHost(repo: repo, accounts: accounts) { nutrition.profile }
        nutrition.onAccountClosed = { [weak self] in self?.clearActivityMemory() }
        nutrition.onEntrySaved = { entry in
            Task { await NutritionHealthWriteController.shared.entrySaved(entry) }
        }
        bindAccounts()
        reloadActivity()
        startRepoObservation()
    }

    convenience init(repo: Repository) {
        self.init(repo: repo, accounts: .shared)
    }

    private func touchActivity() { activityGeneration += 1 }

    // MARK: - Account

    private func bindAccounts() {
        NotificationCenter.default.addObserver(
            forName: .noopAccountDeleted,
            object: nil,
            queue: .main
        ) { notification in
            guard let key = notification.userInfo?[AccountStore.accountKeyUserInfoKey] as? String else { return }
            NutritionStore.purgeAccountFiles(forKey: key)
            CoachTranscriptPersistence.delete(accountKey: key)
            CoachMemoryPersistence.delete(accountKey: key)
        }
        NotificationCenter.default.addObserver(
            forName: .noopAccountSessionChanged,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            guard let self else { return }
            let previousKey = accountKey
            applyNutritionAccountBinding()
            if accountKey != previousKey {
                reloadActivity()
            }
            Task { await self.refreshNutritionFromServerIfNeeded() }
        }
        NotificationCenter.default.addObserver(
            forName: UIApplication.protectedDataDidBecomeAvailableNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            guard let self else { return }
            nutrition.reload()
            refreshActivityAfterUnlock()
        }
        applyNutritionAccountBinding()
        Task { await refreshNutritionFromServerIfNeeded() }
    }

    /// Profile, goals, and the open day after sign-in or relaunch — not only on pull-to-refresh.
    private func refreshNutritionFromServerIfNeeded() async {
        guard nutrition.isConnected, !nutrition.needsPassword else { return }
        await nutrition.refreshAccountState()
        try? await nutrition.loadDay(nutrition.selectedDate)
    }

    /// Nutrition UI mounts with the main tab shell. Do not attach server meal state until the first-run
    /// account gate is dismissed, or SwiftUI builds home cards before the tab environment is ready.
    private func applyNutritionAccountBinding() {
        if accounts.credentials == nil, !accounts.sessionEnded {
            nutrition.logout()
            accountKey = nil
            nutrition.bindAccount(key: nil, credentials: nil, sessionEnded: false)
            activity.bindAccount(key: nil)
            touchActivity()
            return
        }
        let key: String?
        if UserDefaults.standard.bool(forKey: "noop.account.asked") {
            key = Self.accountKey(credentials: accounts.credentials, sessionEnded: accounts.sessionEnded)
        } else {
            key = nil
        }
        accountKey = key
        nutrition.bindAccount(key: key, credentials: accounts.credentials, sessionEnded: accounts.sessionEnded)
    }

    static func accountKey(credentials: CloudCredentials?, sessionEnded: Bool) -> String? {
        guard let credentials else { return nil }
        _ = sessionEnded
        return "\(credentials.server.absoluteString)|\(credentials.session.email)"
    }

    private func clearActivityMemory() {
        activity.bindAccount(key: nil)
        touchActivity()
    }

    private func reloadActivity() {
        activity.bindAccount(key: accountKey)
        touchActivity()
        Task { await activity.mergeWeightsFromRepository(); touchActivity() }
    }

    /// After the iPhone is unlocked, reload workouts and weights that were unreadable.
    func refreshActivityAfterUnlock() {
        activity.reloadPersisted()
        touchActivity()
    }

    var activityIsUnreadable: Bool {
        _ = activityGeneration
        return activity.activityIsUnreadable
    }

    private func startRepoObservation() {
        repoTask?.cancel()
        repoTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                self?.activity.mergeStepsAndMetersFromRepo()
                self?.touchActivity()
                try? await Task.sleep(for: .seconds(30))
            }
        }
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
    func setDayActivity(_ activityLevel: DayActivity) -> Bool {
        let changed = activity.setDayActivity(activityLevel)
        if changed { touchActivity() }
        return changed
    }

    func saveWeight(_ kilograms: Double, on date: String) {
        activity.saveWeight(kilograms, on: date)
        touchActivity()
        Task { await NutritionHealthWriteController.shared.weightSaved(kilograms: (kilograms * 10).rounded() / 10, on: date) }
    }

    func deleteWeight(on date: String) {
        activity.deleteWeight(on: date)
        touchActivity()
        showStatus(nutritionText( "Pesée supprimée"))
    }

    func mergeSteps(_ steps: [String: Int], meters: [String: Double]) {
        activity.mergePhoneSteps(steps, meters: meters)
        touchActivity()
    }

    // MARK: - Sessions

    func sessions(on date: String) -> [ManualSession] {
        sessions.filter { $0.date == date }
    }

    func saveSession(_ session: ManualSession) {
        let saved = activity.saveSession(session)
        touchActivity()
        guard saved else {
            showError(nutritionText("Impossible d'enregistrer la séance. Déverrouille ton iPhone et réessaie."))
            return
        }
        showStatus(nutritionText( "Séance enregistrée"))
    }

    func deleteSession(id: UUID) {
        activity.deleteSession(id: id)
        touchActivity()
    }

    // MARK: - Calibration

    func applyCalibration(_ kilocaloriesPerDay: Double) {
        activity.applyCalibration(kilocaloriesPerDay)
        touchActivity()
        showStatus(nutritionText( "Correction appliquée"))
    }

    func removeCalibration() {
        activity.removeCalibration()
        touchActivity()
        showStatus(nutritionText( "Correction retirée"))
    }

    @discardableResult
    func dropCalibration() -> Bool {
        guard activity.energyCorrection != nil else { return false }
        activity.removeCalibration()
        touchActivity()
        return true
    }

    func uncorrectedEstimate(on date: String) -> EnergyCalibration.DayEstimate? {
        guard stepsByDay.isEmpty || stepsByDay[date] != nil,
              let profile = nutrition.profile, let kilograms = activity.weightForEnergy(on: date)
        else { return nil }
        let daySessions = sessions(on: date)
        guard let raw = EnergyExpenditure.estimated(
            profile: profile, kilograms: kilograms, date: date, now: Date(),
            steps: stepsByDay[date] ?? 0, meters: metersByDay[date], sessions: daySessions,
            activity: dayActivity ?? .seated, correction: 0
        ), case .estimated(let resting, _, _, _) = raw else { return nil }
        return EnergyCalibration.DayEstimate(total: raw.total, resting: resting)
    }

    func weightForEnergy(on date: String) -> Double? {
        activity.weightForEnergy(on: date)
    }

    // MARK: - Energy

    func energyBurned(on date: String, now: Date = Date()) -> EnergyBurned? {
        activity.energyBurned(on: date, now: now)
    }

    func energyBurned(on date: String, metric: DailyMetric?, sessions: [ManualSession], now: Date) -> EnergyBurned? {
        _ = metric
        _ = sessions
        return activity.energyBurned(on: date, now: now)
    }

    func chartEnergy(on date: String) -> EnergyBurned? {
        let energy = energyBurned(on: date)
        let activityDays = CalorieChart.firstActivity(steps: stepsByDay, sessionDays: sessions.map(\.date))
        return CalorieChart.kept(energy, on: date, firstActivity: activityDays)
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
        activity.mergeStepsAndMetersFromRepo()
        await activity.mergeWeightsFromRepository()
        touchActivity()
        if readsSteps, StepCounter.isAuthorized, let week = try? await StepCounter.lastWeek() {
            mergeSteps(week.steps, meters: week.meters)
        }
        if nutrition.isConnected, !nutrition.needsPassword {
            await nutrition.refreshAccountState()
            if loadsDay { try? await nutrition.loadDay(nutrition.selectedDate) }
        }
    }
}