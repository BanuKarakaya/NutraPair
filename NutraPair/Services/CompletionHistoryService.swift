import Foundation
import Supabase

final class CompletionHistoryService {
    static let shared = CompletionHistoryService()
    private init() {}

    struct Params: Encodable { let p_days: Int }

    /// Returns a dictionary keyed by `startOfDay` Date → completion count for that day.
    /// Days with no completions are absent from the result; the heatmap treats missing keys as 0.
    func fetchHistory(days: Int = 90) async throws -> [Date: Int] {
        let rows: [CompletionDayCount] = try await SupabaseService.shared.client
            .rpc("completion_history", params: Params(p_days: days))
            .execute()
            .value

        let formatter = DateFormatter()
        formatter.calendar = DateProvider.calendar
        formatter.timeZone = .current
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"

        var result: [Date: Int] = [:]
        for row in rows {
            guard let date = formatter.date(from: row.localDate) else { continue }
            let key = DateProvider.calendar.startOfDay(for: date)
            result[key] = row.completionCount
        }
        return result
    }
}
