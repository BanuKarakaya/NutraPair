import Foundation

final class TaskEditorViewModel {
    let editing: HabitTask?

    var onSuccess: (() -> Void)?
    var onError: ((Error) -> Void)?

    init(editing: HabitTask?) {
        self.editing = editing
    }

    var isEditingExisting: Bool { editing != nil }

    func save(name: String, emoji: String?, weekdays: Set<Weekday>) {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            onError?(NSError(domain: "TaskEditor", code: -1,
                             userInfo: [NSLocalizedDescriptionKey: "Please enter a name."]))
            return
        }
        guard !weekdays.isEmpty else {
            onError?(NSError(domain: "TaskEditor", code: -2,
                             userInfo: [NSLocalizedDescriptionKey: "Pick at least one day."]))
            return
        }

        let trimmedEmoji = emoji?.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalEmoji = (trimmedEmoji?.isEmpty ?? true) ? nil : trimmedEmoji

        Task {
            do {
                if var existing = editing {
                    existing.name = trimmedName
                    existing.emoji = finalEmoji
                    existing.weekdays = weekdays.map(\.rawValue).sorted()
                    try await TaskService.shared.updateTask(existing)
                } else {
                    _ = try await TaskService.shared.createTask(
                        name: trimmedName,
                        emoji: finalEmoji,
                        weekdays: Array(weekdays).sorted { $0.rawValue < $1.rawValue }
                    )
                }
                _ = try? await StreakService.shared.recomputeStreak()
                await MainActor.run { self.onSuccess?() }
            } catch {
                await MainActor.run { self.onError?(error) }
            }
        }
    }
}
