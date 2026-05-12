import Foundation
import Supabase

final class ProfileService {
    static let shared = ProfileService()

    private(set) var cachedProfile: Profile?

    private init() {}

    func clearCache() {
        cachedProfile = nil
    }

    func fetchMyProfile() async throws -> Profile? {
        guard let uid = AuthService.shared.userId else { return nil }
        let profiles: [Profile] = try await SupabaseService.shared.client
            .from("profiles")
            .select()
            .eq("id", value: uid)
            .limit(1)
            .execute()
            .value
        let profile = profiles.first
        self.cachedProfile = profile
        if profile != nil {
            NotificationCenter.default.post(name: .profileDidChange, object: nil)
        }
        return profile
    }

    func createProfile(displayName: String, timezone: String) async throws -> Profile {
        guard let uid = AuthService.shared.userId else {
            throw NSError(domain: "ProfileService", code: 401,
                          userInfo: [NSLocalizedDescriptionKey: "Not signed in"])
        }

        // If a profile already exists for this user, return it instead of inserting a duplicate.
        if let existing = try await fetchMyProfile() {
            return existing
        }

        struct NewProfile: Encodable {
            let id: UUID
            let display_name: String
            let timezone: String
        }

        let payload = NewProfile(id: uid, display_name: displayName, timezone: timezone)

        do {
            let profiles: [Profile] = try await SupabaseService.shared.client
                .from("profiles")
                .insert(payload)
                .select()
                .execute()
                .value
            guard let profile = profiles.first else {
                throw NSError(domain: "ProfileService", code: -1,
                              userInfo: [NSLocalizedDescriptionKey: "Profile insert returned no rows."])
            }
            self.cachedProfile = profile
            NotificationCenter.default.post(name: .profileDidChange, object: nil)
            return profile
        } catch {
            // Race / prior partial run created the row between our fetch and insert.
            if let existing = try await fetchMyProfile() {
                return existing
            }
            throw error
        }
    }

    func updateProfile(_ profile: Profile) async throws {
        try await SupabaseService.shared.client
            .from("profiles")
            .update(profile)
            .eq("id", value: profile.id)
            .execute()
        self.cachedProfile = profile
        NotificationCenter.default.post(name: .profileDidChange, object: nil)
    }
}
