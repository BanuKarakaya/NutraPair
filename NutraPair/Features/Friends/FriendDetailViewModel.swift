import Foundation

final class FriendDetailViewModel {
    let userId: UUID
    private(set) var profile: Profile?
    private(set) var todaysTasks: [HabitTask] = []
    private(set) var completedTaskIds: Set<UUID> = []

    var onChange: (() -> Void)?
    var onError: ((Error) -> Void)?
    var onRemoved: (() -> Void)?

    init(userId: UUID, prefetchedProfile: Profile? = nil) {
        self.userId = userId
        self.profile = prefetchedProfile
    }

    func refresh() {
        Task {
            do {
                async let profileTask = ProfileService.shared.fetchProfile(id: userId)
                async let tasksTask: [HabitTask] = TaskService.shared.fetchTasks(forUserId: userId)
                async let completionsTask: [TaskCompletion] = TaskService.shared.fetchCompletions(for: Date(), userId: userId)

                let fetchedProfile = try await profileTask
                let allTasks = try await tasksTask
                let completions = try await completionsTask

                let today = DateProvider.weekday()
                await MainActor.run {
                    self.profile = fetchedProfile
                    self.todaysTasks = allTasks.filter { $0.isScheduled(on: today) }
                    self.completedTaskIds = Set(completions.map(\.taskId))
                    self.onChange?()
                }
            } catch {
                await MainActor.run { self.onError?(error) }
            }
        }
    }

    func unfriend() {
        Task {
            do {
                try await FriendshipService.shared.cancelOrReject(otherUserId: userId)
                await MainActor.run { self.onRemoved?() }
            } catch {
                await MainActor.run { self.onError?(error) }
            }
        }
    }
}
