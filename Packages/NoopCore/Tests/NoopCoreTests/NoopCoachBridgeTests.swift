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
        let lines = NoopRepositoryCoachBridge.supplementalLines(for: input, day: "2026-12-27")
        XCTAssertTrue(lines.joined().contains("non mesurée"))
    }
}