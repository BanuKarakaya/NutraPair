import Foundation

final class TodayViewModel {
    private(set) var profile: Profile?
    private(set) var todaysTasks: [HabitTask] = []
    private(set) var completedTaskIds: Set<UUID> = []

    var onChange: (() -> Void)?
    var onError: ((Error) -> Void)?

    func refresh() {
        Task {
            do {
                async let profileTask = ProfileService.shared.fetchMyProfile()
                async let allTasks = TaskService.shared.fetchTasks()
                async let completions = TaskService.shared.fetchCompletions(for: Date())

                let fetchedProfile = try await profileTask
                let fetchedTasks = try await allTasks
                let fetchedCompletions = try await completions

                let today = DateProvider.weekday()
                await MainActor.run {
                    self.profile = fetchedProfile
                    self.todaysTasks = fetchedTasks.filter { $0.isScheduled(on: today) }
                    self.completedTaskIds = Set(fetchedCompletions.map(\.taskId))
                    self.onChange?()
                }
            } catch {
                await MainActor.run { self.onError?(error) }
            }
        }
    }

    func toggle(taskId: UUID) {
        let wasCompleted = completedTaskIds.contains(taskId)
        if wasCompleted {
            completedTaskIds.remove(taskId)
        } else {
            completedTaskIds.insert(taskId)
        }
        onChange?()

        Task {
            do {
                let newState = try await TaskService.shared.toggleCompletion(taskId: taskId, on: Date())
                _ = try await StreakService.shared.recomputeStreak()
                let refreshedProfile = try await ProfileService.shared.fetchMyProfile()
                await MainActor.run {
                    // Reconcile in case server differed.
                    if newState {
                        self.completedTaskIds.insert(taskId)
                    } else {
                        self.completedTaskIds.remove(taskId)
                    }
                    self.profile = refreshedProfile
                    self.onChange?()
                }
            } catch {
                await MainActor.run {
                    if wasCompleted {
                        self.completedTaskIds.insert(taskId)
                    } else {
                        self.completedTaskIds.remove(taskId)
                    }
                    self.onChange?()
                    self.onError?(error)
                }
            }
        }
    }
}
