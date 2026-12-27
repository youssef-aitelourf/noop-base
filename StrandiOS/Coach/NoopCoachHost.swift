#if os(iOS)
import Foundation
import NoopCore
import StrandAnalytics
import WhoopStore

/// Collects on-device NOOP + nutrition data for `NoopRepositoryCoachBridge`. Missing values stay nil.
@MainActor
enum NoopCoachHost {
    static func bridgeInput(
        repo: Repository,
        nutrition: NoopNutritionAppState,
        selectedDay: String,
        stressIndex: Double?
    ) async -> NoopCoachBridgeInput {
        let metrics = repo.days
        let credited = metrics.map { metric in
            (day: metric.day, totalSleepMin: metric.totalSleepMin.flatMap { $0 > 0 ? $0 : nil })
        }
        let debtByDay = Dictionary(
            uniqueKeysWithValues: SleepDebt.debtSeries(series: credited).map { ($0.day, $0.value) }
        )

        var rows: [NoopCoachDailyRow] = metrics.map { metric in
            NoopCoachDailyRow(
                day: metric.day,
                recovery: metric.recovery,
                effort: metric.strain,
                hrvRmssd: metric.avgHrv,
                restingHeartRate: metric.restingHr.map(Double.init),
                sleepMinutes: metric.totalSleepMin,
                sleepEfficiency: metric.efficiency.map { $0 * 100 },
                deepMinutes: metric.deepMin,
                remMinutes: metric.remMin,
                lightMinutes: metric.lightMin,
                sleepDisturbances: metric.disturbances,
                respiratoryRate: metric.respRateBpm,
                spo2Percent: metric.spo2Pct,
                skinTempCelsius: metric.skinTempC,
                skinTempDeviationCelsius: metric.skinTempDevC,
                sleepDebtMinutes: debtByDay[metric.day],
                activeKcal: metric.activeKcalEst,
                steps: metric.steps
            )
        }
        if rows.isEmpty {
            rows = [NoopCoachDailyRow(day: selectedDay)]
        }

        let journalRows = await repo.journalEntries()
        let grouped = Dictionary(grouping: journalRows, by: \.day)
        var journal: [String: NoopCore.JournalEntry] = [:]
        for (day, entries) in grouped {
            var habits: [HabitKey: Bool] = [:]
            var notes = ""
            for entry in entries {
                if let key = HabitJournalBridge.habit(forJournalQuestion: entry.question)
                    ?? HabitKey(rawValue: entry.question) {
                    habits[key] = entry.answeredYes
                }
                if entry.question == "notes", let text = entry.notes, !text.isEmpty {
                    notes = text
                } else if let text = entry.notes, !text.isEmpty, notes.isEmpty {
                    notes = text
                }
            }
            journal[day] = NoopCore.JournalEntry(date: day, habits: habits, notes: notes, updatedAt: "")
        }

        let workoutRows = await repo.workoutRows(days: 90)
        var workoutsByDay: [String: [WhoopWorkout]] = [:]
        for row in workoutRows {
            let start = Date(timeIntervalSince1970: TimeInterval(row.startTs))
            let day = LocalDay.key(for: start)
            workoutsByDay[day, default: []].append(whoopWorkout(from: row))
        }

        let analysis = ReadinessEngine.evaluateWithTrainingLoad(days: metrics, today: selectedDay)
        let load = analysis.trainingLoad

        return NoopCoachBridgeInput(
            rows: rows,
            journal: journal,
            workoutsByDay: workoutsByDay,
            trainingLoadAcute: load.atl,
            trainingLoadChronic: load.ctl,
            trainingLoadTSB: load.tsb,
            stressIndex: stressIndex
        )
    }

    static func nutritionContext(from nutrition: NoopNutritionAppState, day: String) async -> CoachNutritionContext? {
        guard nutrition.nutrition.isConnected, !nutrition.nutrition.needsPassword else { return nil }
        let today = LocalDay.today
        let totals = try? await nutrition.nutrition.recentTotals()
        let targets = nutrition.nutrition.goal(on: day)?.targets
        let days = totals ?? []
        let todayEntries = nutrition.nutrition.days[day]?.entries ?? []
        let burned = nutrition.energyBurned(on: day)
        let weight = WeightLog.value(on: day, in: nutrition.weights)
        return CoachNutritionContext(
            today: today,
            targets: targets,
            days: days,
            todayEntries: todayEntries,
            burnedToday: burned,
            weightKilograms: weight
        )
    }

