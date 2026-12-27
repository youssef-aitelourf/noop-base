import Foundation
import HealthKit
import NoopCore

/// Meal and weight writes to Apple Health stay off in the trial build (step 7 turns them on).
@MainActor
final class NutritionHealthWriteController {
    static let shared = NutritionHealthWriteController()

  /// UserDefaults key; default false so trial builds never write nutrition samples.
    static let enabledKey = "noop.healthKitNutritionWriteEnabled"

    private let healthStore = HKHealthStore()
    private(set) var writeAuthorizationRequests = 0
    private(set) var writeSampleCalls = 0

    var isEnabled: Bool {
        UserDefaults.standard.bool(forKey: Self.enabledKey)
    }

    func resetTestCounters() {
        writeAuthorizationRequests = 0
        writeSampleCalls = 0
    }

    func entrySaved(_ entry: NutritionEntry) async {
        guard isEnabled else { return }
        await writeNutrition(HealthKitSyncLogic.nutritionPayload(for: entry))
    }

    func weightSaved(kilograms: Double, on day: String) async {
        guard isEnabled else { return }
        guard WeightLog.validRange.contains(kilograms) else { return }
        let date = HealthKitSyncLogic.weightSampleDate(for: day)
        let type = HKQuantityType(.bodyMass)
        let quantity = HKQuantity(unit: .gramUnit(with: .kilo), doubleValue: kilograms)
        let sample = HKQuantitySample(
            type: type, quantity: quantity, start: date, end: date,
            metadata: [HKMetadataKeySyncIdentifier: HealthKitSyncLogic.weightSyncIdentifier(for: day)]
        )
        await save(samples: [sample], types: [type])
    }

    private func writeNutrition(_ payload: HealthKitNutritionPayload) async {
        let start = payload.date
        let end = start.addingTimeInterval(60)
        var samples: [HKSample] = []
        var types: Set<HKSampleType> = []
        if payload.kcal > 0, let type = HKQuantityType.quantityType(forIdentifier: .dietaryEnergyConsumed) {
            samples.append(HKQuantitySample(
                type: type, quantity: .init(unit: .kilocalorie(), doubleValue: payload.kcal),
                start: start, end: end,
                metadata: [HKMetadataKeySyncIdentifier: payload.syncIdentifier(nutrient: "kcal")]
            ))
            types.insert(type)
        }
        if payload.proteinGrams > 0, let type = HKQuantityType.quantityType(forIdentifier: .dietaryProtein) {
            samples.append(HKQuantitySample(
                type: type, quantity: .init(unit: .gram(), doubleValue: payload.proteinGrams),
                start: start, end: end,
                metadata: [HKMetadataKeySyncIdentifier: payload.syncIdentifier(nutrient: "protein")]
            ))
            types.insert(type)
        }
        await save(samples: samples, types: types)
    }

    private func save(samples: [HKSample], types: Set<HKSampleType>) async {
        guard HKHealthStore.isHealthDataAvailable(), !samples.isEmpty else { return }
        writeSampleCalls += samples.count
        if types.contains(where: { healthStore.authorizationStatus(for: $0) == .notDetermined }) {
            writeAuthorizationRequests += 1
            try? await healthStore.requestAuthorization(toShare: types, read: [])
        }
        try? await healthStore.save(samples)
    }
}