import Foundation

/// One calendar day of NOOP metrics for the coach. Every field is optional; absent means unknown, never zero-filled.
public struct NoopCoachDailyRow: Equatable, Sendable {
    public let day: String
    public let recovery: Double?
    public let effort: Double?
    public let restScore: Double?
    public let hrvRmssd: Double?
    public let restingHeartRate: Double?
    public let sleepMinutes: Double?
    public let sleepEfficiency: Double?
    public let deepMinutes: Double?
    public let remMinutes: Double?
    public let lightMinutes: Double?
    public let awakeMinutes: Double?
    public let sleepDisturbances: Int?
    public let respiratoryRate: Double?
    public let spo2Percent: Double?
    public let skinTempCelsius: Double?
    public let skinTempDeviationCelsius: Double?
    public let sleepDebtMinutes: Double?
    public let activeKcal: Double?
    public let steps: Int?

    public init(
        day: String,
        recovery: Double? = nil,
        effort: Double? = nil,
        restScore: Double? = nil,
        hrvRmssd: Double? = nil,
        restingHeartRate: Double? = nil,
        sleepMinutes: Double? = nil,
        sleepEfficiency: Double? = nil,
        deepMinutes: Double? = nil,
        remMinutes: Double? = nil,
        lightMinutes: Double? = nil,
        awakeMinutes: Double? = nil,
        sleepDisturbances: Int? = nil,
        respiratoryRate: Double? = nil,
        spo2Percent: Double? = nil,
        skinTempCelsius: Double? = nil,
        skinTempDeviationCelsius: Double? = nil,
        sleepDebtMinutes: Double? = nil,
        activeKcal: Double? = nil,
        steps: Int? = nil
    ) {
        self.day = day
        self.recovery = recovery
        self.effort = effort
        self.restScore = restScore
        self.hrvRmssd = hrvRmssd
        self.restingHeartRate = restingHeartRate
        self.sleepMinutes = sleepMinutes
        self.sleepEfficiency = sleepEfficiency
        self.deepMinutes = deepMinutes
        self.remMinutes = remMinutes
        self.lightMinutes = lightMinutes
        self.awakeMinutes = awakeMinutes
        self.sleepDisturbances = sleepDisturbances
        self.respiratoryRate = respiratoryRate
        self.spo2Percent = spo2Percent
        self.skinTempCelsius = skinTempCelsius
        self.skinTempDeviationCelsius = skinTempDeviationCelsius
        self.sleepDebtMinutes = sleepDebtMinutes
        self.activeKcal = activeKcal
        self.steps = steps
    }
}

public struct NoopCoachBridgeInput: Equatable, Sendable {
    public var rows: [NoopCoachDailyRow]
    public var journal: [String: JournalEntry]
    public var workoutsByDay: [String: [WhoopWorkout]]
    public var trainingLoadAcute: Double?
    public var trainingLoadChronic: Double?
    public var trainingLoadTSB: Double?
    public var stressIndex: Double?

    public init(
        rows: [NoopCoachDailyRow] = [],
        journal: [String: JournalEntry] = [:],
        workoutsByDay: [String: [WhoopWorkout]] = [:],
        trainingLoadAcute: Double? = nil,
        trainingLoadChronic: Double? = nil,
        trainingLoadTSB: Double? = nil,
        stressIndex: Double? = nil
    ) {
        self.rows = rows
        self.journal = journal
        self.workoutsByDay = workoutsByDay
        self.trainingLoadAcute = trainingLoadAcute
        self.trainingLoadChronic = trainingLoadChronic
        self.trainingLoadTSB = trainingLoadTSB
        self.stressIndex = stressIndex
    }
}

/// Builds a `DashboardSnapshot` the Noop coach engine understands from on-device NOOP data.
public enum NoopRepositoryCoachBridge {
    public static func buildSnapshot(_ input: NoopCoachBridgeInput) -> DashboardSnapshot {
        let sorted = input.rows.sorted { $0.day < $1.day }
        let days = sorted.enumerated().map { index, row in
            buildDay(row: row, index: index, journal: input.journal, workouts: input.workoutsByDay[row.day] ?? [])
        }
        let latest = days.last ?? NoopAnalyticsEngine.emptyDay(date: LocalDay.today, journal: input.journal)
        let computed = computeBaselines(from: days)
        return DashboardSnapshot(
            mode: .phone,
            scenario: .balanced,
            profile: WhoopProfile(userId: 0, email: "", firstName: "", lastName: ""),
            bodyMeasurement: WhoopBodyMeasurement(heightMeter: 0, weightKilogram: 0, maxHeartRate: 0),
            days: days,
            latestDay: latest,
            baselines: computed,
            healthMonitor: [],
            habitImpacts: []
        )
    }

