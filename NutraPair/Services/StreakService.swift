import Foundation
import Supabase

final class StreakService {
    static let shared = StreakService()
    private init() {}

    struct Params: Encodable { let as_of_date: String }

    @discardableResult
    func recomputeStreak(asOf date: Date = .init()) async throws -> Int {
        let params = Params(as_of_date: DateProvider.localDateString(date))
        let streak: Int = try await SupabaseService.shared.client
            .rpc("recompute_streak", params: params)
            .execute()
            .value
        return streak
    }
}
