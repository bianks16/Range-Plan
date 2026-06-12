//
//  RangePlanApp.swift
//  RangePlan
//
//  Paddock rotation for poultry — local-only, MVVM, iOS 14+.
//

import SwiftUI

@main
struct RangePlanApp: App {
    @StateObject private var store = AppStore()
    @StateObject private var notifications = NotificationManager.shared
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(DefaultsKey.themeMode) private var themeModeRaw = ThemeMode.light.rawValue

    private var themeMode: ThemeMode { ThemeMode(rawValue: themeModeRaw) ?? .light }

    init() {
        RangePlanApp.configureGlobalAppearance()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environmentObject(notifications)
                .preferredColorScheme(themeMode.colorScheme)
        }
        .onChange(of: scenePhase) { phase in
            if phase != .active { store.flush() }
        }
    }

    private static func configureGlobalAppearance() {
        UITableView.appearance().backgroundColor = .clear
        UITableViewCell.appearance().backgroundColor = .clear

        let nav = UINavigationBarAppearance()
        nav.configureWithTransparentBackground()
        nav.titleTextAttributes = [.foregroundColor: UIColor(hex: 0x1F3311)]
        nav.largeTitleTextAttributes = [.foregroundColor: UIColor(hex: 0x1F3311)]
        UINavigationBar.appearance().standardAppearance = nav
        UINavigationBar.appearance().scrollEdgeAppearance = nav
        UINavigationBar.appearance().compactAppearance = nav
        UINavigationBar.appearance().tintColor = UIColor(hex: 0x4D9A2A)
    }
}
