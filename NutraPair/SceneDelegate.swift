//
//  SceneDelegate.swift
//  NutraPair
//

import UIKit

class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?
    private var coordinator: AppCoordinator?

    func scene(_ scene: UIScene,
               willConnectTo session: UISceneSession,
               options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = scene as? UIWindowScene else { return }
        let window = UIWindow(windowScene: windowScene)
        self.window = window

        let coordinator = AppCoordinator(window: window)
        self.coordinator = coordinator
        coordinator.start()
    }

    func sceneDidBecomeActive(_ scene: UIScene) {
        // Refresh streak when returning to foreground (might have rolled over midnight).
        guard AuthService.shared.isSignedIn else { return }
        Task {
            _ = try? await StreakService.shared.recomputeStreak()
            _ = try? await ProfileService.shared.fetchMyProfile()
        }
    }
}
