import Foundation
import NoopCloud
import NoopCore
import WhoopStore

/// Minimal read surface nutrition screens need, backed by on-device NOOP data and the signed-in server.
@MainActor
protocol NoopNutritionHost: AnyObject {
    var statusMessage: String? { get }
    var selectedDay: String { get }
    func setSelectedDay(_ day: String)
    func weightEntries() async -> [WeightEntry]
    func steps(on day: String) async -> Int?
    func meters(on day: String) async -> Double?
    func workouts(on day: String) async -> [ManualSession]
    func energyCorrection() async -> EnergyCorrection?
    func estimatedEnergy(on day: String) async -> EnergyBurned?
    func signedInServerClient() async throws -> CloudClient
}

/// Bridges `Repository` strain/steps/weight with per-account nutrition activity (sessions, calibration).
@MainActor
final class RepositoryNutritionHost: NoopNutritionHost {
    private let repo: Repository
    private let accounts: AccountStore
  private let profileProvider: () -> BodyProfile?

    private(set) var weights: [WeightEntry] = []
    private(set) var sessions: [ManualSession] = []
    private(set) var energyCorrection: EnergyCorrection?
    private(set) var dayActivity: DayActivity?
    private(set) var selectedDay = LocalDay.today

    private var accountKey: String?
    private(set) var stepsByDay: [String: Int] = [:]
    private(set) var metersByDay: [String: Double] = [:]

    init(
        repo: Repository,
        accounts: AccountStore = .shared,
        profileProvider: @escaping () -> BodyProfile? = { nil }
    ) {
        self.repo = repo
        self.accounts = accounts
        self.profileProvider = profileProvider
        mergeStepsAndMetersFromRepo()
    }

    var statusMessage: String? { accounts.sessionEnded ? nil : accounts.email }

    func setSelectedDay(_ day: String) { selectedDay = day }

    func bindAccount(key: String?) {
        guard key != accountKey else { return }
        accountKey = key
        if key == nil {
            weights = []
            sessions = []
            energyCorrection = nil
            dayActivity = nil
        } else {
            reloadPersisted()
        }
        mergeStepsAndMetersFromRepo()
    }

    private(set) var activityMayWrite = true
    private(set) var activityIsUnreadable = false

    func reloadPersisted() {
        switch NutritionActivityPersistence.load(accountKey: accountKey) {
        case .loaded(let saved):
            activityMayWrite = true
            activityIsUnreadable = false
            sessions = saved.sessions ?? []
            energyCorrection = saved.energyCorrection
            dayActivity = saved.dayActivity
            weights = saved.weights ?? []
        case .absent:
            activityMayWrite = true
            activityIsUnreadable = false
            sessions = []
            energyCorrection = nil
            dayActivity = nil
            weights = []
        case .unreadable:
            clearActivityMemory()
            activityMayWrite = false
            activityIsUnreadable = true
        case .corrupt:
            clearActivityMemory()
            activityMayWrite = false
            activityIsUnreadable = false
        }
    }

    /// Drops in-memory activity without writing. Used when the on-disk file cannot be read yet.
    private func clearActivityMemory() {
        sessions = []
        energyCorrection = nil
        dayActivity = nil
        weights = []
    }

    @discardableResult
    func persist() -> Bool {
        guard activityMayWrite else { return false }
        let saved = NutritionActivityPersistence.Saved(
            sessions: sessions, energyCorrection: energyCorrection, dayActivity: dayActivity, weights: weights
        )
        return NutritionActivityPersistence.save(saved, accountKey: accountKey)
    }

    func mergeStepsAndMetersFromRepo() {
        for day in repo.days {
            if let s = day.steps, s > 0 { stepsByDay[day.day] = max(stepsByDay[day.day] ?? 0, s) }
        }
    }

    /// Apple Health weight imported by NOOP, merged under hand-entered nutrition weights.
    func mergeWeightsFromRepository() async {
        let imported = await repo.series(key: "weight", source: "apple-health", days: 400)
        guard !imported.isEmpty else { return }
        var byDay = Dictionary(uniqueKeysWithValues: weights.map { ($0.date, $0.kilograms) })
        for (day, value) in imported where value > 0 {
            if byDay[day] == nil { byDay[day] = value }
        }
        weights = byDay.map { WeightEntry(date: $0.key, kilograms: $0.value) }.sorted { $0.date < $1.date }
        persist()
    }

    func weightEntries() async -> [WeightEntry] {
        await mergeWeightsFromRepository()
        return weights
    }

