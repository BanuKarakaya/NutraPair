//
//  AppDelegate.swift
//  NutraPair
//
//  Created by Banu Karakaya on 11.05.2026.
//

import UIKit

@main
class AppDelegate: UIResponder, UIApplicationDelegate {



    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        wipeKeychainOnFirstLaunch()
        // TEMPORARY: 2-second delay so the launch screen is visible long enough to verify.
        // Remove this line once you confirm the flame icon shows on launch.
        Thread.sleep(forTimeInterval: 2.0)
        return true
    }

    /// iOS preserves Keychain items after the app is uninstalled. UserDefaults does not.
    /// So if a "first launch" flag is missing, we know this is a fresh install and:
    ///   1. clear any leftover Keychain entries (stale Supabase session, etc.)
    ///   2. mark "reset data on next sign-in" so the next sign-in wipes the user's
    ///      server-side rows. Apple Sign In is deterministic, so the same Apple ID maps
    ///      to the same Supabase user — without this, reinstalling would surface the
    ///      previous data again.
    private func wipeKeychainOnFirstLaunch() {
        let firstLaunchKey = "NutraPair.hasLaunchedBefore"
        guard !UserDefaults.standard.bool(forKey: firstLaunchKey) else { return }

        let classes: [CFString] = [
            kSecClassGenericPassword,
            kSecClassInternetPassword,
            kSecClassCertificate,
            kSecClassKey,
            kSecClassIdentity
        ]
        for itemClass in classes {
            let spec: [String: Any] = [kSecClass as String: itemClass]
            SecItemDelete(spec as CFDictionary)
        }

        UserDefaults.standard.set(true, forKey: firstLaunchKey)
        UserDefaults.standard.set(true, forKey: "NutraPair.resetDataOnNextSignIn")
    }

    // MARK: UISceneSession Lifecycle

    func application(_ application: UIApplication, configurationForConnecting connectingSceneSession: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        // Called when a new scene session is being created.
        // Use this method to select a configuration to create the new scene with.
        return UISceneConfiguration(name: "Default Configuration", sessionRole: connectingSceneSession.role)
    }

    func application(_ application: UIApplication, didDiscardSceneSessions sceneSessions: Set<UISceneSession>) {
        // Called when the user discards a scene session.
        // If any sessions were discarded while the application was not running, this will be called shortly after application:didFinishLaunchingWithOptions.
        // Use this method to release any resources that were specific to the discarded scenes, as they will not return.
    }


}

