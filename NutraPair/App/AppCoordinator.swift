import UIKit

final class AppCoordinator {
    private weak var window: UIWindow?

    init(window: UIWindow) {
        self.window = window
    }

    func start() {
        let initial = UIViewController()
        initial.view.backgroundColor = Theme.background
        window?.rootViewController = initial
        window?.makeKeyAndVisible()

        NotificationCenter.default.addObserver(
            self, selector: #selector(handleStateChange),
            name: .authStateDidChange, object: nil)
        NotificationCenter.default.addObserver(
            self, selector: #selector(handleStateChange),
            name: .profileDidChange, object: nil)

        Task {
            await AuthService.shared.bootstrap()
            if AuthService.shared.isSignedIn {
                if let existing = try? await ProfileService.shared.fetchMyProfile() {
                    _ = existing
                } else {
                    // Signed in but no profile (e.g. server-side row deleted). Auto-create.
                    let email = AuthService.shared.userEmail
                    let name = SignInViewModel.deriveDisplayName(from: nil, email: email)
                    _ = try? await ProfileService.shared.createProfile(
                        displayName: name,
                        timezone: TimeZone.current.identifier
                    )
                }
            }
            await MainActor.run { self.route() }
        }
    }

    @objc private func handleStateChange() {
        Task { @MainActor in self.route() }
    }

    @MainActor
    private func route() {
        let next: UIViewController
        if !AuthService.shared.isSignedIn {
            next = SignInViewController()
        } else {
            next = makeMainTabBar()
        }
        swapRoot(to: next)
    }

    private func swapRoot(to viewController: UIViewController) {
        guard let window else { return }
        if type(of: window.rootViewController ?? UIViewController()) == type(of: viewController) {
            // Already on the correct root; do not flicker.
            return
        }
        UIView.transition(with: window,
                          duration: 0.25,
                          options: .transitionCrossDissolve) {
            window.rootViewController = viewController
        }
    }

    private func makeMainTabBar() -> UITabBarController {
        let today = UINavigationController(rootViewController: TodayViewController())
        today.tabBarItem = UITabBarItem(title: "Today",
                                         image: UIImage(systemName: "sparkles"),
                                         selectedImage: UIImage(systemName: "sparkles"))

        let tasks = UINavigationController(rootViewController: TasksListViewController())
        tasks.tabBarItem = UITabBarItem(title: "Habits",
                                         image: UIImage(systemName: "list.bullet.rectangle"),
                                         selectedImage: UIImage(systemName: "list.bullet.rectangle.fill"))

        let friends = UINavigationController(rootViewController: FriendsListViewController())
        friends.tabBarItem = UITabBarItem(title: "Friends",
                                           image: UIImage(systemName: "person.2"),
                                           selectedImage: UIImage(systemName: "person.2.fill"))

        let profile = UINavigationController(rootViewController: ProfileViewController())
        profile.tabBarItem = UITabBarItem(title: "Profile",
                                           image: UIImage(systemName: "person.crop.circle"),
                                           selectedImage: UIImage(systemName: "person.crop.circle.fill"))

        let tabBar = UITabBarController()
        tabBar.viewControllers = [today, tasks, friends, profile]

        let appearance = UITabBarAppearance()
        appearance.configureWithDefaultBackground()
        appearance.backgroundColor = .white
        appearance.shadowColor = UIColor.black.withAlphaComponent(0.06)
        let itemAppearance = UITabBarItemAppearance()
        itemAppearance.normal.iconColor = Theme.textTertiary
        itemAppearance.normal.titleTextAttributes = [
            .foregroundColor: Theme.textTertiary,
            .font: UIFont.systemFont(ofSize: 10, weight: .semibold)
        ]
        itemAppearance.selected.iconColor = Theme.accent
        itemAppearance.selected.titleTextAttributes = [
            .foregroundColor: Theme.accent,
            .font: UIFont.systemFont(ofSize: 10, weight: .semibold)
        ]
        appearance.stackedLayoutAppearance = itemAppearance
        appearance.inlineLayoutAppearance = itemAppearance
        appearance.compactInlineLayoutAppearance = itemAppearance
        tabBar.tabBar.standardAppearance = appearance
        tabBar.tabBar.scrollEdgeAppearance = appearance
        tabBar.tabBar.tintColor = Theme.accent

        return tabBar
    }
}
