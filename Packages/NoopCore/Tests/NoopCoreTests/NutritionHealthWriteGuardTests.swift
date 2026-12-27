import XCTest
@testable import NoopCore

final class NutritionHealthWriteGuardTests: XCTestCase {
    func testTrialFlagOffByDefault() {
        let key = "noop.healthKitNutritionWriteEnabled"
        let defaults = UserDefaults.standard
        let prior = defaults.object(forKey: key)
        defer {
            if let prior { defaults.set(prior, forKey: key) } else { defaults.removeObject(forKey: key) }
        }
        defaults.removeObject(forKey: key)
        XCTAssertFalse(defaults.bool(forKey: key))
    }

    func testOwnWriteDietarySyncIdentifiersAreSkippedOnImport() {
        XCTAssertTrue(HealthKitSyncLogic.isNoopAuthoredSyncIdentifier("noop-entry-abc-kcal"))
        XCTAssertTrue(HealthKitSyncLogic.isNoopAuthoredSyncIdentifier("noop-weight-2026-01-02"))
        XCTAssertFalse(HealthKitSyncLogic.isNoopAuthoredSyncIdentifier("other-app-1"))
    }

    func testEnergyMeasuredDoesNotDoubleCountSessionSport() {
        let session = ManualSession(date: "2026-01-01", sportId: 0, start: Date(), minutes: 60, steps: 0)
        let sport = EnergyExpenditure.kilocalories(of: session, kilograms: 80)
        let measured = EnergyExpenditure.measured(cycleKilojoules: sport * 4.184, workoutKilojoules: [sport * 4.184])
        XCTAssertEqual(measured?.total ?? 0, sport, accuracy: 0.5)
    }
}