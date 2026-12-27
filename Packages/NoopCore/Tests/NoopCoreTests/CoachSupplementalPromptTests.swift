import XCTest
@testable import NoopCore

final class CoachSupplementalPromptTests: XCTestCase {
    func testSupplementalLinesReachRealDataPrompt() {
        let input = NoopCoachBridgeInput(
            rows: [NoopCoachDailyRow(day: "2026-12-27", sleepDebtMinutes: 45)],
            trainingLoadAcute: 12,
            stressIndex: 180
        )
        let snapshot = NoopRepositoryCoachBridge.buildSnapshot(input)
        let service = NoopCoachService()
        let telemetry = CoachTelemetryBuilder.build(snapshot: snapshot, selectedDate: "2026-12-27", athleteMemory: [])
        let supplemental = NoopRepositoryCoachBridge.supplementalLines(for: input, day: "2026-12-27")
        let prompt = service.realDataPrompt(
            snapshot: snapshot, selectedDate: "2026-12-27", telemetry: telemetry, phone: CoachPhoneData(), supplemental: supplemental
        )
        XCTAssertTrue(prompt.contains("CHARGE, STRESS ET DETTE"))
        XCTAssertTrue(prompt.contains("Stress (SI) : 180"))
        XCTAssertTrue(prompt.contains("Dette de sommeil : 45 min"))
    }
}