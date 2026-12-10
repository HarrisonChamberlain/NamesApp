//
//  Names_AppApp.swift
//  Names App
//
//  Created by Harrison Chamberlain on 12/13/25.
//

import SwiftUI

@main
struct Names_AppApp: App {
    init() {
        // Style navigation bar globally
        let titleColor = UIColor(red: 0.15, green: 0.12, blue: 0.10, alpha: 1.0) // textPrimary
        let creamBg = UIColor(red: 0.96, green: 0.93, blue: 0.88, alpha: 1.0) // warmCream

        let terracotta = UIColor(red: 0.82, green: 0.42, blue: 0.32, alpha: 1.0)

        // Plain button appearance (no background)
        let plainButton = UIBarButtonItemAppearance(style: .plain)
        plainButton.normal.titleTextAttributes = [.foregroundColor: terracotta]
        plainButton.highlighted.titleTextAttributes = [.foregroundColor: terracotta.withAlphaComponent(0.6)]

        let navAppearance = UINavigationBarAppearance()
        navAppearance.configureWithOpaqueBackground()
        navAppearance.backgroundColor = creamBg
        navAppearance.titleTextAttributes = [.foregroundColor: titleColor]
        navAppearance.largeTitleTextAttributes = [.foregroundColor: titleColor]
        navAppearance.shadowColor = .clear
        navAppearance.buttonAppearance = plainButton
        navAppearance.backButtonAppearance = plainButton

        UINavigationBar.appearance().standardAppearance = navAppearance
        UINavigationBar.appearance().scrollEdgeAppearance = navAppearance
        UINavigationBar.appearance().compactAppearance = navAppearance
        UINavigationBar.appearance().tintColor = terracotta

        // Style tab bar
        let tabAppearance = UITabBarAppearance()
        tabAppearance.configureWithOpaqueBackground()
        tabAppearance.backgroundColor = UIColor(red: 0.96, green: 0.93, blue: 0.88, alpha: 1.0)
        tabAppearance.shadowColor = .clear
        UITabBar.appearance().standardAppearance = tabAppearance
        UITabBar.appearance().scrollEdgeAppearance = tabAppearance
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
