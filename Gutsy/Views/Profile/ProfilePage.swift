import SwiftUI
import SwiftData

struct ProfilePage: View {
    @Query(sort: \MealLog.date, order: .reverse) private var allMealLogs: [MealLog]
    @StateObject private var statsVM = WeeklyStatsVM()

    // Placeholder until the weekly goal preference is built
    private let weeklyGoal = 30

    // A user with no logged meals gets the "new user" profile
    private var isNewUser: Bool { allMealLogs.isEmpty }

    var body: some View {
        ScrollView {
//            VStack(alignment: .leading, spacing: 8) {
//                Image("gutsy_logo")
//                    .resizable()
//                    .scaledToFit()
//                    .frame(height: 28)
//                    .padding(.top, 16)

                ProfileHeader(
                    plantCount: statsVM.plantsPerWeekCount,
                    weeklyGoal: weeklyGoal,
                    isNewUser: isNewUser,
                    displayName: "A health enthusiast",
                    subtitle: isNewUser ? "new user" : "\(statsVM.diversityLabel) Diversity"
                )
                .padding(.top, 16)
//
//                Spacer(minLength: 120)
//            }
            .padding(.horizontal, 16)
        }
        .background(Color.bg)
        .onChange(of: allMealLogs) { _, newLogs in statsVM.allMealLogs = newLogs }
        .onAppear { statsVM.allMealLogs = allMealLogs }
    }
}

#Preview {
    ProfilePage()
        .modelContainer(for: MealLog.self, inMemory: true)
}
