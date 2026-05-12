import Foundation

final class OnboardingViewModel {
    var onSuccess: (() -> Void)?
    var onError: ((Error) -> Void)?

    func submit(displayName: String) {
        let trimmed = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            onError?(NSError(domain: "Onboarding", code: -1,
                             userInfo: [NSLocalizedDescriptionKey: "Please enter a name."]))
            return
        }
        Task {
            do {
                _ = try await ProfileService.shared.createProfile(
                    displayName: trimmed,
                    timezone: TimeZone.current.identifier
                )
                await MainActor.run { self.onSuccess?() }
            } catch {
                await MainActor.run { self.onError?(error) }
            }
        }
    }
}
