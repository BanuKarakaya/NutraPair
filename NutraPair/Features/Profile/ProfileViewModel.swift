import Foundation

final class ProfileViewModel {
    private(set) var profile: Profile?
    private(set) var history: [Date: Int] = [:]
    private(set) var health: HealthSnapshot?
    private(set) var friendCount: Int = 0

    var onChange: (() -> Void)?
    var onError: ((Error) -> Void)?

    private let healthConnectedKey = "NutraPair.healthConnected"

    func load() {
        Task {
            // Profile is required for the rest of the screen; health/history/friends are best-effort.
            async let profileTask     = ProfileService.shared.fetchMyProfile()
            async let historyTask     = CompletionHistoryService.shared.fetchHistory(days: 90)
            async let friendCountTask = FriendshipService.shared.fetchAcceptedFriendCount()

            let alreadyConnected = UserDefaults.standard.bool(forKey: healthConnectedKey)
            let healthSnapshot: HealthSnapshot? = alreadyConnected
                ? (try? await HealthKitService.shared.fetchTodaySnapshot())
                : nil

            let fetchedProfile     = (try? await profileTask) ?? nil
            let fetchedHistory     = (try? await historyTask) ?? [:]
            let fetchedFriendCount = (try? await friendCountTask) ?? 0

            await MainActor.run {
                self.profile     = fetchedProfile
                self.history     = fetchedHistory
                self.health      = healthSnapshot
                self.friendCount = fetchedFriendCount
                self.onChange?()
            }
        }
    }

    func connectHealth() {
        Task {
            do {
                try await HealthKitService.shared.requestAuthorization()
                UserDefaults.standard.set(true, forKey: healthConnectedKey)
                let snap = (try? await HealthKitService.shared.fetchTodaySnapshot())
                await MainActor.run {
                    self.health = snap ?? HealthSnapshot()
                    self.onChange?()
                }
            } catch {
                await MainActor.run { self.onError?(error) }
            }
        }
    }

    func signOut() {
        Task {
            do {
                try await AuthService.shared.signOut()
                ProfileService.shared.clearCache()
            } catch {
                await MainActor.run { self.onError?(error) }
            }
        }
    }
}