    static func phoneData(from nutrition: NoopNutritionAppState) -> CoachPhoneData {
        CoachPhoneData(
            days: [:],
            steps: nutrition.stepsByDay,
            weights: nutrition.weights,
            sessions: nutrition.sessions
        ).recent(today: LocalDay.today)
    }

    static func coachVisualData(
        bridge: NoopCoachBridgeInput,
        phone: CoachPhoneData,
        selectedDay: String,
        nutrition: CoachNutritionContext?
    ) -> CoachVisualData {
        var mealsByDay: [String: Nutrients] = [:]
        for day in nutrition?.days ?? [] where day.entryCount > 0 {
            mealsByDay[day.date] = day.totals
        }
        if let nutrition, !nutrition.todayEntries.isEmpty {
            mealsByDay[nutrition.today] = NutritionDay(date: nutrition.today, entries: nutrition.todayEntries).totals
        }
        let rowByDay = Dictionary(uniqueKeysWithValues: bridge.rows.map { ($0.day, $0) })

        var data = CoachVisualData()
        for metric in CoachMetric.allCases {
            data.series[metric] = TrendSeries.points(ending: selectedDay, count: 30) { day in
                value(for: metric, day: day, rowByDay: rowByDay, phone: phone, mealsByDay: mealsByDay)
            }
            if let range = usualRange(for: metric, series: data.series[metric] ?? []) {
                data.ranges[metric] = range
            }
        }
        if selectedDay >= nutrition?.today ?? selectedDay {
            data.eatenToday = mealsByDay[nutrition?.today ?? selectedDay]
            data.targets = nutrition?.targets
        }
        return data
    }

    private static func value(
        for metric: CoachMetric,
        day: String,
        rowByDay: [String: NoopCoachDailyRow],
        phone: CoachPhoneData,
        mealsByDay: [String: Nutrients]
    ) -> Double? {
        let row = rowByDay[day]
        switch metric {
        case .recovery: return row?.recovery
        case .strain: return row?.effort
        case .sleep: return row?.sleepMinutes
        case .hrv: return row?.hrvRmssd
        case .rhr: return row?.restingHeartRate
        case .spo2: return row?.spo2Percent
        case .respiratory: return row?.respiratoryRate
        case .steps: return row?.steps.map(Double.init) ?? phone.steps[day].map(Double.init)
        case .weight: return phone.weights.last(where: { $0.date <= day })?.kilograms
        case .skinTemperature: return row?.skinTempCelsius ?? row?.skinTempDeviationCelsius
        case .burned: return row?.activeKcal
        case .eaten: return mealsByDay[day]?.kcal
        case .protein: return mealsByDay[day]?.protein
        case .fat: return mealsByDay[day]?.fat
        case .netCarbs: return mealsByDay[day]?.netCarbs
        }
    }

    private static func usualRange(for metric: CoachMetric, series: [TrendPoint]) -> ClosedRange<Double>? {
        let values = series.compactMap(\.value)
        guard values.count >= 5 else { return nil }
        let sorted = values.sorted()
        let low = sorted[sorted.count / 4]
        let high = sorted[(sorted.count * 3) / 4]
        guard high > low else { return nil }
        return low ... high
    }

    private static func whoopWorkout(from row: WorkoutRow) -> WhoopWorkout {
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime]
        let start = Date(timeIntervalSince1970: TimeInterval(row.startTs))
        let end = Date(timeIntervalSince1970: TimeInterval(row.endTs))
        let startS = iso.string(from: start)
        let endS = iso.string(from: end)
        let durationMilli = max(0, (row.endTs - row.startTs) * 1000)
        let score: WhoopWorkoutScore? = if let strain = row.strain, let avg = row.avgHr {
            WhoopWorkoutScore(
                strain: strain,
                averageHeartRate: avg,
                maxHeartRate: row.maxHr ?? avg,
                kilojoules: (row.energyKcal ?? 0) * 4.184,
                percentRecorded: 100,
                zoneDurations: WhoopZoneDurations(
                    zoneZeroMilli: 0,
                    zoneOneMilli: durationMilli,
                    zoneTwoMilli: 0,
                    zoneThreeMilli: 0,
                    zoneFourMilli: 0,
                    zoneFiveMilli: 0
                )
            )
        } else {
            nil
        }
        return WhoopWorkout(
            id: "noop-w-\(row.startTs)-\(row.sport)",
            userId: 0,
            createdAt: startS,
            updatedAt: endS,
            start: startS,
            end: endS,
            timezoneOffset: "+00:00",
            sportId: 0,
            sportName: row.sport,
            scoreState: score == nil ? .pendingScore : .scored,
            score: score
        )
    }
}
#endif