    public static func supplementalLines(for input: NoopCoachBridgeInput, day: String) -> [String] {
        var lines: [String] = []
        if let acute = input.trainingLoadAcute {
            lines.append(coreText("- Charge aiguë (CTL proxy) : \(CoachEffortFormat.format(acute))"))
        } else {
            lines.append(coreText("- Charge aiguë : non mesurée"))
        }
        if let chronic = input.trainingLoadChronic {
            lines.append(coreText("- Charge chronique : \(CoachEffortFormat.format(chronic))"))
        }
        if let tsb = input.trainingLoadTSB {
            lines.append(coreText("- Forme (TSB) : \(CoachEffortFormat.format(tsb))"))
        }
        if let si = input.stressIndex {
            lines.append(coreText("- Stress (SI) : \(String(Int(si.rounded())))"))
        } else {
            lines.append(coreText("- Stress (SI) : non mesuré"))
        }
        if let row = input.rows.first(where: { $0.day == day }), let debt = row.sleepDebtMinutes {
            lines.append(coreText("- Dette de sommeil : \(String(Int(debt.rounded()))) min"))
        } else {
            lines.append(coreText("- Dette de sommeil : non mesurée"))
        }
        return lines
    }

    private static func buildDay(
        row: NoopCoachDailyRow, index: Int, journal: [String: JournalEntry], workouts: [WhoopWorkout]
    ) -> DaySummary {
        let recoveryScore = row.recovery
        let zone = recoveryScore.map { NoopAnalyticsEngine.recoveryZone(for: $0) } ?? .yellow
        let target = recoveryScore.map { effortTarget(for: $0) } ?? StrainTarget(min: 0, max: 0, labelFr: "")

        let recovery: WhoopRecovery? = recoveryScore.map { score in
            WhoopRecovery(
                cycleId: index + 1,
                sleepId: "noop-\(row.day)",
                userId: 0,
                createdAt: "\(row.day)T08:00:00Z",
                updatedAt: "\(row.day)T08:00:00Z",
                scoreState: .scored,
                score: WhoopRecoveryScore(
                    userCalibrating: false,
                    recoveryScore: score,
                    restingHeartRate: row.restingHeartRate,
                    hrvRmssdMilli: row.hrvRmssd,
                    spo2Percentage: row.spo2Percent,
                    skinTempCelsius: row.skinTempCelsius ?? row.skinTempDeviationCelsius
                )
            )
        }

        let cycle: WhoopCycle? = row.effort.map { effort in
            WhoopCycle(
                id: index + 1,
                userId: 0,
                createdAt: "\(row.day)T00:00:00Z",
                updatedAt: "\(row.day)T23:59:59Z",
                start: "\(row.day)T00:00:00Z",
                end: "\(row.day)T23:59:59Z",
                timezoneOffset: "+00:00",
                scoreState: .scored,
                score: WhoopCycleScore(strain: effort, kilojoules: 0, averageHeartRate: 0, maxHeartRate: 0)
            )
        }

        let sleep: WhoopSleep? = {
            guard let minutes = row.sleepMinutes, minutes > 0 else { return nil }
            let milli = Int(minutes * 60_000)
            let hasStages = row.deepMinutes != nil || row.remMinutes != nil || row.lightMinutes != nil
            let deep = Int((row.deepMinutes ?? 0) * 60_000)
            let rem = Int((row.remMinutes ?? 0) * 60_000)
            let lightMs = row.lightMinutes.map { Int($0 * 60_000) } ?? (hasStages ? 0 : milli)
            let awake = Int((row.awakeMinutes ?? 0) * 60_000)
            let performance = row.restScore ?? row.sleepEfficiency
            let stages = WhoopSleepStageSummary(
                totalInBedTimeMilli: milli + awake,
                totalAwakeTimeMilli: awake,
                totalNoDataTimeMilli: 0,
                totalLightSleepTimeMilli: lightMs,
                totalSlowWaveSleepTimeMilli: deep,
                totalRemSleepTimeMilli: rem,
                sleepCycleCount: 0,
                disturbanceCount: row.sleepDisturbances ?? 0
            )
            let needed = WhoopSleepNeeded(
                baselineMilli: 0,
                needFromSleepDebtMilli: row.sleepDebtMinutes.map { Int($0 * 60_000) } ?? 0,
                needFromRecentStrainMilli: 0,
                needFromRecentNapMilli: 0
            )
            let score = WhoopSleepScore(
                stageSummary: stages,
                sleepNeeded: needed,
                respiratoryRate: row.respiratoryRate,
                sleepPerformancePercentage: performance,
                sleepConsistencyPercentage: nil,
                sleepEfficiencyPercentage: row.sleepEfficiency
            )
            return WhoopSleep(
                id: "noop-sleep-\(row.day)",
                cycleId: index + 1,
                userId: 0,
                createdAt: "\(row.day)T22:00:00Z",
                updatedAt: "\(row.day)T08:00:00Z",
                start: "\(row.day)T22:00:00Z",
                end: "\(row.day)T08:00:00Z",
                timezoneOffset: "+00:00",
                nap: false,
                scoreState: .scored,
                score: score
            )
        }()

        let sleepDuration = sleep.map { sleepMillis($0) } ?? 0
        let sleepNeeded = sleep?.score?.sleepNeeded.totalNeededMilli ?? 0
        let debtMilli = Int((row.sleepDebtMinutes ?? 0) * 60_000)

        return DaySummary(
            date: row.day,
            cycleId: index + 1,
            recovery: recovery,
            cycle: cycle,
            sleep: sleep,
            naps: [],
            workouts: workouts,
            journal: journal[row.day],
            recoveryZone: zone,
            strainTarget: target,
            sleepDurationMilli: sleepDuration,
            sleepNeededMilli: sleepNeeded,
            sleepDebtMilli: debtMilli,
            caloriesBurned: row.activeKcal.map { Int($0.rounded()) } ?? 0
        )
    }

