import Foundation

final class SignInViewModel {
    enum Result {
        case needsOnboarding
        case ready
        case failure(Error)
    }

    var onResult: ((Result) -> Void)?

    func handleAppleCredential(idToken: String, rawNonce: String) {
        Task {
            do {
                try await AuthService.shared.signInWithApple(idToken: idToken, rawNonce: rawNonce)
                let profile = try await ProfileService.shared.fetchMyProfile()
                await MainActor.run {
                    self.onResult?(profile == nil ? .needsOnboarding : .ready)
                }
            } catch {
                await MainActor.run { self.onResult?(.failure(error)) }
            }
        }
    }
}
