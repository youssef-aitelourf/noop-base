import HealthKit
import SwiftUI

/// Fills Apple Health of a simulator with known values, as another app would do.
/// Each of the last 7 days: 6,000 steps, weight 80.0 kg + 0.1 per day ago, resting heart rate 52,
/// a night from 23:00 to 07:00 and a 45-minute run at 18:00.
@main
struct HealthSeedApp: App {
    @State private var status = "En cours"
    var body: some Scene {
        WindowGroup { Text(status).task { status = await seed() } }
    }

    func seed() async -> String {
        let store = HKHealthStore()
        let steps = HKQuantityType(.stepCount), weight = HKQuantityType(.bodyMass)
        let resting = HKQuantityType(.restingHeartRate), heart = HKQuantityType(.heartRate)
        let sleep = HKCategoryType(.sleepAnalysis)
        let bpm = HKUnit.count().unitDivided(by: .minute())
        do {
            try await store.requestAuthorization(
                toShare: [steps, weight, resting, heart, sleep, .workoutType()], read: [])
            // What an earlier run wrote would add up. An app can only delete its own samples.
            for type in [steps, weight, resting, heart, sleep, .workoutType()] as [HKSampleType] {
                _ = try? await store.deleteObjects(of: type, predicate: HKQuery.predicateForObjects(from: .default()))
            }
            let calendar = Calendar.current
            let today = calendar.startOfDay(for: Date())
            var samples: [HKSample] = []
            func add(_ type: HKQuantityType, _ unit: HKUnit, _ value: Double, _ start: Date, _ seconds: Double = 0) {
                let end = start.addingTimeInterval(seconds)
                guard end <= Date() else { return }
                samples.append(HKQuantitySample(type: type, quantity: .init(unit: unit, doubleValue: value), start: start, end: end))
            }
            for ago in 0..<7 {
                let day = calendar.date(byAdding: .day, value: -ago, to: today)!
                func at(_ hour: Double) -> Date { day.addingTimeInterval(hour * 3600) }
                // Between midnight and 1:00 so that today's total is whole whatever the time.
                for slot in 0..<6 { add(steps, .count(), 1000, at(Double(slot) / 6), 300) }
                add(weight, .gramUnit(with: .kilo), 80 + Double(ago) / 10, at(0.5))
                add(resting, bpm, 52, at(0.5))
                let stages: [(HKCategoryValueSleepAnalysis, Double, Double)] = [
                    (.asleepCore, -1, 1), (.asleepDeep, 1, 2.5), (.asleepCore, 2.5, 5), (.asleepREM, 5, 7),
                ]
                for (stage, from, to) in stages where at(to) <= Date() {
                    samples.append(HKCategorySample(type: sleep, value: stage.rawValue, start: at(from), end: at(to)))
                }
                for minute in 0..<45 { add(heart, bpm, 150, at(18 + Double(minute) / 60)) }
                if at(18.75) <= Date() {
                    let configuration = HKWorkoutConfiguration()
                    configuration.activityType = .running
                    let builder = HKWorkoutBuilder(healthStore: store, configuration: configuration, device: nil)
                    try await builder.beginCollection(at: at(18))
                    try await builder.endCollection(at: at(18.75))
                    _ = try await builder.finishWorkout()
                }
            }
            try await store.save(samples)
            return "Terminé"
        } catch {
            return "Erreur : \(error.localizedDescription)"
        }
    }
}
