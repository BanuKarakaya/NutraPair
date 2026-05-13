import Foundation
import Supabase

struct FriendSummary {
    let profile: Profile
    let completedToday: Int
    let totalToday: Int
}

struct FriendRequestSummary {
    enum Direction { case incoming, outgoing }
    let profile: Profile
    let direction: Direction
}

struct FriendsSnapshot {
    let friends: [FriendSummary]
    let incoming: [FriendRequestSummary]
    let outgoing: [FriendRequestSummary]
}

enum SendFriendRequestResult {
    case sent
    case alreadyFriends
    case alreadyPending
    case selfCode
    case notFound
}

final class FriendshipService {
    static let shared = FriendshipService()
    private init() {}

    /// Loads all friendship rows touching the current user and resolves them into
    /// `(friends, incoming, outgoing)` along with today's completion progress.
    func fetchSnapshot() async throws -> FriendsSnapshot {
        guard let uid = AuthService.shared.userId else {
            return FriendsSnapshot(friends: [], incoming: [], outgoing: [])
        }

        // No explicit filter: the "friendships self read" RLS policy already restricts
        // results to rows where auth.uid() is one of the two parties. Avoiding the
        // PostgREST `or` filter keeps the query simple and immune to UUID encoding quirks.
        let rows: [Friendship] = try await SupabaseService.shared.client
            .from("friendships")
            .select()
            .execute()
            .value

        // Resolve other-party profiles in one batch.
        let otherIds = rows.map { $0.otherParty(relativeTo: uid) }
        let profiles = try await ProfileService.shared.fetchProfiles(ids: otherIds)
        let profilesById = Dictionary(uniqueKeysWithValues: profiles.map { ($0.id, $0) })

        var friends: [FriendSummary] = []
        var incoming: [FriendRequestSummary] = []
        var outgoing: [FriendRequestSummary] = []

        // For accepted friends, also fetch today's progress (tasks + completions).
        let acceptedFriendIds = rows
            .filter { $0.status == .accepted }
            .map { $0.otherParty(relativeTo: uid) }

        let progressByUser = try await fetchTodayProgress(forUserIds: acceptedFriendIds)

        for row in rows {
            let otherId = row.otherParty(relativeTo: uid)
            guard let profile = profilesById[otherId] else { continue }

            switch row.status {
            case .accepted:
                let progress = progressByUser[otherId] ?? (0, 0)
                friends.append(FriendSummary(profile: profile,
                                              completedToday: progress.0,
                                              totalToday: progress.1))
            case .pending:
                if row.requesterId == uid {
                    outgoing.append(FriendRequestSummary(profile: profile, direction: .outgoing))
                } else {
                    incoming.append(FriendRequestSummary(profile: profile, direction: .incoming))
                }
            }
        }

        return FriendsSnapshot(friends: friends.sorted { $0.profile.displayName < $1.profile.displayName },
                                incoming: incoming,
                                outgoing: outgoing)
    }

    /// Lightweight count of accepted friends. Used by the Profile stat card.
    func fetchAcceptedFriendCount() async throws -> Int {
        guard AuthService.shared.userId != nil else { return 0 }
        let rows: [Friendship] = try await SupabaseService.shared.client
            .from("friendships")
            .select()
            .eq("status", value: "accepted")
            .execute()
            .value
        return rows.count
    }

