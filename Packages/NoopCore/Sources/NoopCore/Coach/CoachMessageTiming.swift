import Foundation

public enum CoachMessageTiming {
    /// Local wall-clock time from `messageTime` on calendar day `day` (`yyyy-MM-dd`).
    public static func caffeineLogTime(day: String, messageTime: Date, calendar: Calendar = .current) -> Date {
        let parts = day.split(separator: "-")
        guard parts.count == 3,
              let year = Int(parts[0]), let month = Int(parts[1]), let dayOfMonth = Int(parts[2]) else {
            return messageTime
        }
        let time = calendar.dateComponents([.hour, .minute, .second], from: messageTime)
        var merged = DateComponents()
        merged.calendar = calendar
        merged.timeZone = calendar.timeZone
        merged.year = year
        merged.month = month
        merged.day = dayOfMonth
        merged.hour = time.hour
        merged.minute = time.minute
        merged.second = time.second
        return calendar.date(from: merged) ?? messageTime
    }
}