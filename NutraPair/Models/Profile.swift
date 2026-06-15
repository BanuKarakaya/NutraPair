import Foundation

struct Profile: Codable, Identifiable, Equatable {
    let id: UUID
    var displayName: String
    var avatarUrl: String?
    var currentStreak: Int
    var lastStreakDay: String?
    var totalCompletions: Int
    var timezone: String
    var friendCode: String
    let createdAt: String

    enum CodingKeys: String, CodingKey {
        case id
        case displayName = "display_name"
        case avatarUrl = "avatar_url"
        case currentStreak = "current_streak"
        case lastStreakDay = "last_streak_day"
        case totalCompletions = "total_completions"
        case timezone
        case friendCode = "friend_code"
        case createdAt = "created_at"
    }
}
