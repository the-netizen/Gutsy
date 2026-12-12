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
    @State private var account = AccountStore()

    var body: some Scene {
        WindowGroup {
            SplashScreenView()
                .environment(account)
        }
        .modelContainer(for: MealLog.self)
    }
}
