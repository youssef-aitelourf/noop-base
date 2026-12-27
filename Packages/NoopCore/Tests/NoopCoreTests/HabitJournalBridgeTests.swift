import XCTest
@testable import NoopCore

final class HabitJournalBridgeTests: XCTestCase {
    func testAlcoholMapsBothWays() {
        XCTAssertEqual(HabitJournalBridge.journalQuestion(for: .alcohol), "Did you drink any alcohol?")
        XCTAssertEqual(HabitJournalBridge.habit(forJournalQuestion: "Did you drink any alcohol?"), .alcohol)
        XCTAssertEqual(HabitJournalBridge.habit(forJournalQuestion: "DID YOU DRINK ANY ALCOHOL?"), .alcohol)
    }

    func testUnmappedHabitHasNoJournalQuestion() {
        XCTAssertNil(HabitJournalBridge.journalQuestion(for: .hydration))
        XCTAssertNil(HabitJournalBridge.journalQuestion(for: .meditation))
    }
}