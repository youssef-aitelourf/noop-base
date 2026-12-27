import XCTest
import WhoopStore
@testable import Strand

/// Sleep tab must not blank when the only sleep source is Apple Health (daily metrics without a strap).
final class SleepAppleHealthOnlyTests: XCTestCase {
    func testSleepModelBuildsWhenOnlyAppleHealthSessionsExist() {
        let wake = Int(Fixtures.utc(2026, 3, 12, 7, 0, 0).timeIntervalSince1970)
        let onset = wake - 8 * 3600
        let stages = "{\"light\":300,\"deep\":60,\"rem\":45,\"awake\":15}"
        let session = CachedSleepSession(
            startTs: onset, endTs: wake, efficiency: 0.9, restingHr: nil, avgHrv: nil, stagesJSON: stages
        )
        let day = DailyMetric(
            day: "2026-03-12", totalSleepMin: 420, efficiency: nil, deepMin: nil, remMin: nil, lightMin: nil,
            disturbances: nil, restingHr: nil, avgHrv: nil, recovery: nil, strain: nil, exerciseCount: nil
        )
        let model = SleepModel.build(SleepModelInputs(
            days: [day],
            sleeps: [session],
            allSessions: [session],
            importedSleep: [:],
            habitualMidsleepSec: nil,
            motionByStart: [:]
        ))
        XCTAssertNotNil(model, "Apple Health nights must populate the Sleep tab")
        XCTAssertGreaterThan(model?.night.stages.asleep ?? 0, 0)
    }
}

private enum Fixtures {
    static func utc(_ y: Int, _ m: Int, _ d: Int, _ h: Int, _ min: Int, _ s: Int) -> Date {
        var c = DateComponents()
        c.calendar = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")
        c.year = y; c.month = m; c.day = d; c.hour = h; c.minute = min; c.second = s
        return c.date!
    }
}