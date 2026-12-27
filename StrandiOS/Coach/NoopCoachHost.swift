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
                if let key = HabitKey.allCases.first(where: { $0.rawValue == entry.question }) {
                    habits[key] = entry.answeredYes
                }
                if let text = entry.notes, !text.isEmpty { notes = text }
            }
            journal[day] = NoopCore.JournalEntry(date: day, habits: habits, notes: notes, updatedAt: "")
        }

        let analysis = ReadinessEngine.evaluateWithTrainingLoad(days: metrics, today: selectedDay)
        let load = analysis.trainingLoad

        return NoopCoachBridgeInput(
            rows: rows,
            journal: journal,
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
        let targets = nutrition.nutrition.goal(on: day)?.targets ?? .initial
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
}
#endif