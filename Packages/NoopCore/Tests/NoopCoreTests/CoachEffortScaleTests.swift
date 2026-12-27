import XCTest
@testable import NoopCore

final class CoachEffortScaleTests: XCTestCase {
    func testCoachPromptsNeverUseTwentyOneScale() {
        let row = NoopCoachDailyRow(day: "2026-12-27", recovery: 72, effort: 48.5, hrvRmssd: 65)
        let snapshot = NoopRepositoryCoachBridge.buildSnapshot(
            NoopCoachBridgeInput(rows: [row])
        )
        let service = NoopCoachService()
        let prompt = service.buildSystemPrompt(snapshot: snapshot, selectedDate: "2026-12-27")
        XCTAssertFalse(CoachEffortFormat.containsLegacyStrainScale(prompt), prompt)
        XCTAssertTrue(prompt.contains("/ 100"), prompt)
        XCTAssertTrue(prompt.contains("48.5"), prompt)
    }

    func testWaterAndCaffeineActionsParse() {
        let context = CoachActionContext(hasAccount: true)
        let water = CoachActionParser.split(
            "Ok <action>{\"type\":\"water\",\"milliliters\":350}</action>", context: context
        )
        XCTAssertEqual(water.actions, [.logWater(milliliters: 350)])
        let caffeine = CoachActionParser.split(
            "Ok <action>{\"type\":\"caffeine\",\"milligrams\":95}</action>", context: context
        )
        XCTAssertEqual(caffeine.actions, [.logCaffeine(milligrams: 95)])
    }

    func testMissingMetricsAreNotFabricated() {
        let snapshot = NoopRepositoryCoachBridge.buildSnapshot(
            NoopCoachBridgeInput(rows: [NoopCoachDailyRow(day: "2026-12-27")])
        )
        let service = NoopCoachService()
        let prompt = service.buildSystemPrompt(snapshot: snapshot, selectedDate: "2026-12-27")
        XCTAssertTrue(
            prompt.contains("Aucune mesure") || prompt.contains("manque") || prompt.contains("inconnu"),
            prompt
        )
    }
}