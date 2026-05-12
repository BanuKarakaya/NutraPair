import Foundation

final class TasksListViewModel {
    private(set) var tasks: [HabitTask] = []

    var onChange: (() -> Void)?
    var onError: ((Error) -> Void)?

    func load() {
        Task {
            do {
                let result = try await TaskService.shared.fetchTasks()
                await MainActor.run {
                    self.tasks = result
                    self.onChange?()
                }
            } catch {
                await MainActor.run { self.onError?(error) }
            }
        }
    }

    func archive(_ task: HabitTask) {
        Task {
            do {
                try await TaskService.shared.archiveTask(id: task.id)
                _ = try? await StreakService.shared.recomputeStreak()
                load()
            } catch {
                await MainActor.run { self.onError?(error) }
            }
        }
    }

    func delete(_ task: HabitTask) {
        Task {
            do {
                try await TaskService.shared.deleteTask(id: task.id)
                _ = try? await StreakService.shared.recomputeStreak()
                load()
            } catch {
                await MainActor.run { self.onError?(error) }
            }
        }
    }
}
