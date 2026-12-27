import Foundation

public enum CoachMessageTiming {
    /// Local wall-clock time from `messageTime` on calendar day `day` (`yyyy-MM-dd`).
    public static func caffeineLogTime(day: String, messageTime: Date, calendar: Calendar = .current) -> Date {
        guard let anchor = try? Date(day, strategy: .iso8601.year().month().day()) else { return messageTime }
        let time = calendar.dateComponents([.hour, .minute, .second], from: messageTime)
        var merged = calendar.dateComponents(in: calendar.timeZone, from: anchor)
        merged.hour = time.hour
        merged.minute = time.minute
        merged.second = time.second
        return calendar.date(from: merged) ?? messageTime
    }
}