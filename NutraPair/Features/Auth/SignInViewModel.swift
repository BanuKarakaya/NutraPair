import Foundation

final class SignInViewModel {
    enum Result {
        case ready
        case failure(Error)
    }

    var onResult: ((Result) -> Void)?

    private let resetFlagKey = "NutraPair.resetDataOnNextSignIn"

    func handleAppleCredential(idToken: String,
                               rawNonce: String,
                               appleFullName: PersonNameComponents?,
                               appleEmail: String?) {
        Task {
            do {
                try await AuthService.shared.signInWithApple(idToken: idToken, rawNonce: rawNonce)

                // Fresh-install reset: AppDelegate set this flag when it detected a fresh
                // install. Now that we're signed in we can delete any leftover server-side
                // rows for this user so reinstall really means "start over".
                if UserDefaults.standard.bool(forKey: resetFlagKey) {
                    try? await ProfileService.shared.deleteAllMyData()
                    UserDefaults.standard.removeObject(forKey: resetFlagKey)
                }

                // Auto-create the profile if one doesn't exist yet, deriving the display
                // name from Apple's fullName (only present on first authorization), the
                // email local-part, or a safe default.
                var profile = try await ProfileService.shared.fetchMyProfile()
                if profile == nil {
                    let email = appleEmail ?? AuthService.shared.userEmail
                    let derivedName = Self.deriveDisplayName(from: appleFullName, email: email)
                    profile = try await ProfileService.shared.createProfile(
                        displayName: derivedName,
                        timezone: TimeZone.current.identifier
                    )
                }

                await MainActor.run { self.onResult?(.ready) }
            } catch {
                await MainActor.run { self.onResult?(.failure(error)) }
            }
        }
    }

    static func deriveDisplayName(from fullName: PersonNameComponents?, email: String?) -> String {
        if let fullName {
            let given  = fullName.givenName?.trimmingCharacters(in: .whitespaces) ?? ""
            let family = fullName.familyName?.trimmingCharacters(in: .whitespaces) ?? ""
            let combined = [given, family].filter { !$0.isEmpty }.joined(separator: " ")
            if !combined.isEmpty { return String(combined.prefix(40)) }
        }
        if let email, let local = email.components(separatedBy: "@").first, !local.isEmpty {
            let cleaned = local
                .replacingOccurrences(of: ".", with: " ")
                .replacingOccurrences(of: "_", with: " ")
                .capitalized
            return String(cleaned.prefix(40))
        }
        return "Friend"
    }
}
