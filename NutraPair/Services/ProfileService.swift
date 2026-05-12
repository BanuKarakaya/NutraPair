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

    /// Hard-delete every row owned by the current user: completions, tasks, profile.
    /// After this returns, the user looks brand new to the app.
    func deleteAllMyData() async throws {
        guard let uid = AuthService.shared.userId else { return }
        // tasks cascades to task_completions via FK, but be explicit for clarity.
        try await SupabaseService.shared.client
            .from("task_completions")
            .delete()
            .eq("user_id", value: uid)
            .execute()
        try await SupabaseService.shared.client
            .from("tasks")
            .delete()
            .eq("user_id", value: uid)
            .execute()
        try await SupabaseService.shared.client
            .from("profiles")
            .delete()
            .eq("id", value: uid)
            .execute()
        cachedProfile = nil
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

    /// Fetch any user's profile by id. RLS allows self + accepted friends.
    func fetchProfile(id: UUID) async throws -> Profile? {
        let profiles: [Profile] = try await SupabaseService.shared.client
            .from("profiles")
            .select()
            .eq("id", value: id)
            .limit(1)
            .execute()
            .value
        return profiles.first
    }

    /// Fetch multiple profiles by id in one round-trip. Used by FriendshipService.
    func fetchProfiles(ids: [UUID]) async throws -> [Profile] {
        guard !ids.isEmpty else { return [] }
        let profiles: [Profile] = try await SupabaseService.shared.client
            .from("profiles")
            .select()
            .in("id", values: ids)
            .execute()
            .value
        return profiles
    }

    /// Look up a user by their friend code via the `find_user_by_code` RPC.
    /// Returns nil when no profile matches.
    func findUser(byCode code: String) async throws -> FriendCodeMatch? {
        struct Params: Encodable { let p_code: String }
        let matches: [FriendCodeMatch] = try await SupabaseService.shared.client
            .rpc("find_user_by_code", params: Params(p_code: code))
            .execute()
            .value
        return matches.first
    }
}

struct FriendCodeMatch: Codable {
    let id: UUID
    let displayName: String
    let friendCode: String

    enum CodingKeys: String, CodingKey {
        case id
        case displayName = "display_name"
        case friendCode = "friend_code"
    }
}
