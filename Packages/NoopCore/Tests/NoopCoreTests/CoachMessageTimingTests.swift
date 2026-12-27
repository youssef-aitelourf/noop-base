import XCTest
@testable import NoopCore

final class CoachMessageTimingTests: XCTestCase {
    func testCaffeineUsesMessageClockNotMidnightUTC() throws {
        var paris = Calendar(identifier: .gregorian)
        paris.timeZone = try XCTUnwrap(TimeZone(identifier: "Europe/Paris"))
        var message = DateComponents(calendar: paris, timeZone: paris.timeZone, year: 2026, month: 12, day: 27, hour: 15, minute: 0)
        let messageTime = try XCTUnwrap(paris.date(from: message))
        let logged = CoachMessageTiming.caffeineLogTime(day: "2026-12-27", messageTime: messageTime, calendar: paris)
        XCTAssertEqual(paris.component(.hour, from: logged), 15)
        XCTAssertEqual(paris.component(.day, from: logged), 27)
    }

    func testCaffeineDayStaysLocalWestOfUTC() throws {
        var eastern = Calendar(identifier: .gregorian)
        eastern.timeZone = try XCTUnwrap(TimeZone(identifier: "America/New_York"))
        var message = DateComponents(
            calendar: eastern, timeZone: eastern.timeZone, year: 2026, month: 12, day: 27, hour: 15, minute: 0
        )
        let messageTime = try XCTUnwrap(eastern.date(from: message))
        let logged = CoachMessageTiming.caffeineLogTime(day: "2026-12-27", messageTime: messageTime, calendar: eastern)
        XCTAssertEqual(eastern.component(.hour, from: logged), 15)
        XCTAssertEqual(eastern.component(.day, from: logged), 27)
    }
}