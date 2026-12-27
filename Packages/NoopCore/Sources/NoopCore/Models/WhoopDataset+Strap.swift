import Foundation

extension WhoopDataset {
    public var isEmpty: Bool {
        cycles.isEmpty && recoveries.isEmpty && sleeps.isEmpty && workouts.isEmpty
    }

    public func with(source: DataMode, bodyMeasurement: WhoopBodyMeasurement? = nil) -> WhoopDataset {
        WhoopDataset(
            source: source, scenario: scenario, generatedAt: generatedAt, profile: profile,
            bodyMeasurement: bodyMeasurement ?? self.bodyMeasurement,
            cycles: cycles, recoveries: recoveries, sleeps: sleeps, workouts: workouts
        )
    }

    /// My data without any WHOOP measurement.
    public static func noWhoopData(weight: Double? = nil) -> WhoopDataset {
        WhoopDataset(
            source: .phone,
            generatedAt: ISO8601DateFormatter().string(from: Date()),
            profile: WhoopProfile(userId: 0, email: "", firstName: "", lastName: ""),
            bodyMeasurement: WhoopBodyMeasurement(heightMeter: 0, weightKilogram: weight ?? 0, maxHeartRate: 0),
            cycles: [], recoveries: [], sleeps: [], workouts: []
        )
    }

    /// The strap's data, else the account's, else none. Never example data.
    public static func real(strap: WhoopDataset?, account: WhoopDataset?) -> WhoopDataset {
        [strap, account].compactMap { $0 }.first { !$0.isEmpty } ?? noWhoopData()
    }

    /// Scores the strap's samples. Without a weight and a profile there are no calories.
    public static func strap(samples: [BleSensorSample], body: StrapBody, now: Date = Date()) -> WhoopDataset {
        let today = LocalDay.key(for: now)
        let dataset = LocalBiometricScorer.buildDataset(
            from: samples,
            profile: WhoopProfile(userId: 404040, email: "", firstName: "", lastName: ""),
            bodyMeasurement: WhoopBodyMeasurement(
                heightMeter: 0, weightKilogram: body.kilograms ?? 0, maxHeartRate: MaxHeartRate.value(for: body, on: today)
            ),
            energy: HeartRateEnergy(body: body, on: today),
            referenceDate: now
        )
        return dataset.with(
            source: .bluetooth,
            bodyMeasurement: WhoopBodyMeasurement(heightMeter: 0, weightKilogram: body.kilograms ?? 0, maxHeartRate: 0)
        )
    }
}