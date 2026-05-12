import Foundation
import Supabase
import Auth
import AuthenticationServices

final class AuthService {
    static let shared = AuthService()

    private(set) var currentSession: Session?

    private var authListenerTask: Task<Void, Never>?

    private init() {}

    var userId: UUID? { currentSession?.user.id }
    var userEmail: String? { currentSession?.user.email }
    var isSignedIn: Bool { currentSession != nil }

    func bootstrap() async {
        // The Supabase SDK restores any persisted session automatically.
        let session = try? await SupabaseService.shared.client.auth.session
        self.currentSession = session
        NotificationCenter.default.post(name: .authStateDidChange, object: nil)
        startAuthListener()
    }

    private func startAuthListener() {
        guard authListenerTask == nil else { return }
        authListenerTask = Task { [weak self] in
            for await change in SupabaseService.shared.client.auth.authStateChanges {
                self?.currentSession = change.session
                NotificationCenter.default.post(name: .authStateDidChange, object: nil)
            }
        }
    }

    func signInWithApple(idToken: String, rawNonce: String) async throws {
        let credentials = OpenIDConnectCredentials(
            provider: .apple,
            idToken: idToken,
            nonce: rawNonce
        )
        let session = try await SupabaseService.shared.client.auth.signInWithIdToken(credentials: credentials)
        self.currentSession = session
        NotificationCenter.default.post(name: .authStateDidChange, object: nil)
    }

    func signOut() async throws {
        try await SupabaseService.shared.client.auth.signOut()
        self.currentSession = nil
        NotificationCenter.default.post(name: .authStateDidChange, object: nil)
    }
}
