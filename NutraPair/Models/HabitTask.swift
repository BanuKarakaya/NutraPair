import Foundation

struct HabitTask: Codable, Identifiable, Hashable, Equatable {
    let id: UUID
    let userId: UUID
    var name: String
    var emoji: String?
    var weekdays: [Int]
    var isArchived: Bool
    let createdAt: String

    enum CodingKeys: String, CodingKey {
        case id
        case userId = "user_id"
        case name
        case emoji
        case weekdays
        case isArchived = "is_archived"
        case createdAt = "created_at"
    }

    func isScheduled(on weekday: Weekday) -> Bool {
        weekdays.contains(weekday.rawValue)
    }

    var weekdaysSet: Set<Weekday> {
        Set(weekdays.compactMap { Weekday(rawValue: $0) })
    }
}
