import Foundation

struct CompletionDayCount: Codable {
    let localDate: String
    let completionCount: Int

    enum CodingKeys: String, CodingKey {
        case localDate = "local_date"
        case completionCount = "completion_count"
    }
}