    func steps(on day: String) async -> Int? { stepsByDay[day] }

    func meters(on day: String) async -> Double? { metersByDay[day] }

    func workouts(on day: String) async -> [ManualSession] {
        sessions.filter { $0.date == day }
    }

    func energyCorrection() async -> EnergyCorrection? { energyCorrection }

    func estimatedEnergy(on day: String) async -> EnergyBurned? {
        guard let profile = profileProvider(), day <= LocalDay.today,
              let kilograms = weightForEnergy(on: day)
        else { return nil }
        let daySessions = sessions.filter { $0.date == day }
        let metric = repo.days.first { $0.day == day }
        let measured = measuredEnergy(metric, day: day, kilograms: kilograms)
        let estimated = EnergyExpenditure.estimated(
            profile: profile, kilograms: kilograms, date: day, now: Date(),
            steps: stepsByDay[day] ?? 0, meters: metersByDay[day], sessions: daySessions,
            activity: dayActivity ?? .seated, correction: energyCorrection?.kilocaloriesPerDay ?? 0
        )
        return EnergyExpenditure.resolve(whoop: measured, estimated: estimated)
    }

    func signedInServerClient() async throws -> CloudClient {
        try await accounts.perform { client in client }
    }

    // MARK: - Mutations used by `NoopNutritionAppState`

    func saveWeight(_ kilograms: Double, on date: String) {
        let rounded = (kilograms * 10).rounded() / 10
        weights = (weights.filter { $0.date != date } + [WeightEntry(date: date, kilograms: rounded)])
            .sorted { $0.date < $1.date }
        persist()
    }

    func deleteWeight(on date: String) {
        weights.removeAll { $0.date == date }
        persist()
    }

    @discardableResult
    func saveSession(_ session: ManualSession) -> Bool {
        sessions = (sessions.filter { $0.id != session.id } + [session]).sorted { $0.start < $1.start }
        return persist()
    }

    func deleteSession(id: UUID) {
        sessions.removeAll { $0.id == id }
        persist()
    }

    func setDayActivity(_ activity: DayActivity) -> Bool {
        guard dayActivity != activity else { return false }
        dayActivity = activity
        if energyCorrection != nil { energyCorrection = nil }
        persist()
        return true
    }

    func applyCalibration(_ kilocaloriesPerDay: Double) {
        energyCorrection = EnergyCorrection(kilocaloriesPerDay: kilocaloriesPerDay, appliedOn: LocalDay.today)
        persist()
    }

    func removeCalibration() {
        energyCorrection = nil
        persist()
    }

    func mergePhoneSteps(_ steps: [String: Int], meters: [String: Double]) {
        for (day, count) in steps where count > 0 { stepsByDay[day] = max(stepsByDay[day] ?? 0, count) }
        for (day, m) in meters where m > 0 { metersByDay[day] = max(metersByDay[day] ?? 0, m) }
    }

    func weightForEnergy(on date: String) -> Double? {
        WeightLog.value(on: date, in: weights) ?? weights.last?.kilograms
    }

    func energyBurned(on date: String, now: Date = Date()) -> EnergyBurned? {
        let metric = repo.days.first { $0.day == date }
        let daySessions = sessions.filter { $0.date == date }
        let measured = measuredEnergy(metric, day: date, kilograms: weightForEnergy(on: date) ?? 70)
        guard let profile = profileProvider(), date <= LocalDay.today,
              let kilograms = weightForEnergy(on: date)
        else {
            return measured.flatMap { EnergyExpenditure.resolve(whoop: $0, estimated: nil) }
        }
        let estimated = EnergyExpenditure.estimated(
            profile: profile, kilograms: kilograms, date: date, now: now,
            steps: stepsByDay[date] ?? 0, meters: metersByDay[date], sessions: daySessions,
            activity: dayActivity ?? .seated, correction: energyCorrection?.kilocaloriesPerDay ?? 0
        )
        return EnergyExpenditure.resolve(whoop: measured, estimated: estimated)
    }

    private func measuredEnergy(_ metric: DailyMetric?, day: String, kilograms: Double) -> EnergyBurned? {
        guard let kcal = metric?.activeKcalEst, kcal > 0 else { return nil }
        let sport = sessions.filter { $0.date == day }.reduce(0.0) { partial, session in
            partial + EnergyExpenditure.kilocalories(of: session, kilograms: kilograms)
        }
        return .measured(sport: min(kcal, sport), rest: max(0, kcal - min(kcal, sport)))
    }
}