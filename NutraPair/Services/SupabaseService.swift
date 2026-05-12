import Foundation
import Supabase

final class SupabaseService {
    static let shared = SupabaseService()

    let client: SupabaseClient

    private init() {
        self.client = SupabaseClient(
            supabaseURL: SupabaseConfig.url,
            supabaseKey: SupabaseConfig.anonKey
        )
    }
}

extension Notification.Name {
    static let authStateDidChange = Notification.Name("NutraPair.authStateDidChange")
    static let profileDidChange   = Notification.Name("NutraPair.profileDidChange")
}