    private static func effortTarget(for recovery: Double) -> StrainTarget {
        let raw = NoopAnalyticsEngine.strainTarget(for: recovery)
        return StrainTarget(
            min: CoachEffortFormat.fromWhoopScale(raw.min),
            max: CoachEffortFormat.fromWhoopScale(raw.max),
            labelFr: raw.labelFr
        )
    }

    private static func sleepMillis(_ sleep: WhoopSleep) -> Int {
        let score = sleep.score?.stageSummary
        let asleep = (score?.totalLightSleepTimeMilli ?? 0)
            + (score?.totalSlowWaveSleepTimeMilli ?? 0)
            + (score?.totalRemSleepTimeMilli ?? 0)
        return max(0, asleep)
    }

    private static func computeBaselines(from days: [DaySummary]) -> BaselineMetrics {
        let window = Array(days.suffix(30))
        let recoveries = window.compactMap { $0.recovery?.score?.recoveryScore }
        let strains = window.compactMap { $0.cycle?.score?.strain }
        let hrvs = window.compactMap { $0.recovery?.score?.hrvRmssdMilli }
        let rhrs = window.compactMap { $0.recovery?.score?.restingHeartRate }
        func mean(_ values: [Double], fallback: Double = 0) -> Double {
            values.isEmpty ? fallback : values.reduce(0, +) / Double(values.count)
        }
        return BaselineMetrics(
            avgRecovery: mean(recoveries, fallback: 0),
            avgStrain: mean(strains, fallback: 0),
            avgHrv: mean(hrvs, fallback: 0),
            avgRhr: mean(rhrs, fallback: 0),
            avgSleepPerformance: mean(window.compactMap { $0.sleep?.score?.sleepPerformancePercentage }, fallback: 0),
            avgSleepHours: mean(window.map { Double($0.sleepDurationMilli) / 3_600_000.0 }),
            avgRespiratoryRate: mean(window.compactMap { $0.sleep?.score?.respiratoryRate }),
            avgSpo2: mean(window.compactMap { $0.recovery?.score?.spo2Percentage }),
            avgSkinTemp: mean(window.compactMap { $0.recovery?.score?.skinTempCelsius }),
            hrvStdDev: 0,
            rhrStdDev: 0
        )
    }
}