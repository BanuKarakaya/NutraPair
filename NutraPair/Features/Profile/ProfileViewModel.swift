import Foundation

final class ProfileViewModel {
    private(set) var profile: Profile?

    var onChange: (() -> Void)?
    var onError: ((Error) -> Void)?

    func load() {
        Task {
            do {
                let fetched = try await ProfileService.shared.fetchMyProfile()
                await MainActor.run {
                    self.profile = fetched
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
                // AppCoordinator reroutes via .authStateDidChange.
            } catch {
                await MainActor.run { self.onError?(error) }
            }
        }
    }
}
