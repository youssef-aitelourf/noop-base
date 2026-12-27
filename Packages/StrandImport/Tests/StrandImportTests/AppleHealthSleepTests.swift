import XCTest
@testable import StrandImport

final class AppleHealthSleepTests: XCTestCase {
    private func sleep(
        _ stage: SleepStage, from start: Date, to end: Date, offset: Int = 0
    ) -> SleepStageInterval {
        SleepStageInterval(stage: stage, start: start, end: end, tzOffsetMin: offset, sourceName: "Test")
    }

    /// A night that crosses local midnight must credit the whole asleep total to the wake day,
    /// not split the pre-midnight segment onto the previous calendar day.
    func testPreMidnightAsleepStaysOnWakeDay() {
        let coreStart = Fixtures.utc(2024, 3, 11, 23, 0, 0)
        let coreEnd = Fixtures.utc(2024, 3, 12, 0, 0, 0)
        let deepEnd = Fixtures.utc(2024, 3, 12, 0, 30, 0)
        let remEnd = Fixtures.utc(2024, 3, 12, 1, 15, 0)
        let intervals = [
            sleep(.asleepCore, from: coreStart, to: coreEnd),
            sleep(.asleepDeep, from: coreEnd, to: deepEnd),
            sleep(.asleepREM, from: deepEnd, to: remEnd),
        ]
        let daily = AppleHealthSleep.sleepDaily(intervals)
        XCTAssertNil(daily["2024-03-11"], "pre-midnight minutes must not land on the previous day")
        XCTAssertEqual(daily["2024-03-12"]?.asleep ?? 0, 135, accuracy: 1e-6)
    }

    func testSameWakeDayNapAddsToNightTotal() {
        let nightStart = Fixtures.utc(2024, 3, 12, 23, 0, 0)
        let nightEnd = Fixtures.utc(2024, 3, 13, 7, 0, 0)
        let napStart = Fixtures.utc(2024, 3, 13, 14, 0, 0)
        let napEnd = Fixtures.utc(2024, 3, 13, 14, 30, 0)
        let daily = AppleHealthSleep.sleepDaily([
            sleep(.asleepCore, from: nightStart, to: nightEnd),
            sleep(.asleepCore, from: napStart, to: napEnd),
        ])
        let row = try! XCTUnwrap(daily["2024-03-13"])
        XCTAssertEqual(row.asleep, 510, accuracy: 1e-6)
    }

    func testInBedBeforeAsleepDoesNotMergeAdjacentNights() {
        let night1InBed = Fixtures.utc(2024, 3, 11, 22, 50, 0)
        let night1AsleepStart = Fixtures.utc(2024, 3, 11, 23, 10, 0)
        let night1End = Fixtures.utc(2024, 3, 12, 6, 50, 0)
        let night2InBed = Fixtures.utc(2024, 3, 12, 22, 50, 0)
        let night2AsleepStart = Fixtures.utc(2024, 3, 12, 23, 10, 0)
        let night2End = Fixtures.utc(2024, 3, 13, 6, 50, 0)
        let daily = AppleHealthSleep.sleepDaily([
            sleep(.inBed, from: night1InBed, to: night1AsleepStart),
            sleep(.asleepCore, from: night1AsleepStart, to: night1End),
            sleep(.inBed, from: night2InBed, to: night2AsleepStart),
            sleep(.asleepCore, from: night2AsleepStart, to: night2End),
        ])
        XCTAssertNotNil(daily["2024-03-12"])
        XCTAssertNotNil(daily["2024-03-13"])
        XCTAssertEqual(daily.keys.count, 2)
    }

    func testSleepSessionsExposeStagesJSONForSleepTab() {
        let start = Fixtures.utc(2024, 3, 12, 23, 0, 0)
        let end = Fixtures.utc(2024, 3, 13, 7, 0, 0)
        let session = AppleHealthSleep.sleepSessions(from: [
            sleep(.asleepCore, from: start, to: end),
        ]).first
        XCTAssertNotNil(session)
        XCTAssertGreaterThan(session!.asleepMin, 0)
        XCTAssertTrue(session!.stagesJSON.contains("\"light\""))
    }
}