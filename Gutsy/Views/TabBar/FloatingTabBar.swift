import SwiftUI

//two tabs, the camera "+" button, two more tabs.
struct FloatingTabBar: View {
    @Binding var selection: AppTab
    let onMealLogged: (Set<SuperSixGroups>) -> Void

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.leading) { tab in
                TabBarItem(tab: tab, selection: $selection)
            }

            //Slightly smaller than the standalone 70pt
            CameraButton(size: 58, onFinish: onMealLogged)
                .padding(.horizontal, 8)

            ForEach(AppTab.trailing) { tab in
                TabBarItem(tab: tab, selection: $selection)
            }
        }
        .padding(6)
        .background(Color(.component))
        .clipShape(Capsule())
        // Soft drop shadow
        .shadow(color: .black.opacity(0.12), radius: 12, y: 4)
        .padding(.horizontal, 16)
    }
}

private struct FloatingTabBarPreview: View {
    @State private var selection: AppTab = .home
    var body: some View {
        VStack {
            Spacer()
            FloatingTabBar(selection: $selection, onMealLogged: { _ in })
        }
        .background(Color.bg)
    }
}

#Preview {
    FloatingTabBarPreview()
}
