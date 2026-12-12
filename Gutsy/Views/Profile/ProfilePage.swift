import SwiftUI
import SwiftData

struct ProfilePage: View {
    @Environment(AccountStore.self) private var account
    @Query(sort: \MealLog.date, order: .reverse) private var allMealLogs: [MealLog]
    @StateObject private var statsVM = WeeklyStatsVM()
    @State private var showManageAccount = false

    // Placeholder until the weekly goal preference is built
    private let weeklyGoal = 30

    // A user with no logged meals gets the "new user" profile
    private var isNewUser: Bool { allMealLogs.isEmpty }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                ProfileHeader(
                    avatar: account.avatar,
                    plantCount: statsVM.plantsPerWeekCount,
                    weeklyGoal: weeklyGoal,
                    diversityPercentage: statsVM.diversityPercentage,
                    isNewUser: isNewUser,
                    displayName: account.displayName,
                    subtitle: isNewUser ? "new user" : "\(statsVM.diversityLabel) Diversity"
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
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 120) // clear the floating tab bar
        }
        .background(Color.bg)
        .onChange(of: allMealLogs) { _, newLogs in statsVM.allMealLogs = newLogs }
        .onAppear { statsVM.allMealLogs = allMealLogs }
        .fullScreenCover(isPresented: $showManageAccount) {
            ManageAccountView()
        }
    }
}

#Preview {
    ProfilePage()
        .environment(AccountStore())
        .modelContainer(for: MealLog.self, inMemory: true)
}
