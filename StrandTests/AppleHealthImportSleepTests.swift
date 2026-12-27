import XCTest
import StrandImport
@testable import Strand

private enum Fixtures {
    static func utc(_ y: Int, _ m: Int, _ d: Int, _ h: Int, _ min: Int, _ s: Int) -> Date {
        var c = DateComponents()
        c.calendar = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")
        c.year = y; c.month = m; c.day = d; c.hour = h; c.minute = min; c.second = s
        return c.date!
    }
}

final class AppleHealthImportSleepTests: XCTestCase {
    private func interval(_ stage: SleepStage, from: Date, to: Date) -> SleepStageInterval {
        SleepStageInterval(stage: stage, start: from, end: to, tzOffsetMin: 0, sourceName: "Test")
    }

    /// In-bed samples overlap asleep time; efficiency must use the night span, not asleep+awake+inBed.
    func testEfficiencyUsesNightSpanNotOverlappingInBedMinutes() {
        let bed = Fixtures.utc(2024, 6, 1, 22, 50, 0)
        let asleepStart = Fixtures.utc(2024, 6, 1, 23, 10, 0)
        let wake = Fixtures.utc(2024, 6, 2, 6, 50, 0)
        let intervals = [
            interval(.inBed, from: bed, to: wake),
            interval(.asleepCore, from: asleepStart, to: wake),
        ]
        let sessions = AppleHealthImport.sleepSessions(from: intervals)
        XCTAssertEqual(sessions.count, 1)
        let efficiency = sessions[0].efficiency!
        let asleepMin = asleepStart.distance(to: wake) / 60
        let spanMin = bed.distance(to: wake) / 60
        XCTAssertEqual(efficiency, asleepMin / spanMin, accuracy: 0.02)
        XCTAssertGreaterThan(efficiency, 0.85)
    }

    func testEarliestWakeDayFiltersOlderNights() {
        let old = Fixtures.utc(2024, 5, 30, 23, 0, 0)
        let oldWake = Fixtures.utc(2024, 5, 31, 7, 0, 0)
        let recent = Fixtures.utc(2024, 6, 1, 23, 0, 0)
        let recentWake = Fixtures.utc(2024, 6, 2, 7, 0, 0)
        let intervals = [
            interval(.asleepCore, from: old, to: oldWake),
            interval(.asleepCore, from: recent, to: recentWake),
        ]
        let kept = AppleHealthImport.sleepSessions(from: intervals, earliestWakeDay: "2024-06-01")
        XCTAssertEqual(kept.count, 1)
        XCTAssertEqual(kept[0].endTs, Int(recentWake.timeIntervalSince1970))
    }
}