    /// Returns (completedToday, scheduledToday) per user id.
    private func fetchTodayProgress(forUserIds ids: [UUID]) async throws -> [UUID: (Int, Int)] {
        guard !ids.isEmpty else { return [:] }

        let today = Date()
        let weekday = DateProvider.weekday(of: today).rawValue
        let dateString = DateProvider.localDateString(today)

        async let tasksTask: [HabitTask] = SupabaseService.shared.client
            .from("tasks")
            .select()
            .in("user_id", values: ids)
            .eq("is_archived", value: false)
            .execute()
            .value
        async let completionsTask: [TaskCompletion] = SupabaseService.shared.client
            .from("task_completions")
            .select()
            .in("user_id", values: ids)
            .eq("local_date", value: dateString)
            .execute()
            .value

        let tasks = try await tasksTask
        let completions = try await completionsTask

        var scheduledByUser: [UUID: Int] = [:]
        var completedByUser: [UUID: Int] = [:]

        // Scheduled = tasks where today's weekday is in the task's weekdays.
        for task in tasks where task.weekdays.contains(weekday) {
            scheduledByUser[task.userId, default: 0] += 1
        }
        // Completed = completions whose task is scheduled today.
        let scheduledTaskIds = Set(
            tasks.filter { $0.weekdays.contains(weekday) }.map(\.id)
        )
        for completion in completions where scheduledTaskIds.contains(completion.taskId) {
            completedByUser[completion.userId, default: 0] += 1
        }

        var result: [UUID: (Int, Int)] = [:]
        for id in ids {
            result[id] = (completedByUser[id] ?? 0, scheduledByUser[id] ?? 0)
        }
        return result
    }

    /// Sends a friend request to whoever owns `code`. Performs the necessary
    /// pre-checks (not self, not already related).
    func sendRequest(toFriendCode code: String) async throws -> SendFriendRequestResult {
        guard let uid = AuthService.shared.userId else { return .notFound }

        let normalized = code.replacingOccurrences(of: " ", with: "").uppercased()
        guard let match = try await ProfileService.shared.findUser(byCode: normalized) else {
            return .notFound
        }
        if match.id == uid { return .selfCode }

        // Look for an existing row between the two.
        let (lower, higher) = Friendship.canonicalPair(uid, match.id)
        let existing: [Friendship] = try await SupabaseService.shared.client
            .from("friendships")
            .select()
            .eq("user_a_id", value: lower)
            .eq("user_b_id", value: higher)
            .execute()
            .value

        if let row = existing.first {
            return row.status == .accepted ? .alreadyFriends : .alreadyPending
        }

        struct NewFriendship: Encodable {
            let user_a_id: UUID
            let user_b_id: UUID
            let requester_id: UUID
            let status: String
        }
        let payload = NewFriendship(user_a_id: lower, user_b_id: higher,
                                     requester_id: uid, status: "pending")
        // Use `.select()` so PostgREST returns the inserted row. If RLS silently rejects
        // the insert this will surface as an error instead of a fake "sent" success.
        let inserted: [Friendship] = try await SupabaseService.shared.client
            .from("friendships")
            .insert(payload)
            .select()
            .execute()
            .value
        guard !inserted.isEmpty else {
            throw NSError(domain: "FriendshipService", code: -1,
                          userInfo: [NSLocalizedDescriptionKey: "Insert returned no rows (RLS rejected)"])
        }
        return .sent
    }

    /// Accept a pending request initiated by `otherUserId`.
    func acceptRequest(otherUserId: UUID) async throws {
        guard let uid = AuthService.shared.userId else { return }
        let (lower, higher) = Friendship.canonicalPair(uid, otherUserId)
        struct Patch: Encodable {
            let status: String
            let accepted_at: String
        }
        let nowIso = ISO8601DateFormatter().string(from: Date())
        try await SupabaseService.shared.client
            .from("friendships")
            .update(Patch(status: "accepted", accepted_at: nowIso))
            .eq("user_a_id", value: lower)
            .eq("user_b_id", value: higher)
            .execute()
    }

    /// Removes the friendship row entirely. Works for cancel, reject, and unfriend.
    func cancelOrReject(otherUserId: UUID) async throws {
        guard let uid = AuthService.shared.userId else { return }
        let (lower, higher) = Friendship.canonicalPair(uid, otherUserId)
        try await SupabaseService.shared.client
            .from("friendships")
            .delete()
            .eq("user_a_id", value: lower)
            .eq("user_b_id", value: higher)
            .execute()
    }
}
