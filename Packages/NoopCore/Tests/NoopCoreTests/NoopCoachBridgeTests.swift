import XCTest
@testable import NoopCore

final class NoopCoachBridgeTests: XCTestCase {
    func testBridgePreservesEffortOnHundredScale() {
        let input = NoopCoachBridgeInput(
            rows: [
                NoopCoachDailyRow(day: "2026-12-26", recovery: 80, effort: 22),
                NoopCoachDailyRow(day: "2026-12-27", recovery: 55, effort: 61.2),
            ]
        )
        let snapshot = NoopRepositoryCoachBridge.buildSnapshot(input)
        let day = snapshot.days.first { $0.date == "2026-12-27" }
        XCTAssertEqual(day?.cycle?.score?.strain, 61.2)
        let lines = NoopRepositoryCoachBridge.supplementalLines(
            for: NoopCoachBridgeInput(rows: input.rows, stressIndex: 42), day: "2026-12-27"
        )
        XCTAssertTrue(lines.joined().contains("Stress (SI) : 42"))
    }

    func testSparseSleepRowDoesNotInventRestingHrOrSleepScores() throws {
        let input = NoopCoachBridgeInput(rows: [
            NoopCoachDailyRow(
                day: "2026-12-27", recovery: 72, sleepMinutes: 450, awakeMinutes: 30, sleepDebtMinutes: 90
            ),
        ])
        let snapshot = NoopRepositoryCoachBridge.buildSnapshot(input)
        let day = try XCTUnwrap(snapshot.days.first { $0.date == "2026-12-27" })
        XCTAssertNil(day.recovery?.score?.restingHeartRate)
        XCTAssertNil(day.sleep?.score?.sleepPerformancePercentage)
        XCTAssertNil(day.sleep?.score?.sleepEfficiencyPercentage)
        XCTAssertEqual(day.sleepNeededMilli, 0)
        XCTAssertGreaterThan(day.sleepDebtMilli, 0)

        let service = NoopCoachService()
        let telemetry = CoachTelemetryBuilder.build(
            snapshot: snapshot, selectedDate: "2026-12-27", athleteMemory: [], phone: nil
        )
        let prompt = service.realDataPrompt(
            snapshot: snapshot, selectedDate: "2026-12-27", telemetry: telemetry, phone: CoachPhoneData()
        )
        let physiology = service.buildSystemPrompt(snapshot: snapshot, selectedDate: "2026-12-27")
        XCTAssertFalse(prompt.contains("FC repos : 0"))
        XCTAssertFalse(prompt.contains("performance 0%"))
        XCTAssertFalse(prompt.contains("efficacité 0.0%"))
        XCTAssertFalse(prompt.contains("requis"))
        XCTAssertFalse(prompt.contains("Stades :"))
        XCTAssertFalse(physiology.contains("))"))
    }
}