import Foundation

enum DateProvider {
    static var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = .current
        return c
    }

    static func startOfDay(_ date: Date = .init()) -> Date {
        calendar.startOfDay(for: date)
    }

    /// "yyyy-MM-dd" in the user's current timezone — used for Supabase `local_date` columns.
    static func localDateString(_ date: Date = .init()) -> String {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.timeZone = .current
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    static func weekday(of date: Date = .init()) -> Weekday {
        Weekday.from(date: date, calendar: calendar)
    }
}
