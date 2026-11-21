import SwiftUI

// only fires at streak ≥ 2
struct StreakBadge: View {
    let streak: Int
    private var isZero: Bool { streak == 0 } // true when no streak

    var body: some View {
        HStack(spacing: 4) {
            Text("\(streak)").font(.subheadline).bold()
            Text("🔥")
                // Dim the flame when there's no streak
                .opacity(isZero ? 0.4 : 1)
        }
        // Grey text + grey background for zero streak
        .foregroundStyle(isZero ? Color.secondary : Color.primary)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(isZero ? Color.gray.opacity(0.12) : Color.orange.opacity(0.15))
        .clipShape(Capsule())
        .animation(.easeInOut(duration: 0.25), value: isZero)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(isZero ? "No active streak" : "\(streak) day streak")
    }
}

#Preview {
    HStack { StreakBadge(streak: 5); StreakBadge(streak: 0) }.padding()
}
