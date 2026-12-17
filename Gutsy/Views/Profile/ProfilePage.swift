import SwiftUI
import SwiftData

struct ProfilePage: View {
    @Environment(AccountStore.self) private var account
    @Query(sort: \MealLog.date, order: .reverse) private var allMealLogs: [MealLog]
    @StateObject private var statsVM = WeeklyStatsVM()
    @Environment(AppearanceSettings.self) private var appearance
    @Environment(NotificationSettings.self) private var notifications
    @Environment(WeeklyGoalSettings.self) private var goalSettings
    @Environment(LanguageSettings.self) private var languageSettings
    @State private var showLanguage = false
    @State private var showManageAccount = false
    @State private var preference: PreferenceDestination?

    // A user with no logged meals gets the "new user" profile
    private var isNewUser: Bool { allMealLogs.isEmpty }

    /// What the next daily reminder would say right now
    private var reminderPreview: NotificationContent {
        NotificationContent(
            daysSinceLastLog: NotificationManager.daysSinceLastLog(allMealLogs, calendar: .current),
            currentStreak: statsVM.currentStreak,
            plantsPerWeekCount: statsVM.plantsPerWeekCount,
            weeklyGoal: goalSettings.goal,
            laggingGroup: statsVM.laggingGroup
        )
    }

    private func rescheduleReminders() {
        NotificationManager.shared.refreshReminders(
            mealLogs: allMealLogs,
            plantsPerWeekCount: statsVM.plantsPerWeekCount,
            weeklyGoal: goalSettings.goal,
            currentStreak: statsVM.currentStreak,
            laggingGroup: statsVM.laggingGroup,
            preferences: notifications.preferences
        )
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                ProfileHeader(
                    avatar: account.avatar,
                    plantCount: statsVM.plantsPerWeekCount,
                    weeklyGoal: goalSettings.goal,
                    diversityPercentage: statsVM.diversityPercentage,
                    isNewUser: isNewUser,
                    displayName: account.displayName,
                    subtitle: isNewUser ? "new user" : statsVM.diversitySummary
                )
                .padding(.top, 16)

                VStack(alignment: .leading, spacing: 8) {
                    Text("Account").font(.title3)
                    Button { showManageAccount = true } label: {
                        HStack(spacing: 14) {
                            Image(systemName: "person.crop.circle").frame(width: 24)
                            Text("Manage account")
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        .padding(16)
                        .background(RoundedRectangle(cornerRadius: 16).fill(Color.component))
                    }
                    .buttonStyle(.plain)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Preferences").font(.title3)
                    VStack(spacing: 0) {
                        PreferenceRow(icon: "circle.lefthalf.filled", title: "Appearance",
                                      value: appearance.savedTheme.name) { preference = .appearance }
                        Divider().padding(.leading, 54)
                        PreferenceRow(icon: "bell", title: "Notifications",
                                      value: notifications.preferences.summary) { preference = .notifications }
                        Divider().padding(.leading, 54)
                        PreferenceRow(icon: "scope", title: "Weekly goal",
                                      value: "\(goalSettings.goal) plants") { preference = .weeklyGoal }
                        Divider().padding(.leading, 54)
                        PreferenceRow(icon: "globe", title: "Language",
                                      value: languageSettings.language.name) { showLanguage = true }
                    }
                    .background(RoundedRectangle(cornerRadius: 16).fill(Color.component))
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 120) // clear the floating tab bar
        }
        .background(Color.bg)
        .onChange(of: allMealLogs) { _, newLogs in statsVM.allMealLogs = newLogs }
        .onAppear {
            statsVM.allMealLogs = allMealLogs
            statsVM.weeklyGoal = goalSettings.goal
        }
        .onChange(of: goalSettings.goal) { _, goal in
            statsVM.weeklyGoal = goal
            rescheduleReminders()
        }
        // Re-plan right away so a new time or day takes effect without leaving the app first
        .onChange(of: notifications.preferences) { _, _ in rescheduleReminders() }
        .fullScreenCover(isPresented: $showManageAccount) {
            ManageAccountView()
        }
        .sheet(isPresented: $showLanguage) {
            LanguagePopup()
                .presentationDetents([.height(260)])
                .presentationDragIndicator(.hidden)
        }
        .fullScreenCover(item: $preference) { destination in
            switch destination {
            case .appearance: AppearanceView()
            case .notifications: NotificationsView(preview: reminderPreview)
            case .weeklyGoal: WeeklyGoalView(plantCount: statsVM.plantsPerWeekCount)
            }
        }
    }
}

/// The Preferences screens that open full screen from the Profile page
private enum PreferenceDestination: Identifiable {
    case appearance
    case notifications
    case weeklyGoal

    var id: Self { self }
}

#Preview {
    ProfilePage()
        .environment(AccountStore())
        .environment(AppearanceSettings())
        .environment(NotificationSettings())
        .environment(WeeklyGoalSettings())
        .environment(LanguageSettings())
        .modelContainer(for: MealLog.self, inMemory: true)
}
