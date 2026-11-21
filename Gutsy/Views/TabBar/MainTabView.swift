import SwiftUI
import SwiftData

/// Root container shown after onboarding.
/// Hosts the four tab pages in a native TabView
struct MainTabView: View {
    @State private var selectedTab: AppTab = .home

    // Celebration popup state
    @State private var newGroups: Set<SuperSixGroups> = []
    @State private var showDiversityPopup = false

    var body: some View {
        ZStack {
            TabView(selection: $selectedTab) {
                Main()
                    .tag(AppTab.home)
                    .toolbar(.hidden, for: .tabBar)
                DiscoverPage()
                    .tag(AppTab.discover)
                    .toolbar(.hidden, for: .tabBar)
                ProgressPage()
                    .tag(AppTab.progress)
                    .toolbar(.hidden, for: .tabBar)
                ProfilePage()
                    .tag(AppTab.profile)
                    .toolbar(.hidden, for: .tabBar)
            }
            .overlay(alignment: .bottom) {
                FloatingTabBar(selection: $selectedTab) { groups in
                    newGroups = groups
                    showDiversityPopup = !groups.isEmpty // only celebrate when a new group was unlocked
                }
            }

            if showDiversityPopup {
                DiversityPopup(newGroups: newGroups) { showDiversityPopup = false }
            }
        }
    }
}

#Preview {
    MainTabView()
        .modelContainer(for: MealLog.self, inMemory: true)
}
