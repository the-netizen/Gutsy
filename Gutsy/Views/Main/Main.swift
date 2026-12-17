import SwiftUI
import SwiftData

struct Main: View {
    @Query(sort: \MealLog.date, order: .reverse) private var allMealLogs: [MealLog]
    @StateObject private var statsVM = WeeklyStatsVM()
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase //for notifs
    @Environment(NotificationSettings.self) private var notificationSettings
    @Environment(WeeklyGoalSettings.self) private var weeklyGoal
    @State private var showInfo = false
    //check which groups were logged furthest behind this week for personalized notifs
    private var laggingGroup: SuperSixGroups? { statsVM.laggingGroup }

    var body: some View {
        NavigationStack() {
            ZStack {
                ScrollView {
                    VStack(spacing: 16) {
                        header
                        statsCards
                        HistorySection(meals: allMealLogs)
                        MicrobiomeOverview(statsVM: statsVM, showInfo: $showInfo)
                        // Bottom clearance so the last card scrolls clear of the floating tab bar.
                        Spacer(minLength: 100)
                    }
                    .padding(.horizontal, 16)
                }
                .background(.bg)
                .navigationBarHidden(true)

                //full screen dismiss catcher for info button
                if showInfo {
                    Color.clear
                        .contentShape(Rectangle())
                        .onTapGesture { withAnimation { showInfo = false } }
                        .ignoresSafeArea()
                }
            }
            .onChange(of: allMealLogs) { _, newLogs in statsVM.allMealLogs = newLogs
            }
            //            .onChange(of: scenePhase) { _, newPhase in
            //                if newPhase == .background {
            //                    let laggingGroup = SuperSixGroups.allCases.min { statsVM.progress(for: $0) < statsVM.progress(for: $1) }
            //                    NotificationManager.shared.refreshDailyReminder(
            //                        mealLogs: allMealLogs,
            //                        plantsPerWeekCount: statsVM.plantsPerWeekCount,
            //                        currentStreak: statsVM.currentStreak,
            //                        laggingGroup: laggingGroup
            //                    )
            //                }
            //            }
            .onChange(of: scenePhase) { _, newPhase in
                if newPhase == .background {
                    NotificationManager.shared.refreshReminders(
                        mealLogs: allMealLogs,
                        plantsPerWeekCount: statsVM.plantsPerWeekCount,
                        weeklyGoal: weeklyGoal.goal,
                        currentStreak: statsVM.currentStreak,
                        laggingGroup: laggingGroup,
                        preferences: notificationSettings.preferences
                    )
                }
            }
            .onAppear {
                statsVM.allMealLogs = allMealLogs
                statsVM.weeklyGoal = weeklyGoal.goal
            }
            .onChange(of: weeklyGoal.goal) { _, goal in statsVM.weeklyGoal = goal }
            // Permission is no longer requested at launch: notifications are off until the user turns them on in Profile
            .task { await notificationSettings.syncWithSystem() }
        }
    }
    
    private var header: some View {
        HStack {
            
            Image("gutsy_logo")
                .resizable()
                .scaledToFit()
                .frame(height: 28)
            Spacer()
            StreakBadge(streak: statsVM.currentStreak)
            
#if DEBUG
//Button("Test") {
//    NotificationManager.shared.debugFireNow(
//        mealLogs: allMealLogs,
//        plantsPerWeekCount: statsVM.plantsPerWeekCount,
//        currentStreak: statsVM.currentStreak,
//        laggingGroup: laggingGroup
//    )
//}
//.font(.caption2)
//.padding(.horizontal, 8).padding(.vertical, 4)
//.background(Color.black.opacity(0.06))
//.clipShape(Capsule())
#endif
            
            //            Button {
            //                // subscription
            //            } label: {
            //                Image(systemName: "crown")
            //                    .foregroundColor(.yellow)
            //                    .padding(10)
            //                    .background(Color(.systemBackground))
            //                    .clipShape(Circle())
            //            }
        }
//        .padding(.horizontal, 16)
        .padding(.top, 16)
    }
        
    private var statsCards: some View {
        HStack(spacing: 12) {
            PlantsPerWeekCard(plantCount: statsVM.plantsPerWeekCount, weeklyGoal: weeklyGoal.goal)
            OverallDiversityCard(percentage: statsVM.diversityPercentage)
        }
        // These cards have a fixed size, so they stop growing before the text can overflow them
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }
}

#Preview {
    Main()
        .environment(NotificationSettings())
        .environment(WeeklyGoalSettings())
}
