//
//  GutsyApp.swift
//  Gutsy
//
//  Created by Naima Khan on 06/05/2026.
//

import SwiftUI
import SwiftData

@main
struct GutsyApp: App {
    @State private var account: AccountStore
    @State private var appearance = AppearanceSettings()
    @State private var notificationSettings = NotificationSettings()
    @State private var weeklyGoal = WeeklyGoalSettings()
    @State private var language = LanguageSettings()
    private let container: ModelContainer

    init() {
        let store = AccountStore()
        _account = State(initialValue: store)
        container = Self.makeContainer(sync: store.syncActiveThisLaunch)
    }

    /// Signed-in users with sync on get an iCloud-backed database, everyone else stays on this device.
    /// The container is fixed for the whole launch, so changing the sync setting needs a relaunch.
    private static func makeContainer(sync: Bool) -> ModelContainer {
        if sync {
            do {
                let config = ModelConfiguration(cloudKitDatabase: .private(AccountDataService.containerID))
                return try ModelContainer(for: MealLog.self, Tag.self, configurations: config)
            } catch {
                print("❌ iCloud sync unavailable, using this device only:", error)
            }
        }
        do {
            // Must be explicit: the default (.automatic) would sync everyone because the iCloud entitlement exists
            let config = ModelConfiguration(cloudKitDatabase: .none)
            return try ModelContainer(for: MealLog.self, Tag.self, configurations: config)
        } catch {
            fatalError("Could not create the model container: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            SplashScreenView()
                .environment(account)
                .environment(appearance)
                .environment(notificationSettings)
                .environment(weeklyGoal)
                .environment(language)
                .appearance(appearance)
                .task { MealImageMigration.run(in: container.mainContext) }
                .task { await account.observeSystemEvents() }
        }
        .modelContainer(container)
    }
}
