import Foundation

struct TaskCompletion: Codable, Identifiable, Equatable {
    let id: UUID
    let taskId: UUID
    let userId: UUID
    let localDate: String
    let completedAt: String

    enum CodingKeys: String, CodingKey {
        case id
        case taskId = "task_id"
        case userId = "user_id"
        case localDate = "local_date"
        case completedAt = "completed_at"
    }
}
