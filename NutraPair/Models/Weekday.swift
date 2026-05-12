import Foundation

enum Weekday: Int, CaseIterable, Codable {
    case sun = 0, mon, tue, wed, thu, fri, sat

    var shortLabel: String {
        switch self {
        case .sun: return "S"
        case .mon: return "M"
        case .tue: return "T"
        case .wed: return "W"
        case .thu: return "T"
        case .fri: return "F"
        case .sat: return "S"
        }
    }

    var fullName: String {
        switch self {
        case .sun: return "Sunday"
        case .mon: return "Monday"
        case .tue: return "Tuesday"
        case .wed: return "Wednesday"
        case .thu: return "Thursday"
        case .fri: return "Friday"
        case .sat: return "Saturday"
        }
    }

    static func from(date: Date, calendar: Calendar = .current) -> Weekday {
        let weekdayComponent = calendar.component(.weekday, from: date)
        // Calendar.weekday is 1...7 with 1 = Sunday; our enum is 0...6 with 0 = Sunday.
        return Weekday(rawValue: weekdayComponent - 1) ?? .sun
    }
}
