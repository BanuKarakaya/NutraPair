import Foundation
import Supabase

final class TaskService {
    static let shared = TaskService()
    private init() {}

    func fetchTasks(forUserId userId: UUID? = nil, includeArchived: Bool = false) async throws -> [HabitTask] {
        guard let targetId = userId ?? AuthService.shared.userId else { return [] }
        var query = SupabaseService.shared.client
            .from("tasks")
            .select()
            .eq("user_id", value: targetId)
        if !includeArchived {
            query = query.eq("is_archived", value: false)
        }
        let tasks: [HabitTask] = try await query
            .order("created_at", ascending: true)
            .execute()
            .value
        return tasks
    }

    func createTask(name: String, emoji: String?, weekdays: [Weekday]) async throws -> HabitTask {
        guard let uid = AuthService.shared.userId else {
            throw NSError(domain: "TaskService", code: 401,
                          userInfo: [NSLocalizedDescriptionKey: "Not signed in"])
        }
        struct NewTask: Encodable {
            let user_id: UUID
            let name: String
            let emoji: String?
            let weekdays: [Int]
        }
        let payload = NewTask(
            user_id: uid,
            name: name,
            emoji: emoji,
            weekdays: weekdays.map(\.rawValue).sorted()
        )
        let task: HabitTask = try await SupabaseService.shared.client
            .from("tasks")
            .insert(payload)
            .select()
            .single()
            .execute()
            .value
        return task
    }

    func updateTask(_ task: HabitTask) async throws {
        struct Update: Encodable {
            let name: String
            let emoji: String?
            let weekdays: [Int]
        }
        let payload = Update(name: task.name, emoji: task.emoji, weekdays: task.weekdays.sorted())
        try await SupabaseService.shared.client
            .from("tasks")
            .update(payload)
            .eq("id", value: task.id)
            .execute()
    }

    func archiveTask(id: UUID) async throws {
        struct Archive: Encodable { let is_archived: Bool }
        try await SupabaseService.shared.client
            .from("tasks")
            .update(Archive(is_archived: true))
            .eq("id", value: id)
            .execute()
    }

    func deleteTask(id: UUID) async throws {
        try await SupabaseService.shared.client
            .from("tasks")
            .delete()
            .eq("id", value: id)
            .execute()
    }

    func fetchCompletions(for date: Date, userId: UUID? = nil) async throws -> [TaskCompletion] {
        guard let targetId = userId ?? AuthService.shared.userId else { return [] }
        let dateString = DateProvider.localDateString(date)
        let rows: [TaskCompletion] = try await SupabaseService.shared.client
            .from("task_completions")
            .select()
            .eq("user_id", value: targetId)
            .eq("local_date", value: dateString)
            .execute()
            .value
        return rows
    }

    /// Toggles a completion row for (taskId, date). Returns the new completed state.
    func toggleCompletion(taskId: UUID, on date: Date) async throws -> Bool {
        guard let uid = AuthService.shared.userId else {
            throw NSError(domain: "TaskService", code: 401,
                          userInfo: [NSLocalizedDescriptionKey: "Not signed in"])
        }
        let dateString = DateProvider.localDateString(date)

        let existing: [TaskCompletion] = try await SupabaseService.shared.client
            .from("task_completions")
            .select()
            .eq("task_id", value: taskId)
            .eq("local_date", value: dateString)
            .execute()
            .value

        if let row = existing.first {
            try await SupabaseService.shared.client
                .from("task_completions")
                .delete()
                .eq("id", value: row.id)
                .execute()
            return false
        } else {
            struct NewCompletion: Encodable {
                let task_id: UUID
                let user_id: UUID
                let local_date: String
            }
            let payload = NewCompletion(task_id: taskId, user_id: uid, local_date: dateString)
            try await SupabaseService.shared.client
                .from("task_completions")
                .insert(payload)
                .execute()
            return true
        }
    }
}
