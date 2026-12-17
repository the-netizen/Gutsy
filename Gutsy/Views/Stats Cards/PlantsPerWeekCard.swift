import SwiftUI

struct PlantsPerWeekCard: View {
    let plantCount: Int
    let weeklyGoal: Int

    var body: some View {
        FlippableCard {
            frontContent
        } back: {
            backContent
        }
        .frame(height: 180)
    }

    // MARK: - Front

    private var frontContent: some View {
        VStack(spacing: 4) {
            Text("Plants per Week")
                .font(.body)
                .bold()
                .foregroundColor(.primary)
                .padding(.top, 16)
            Spacer()
            
            ZStack {
                PlantsPerWeekVisual(progress: Double(plantCount) / Double(max(weeklyGoal, 1)), totalTicks: weeklyGoal)
                    .frame(width: 100, height: 100)

                Text("\(plantCount)/\(weeklyGoal)")
                    .font(.title2)
                    .bold()
            }

            Spacer()
        }
        .padding(.horizontal, 12)
    }

    // MARK: - Back

    private var backContent: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Plants per Week")
                .font(.body)
                .bold()
                .padding(.top, 16)

            Text("Your weekly goal! Every new plant-based food you add this week helps feed and diversify the good bacteria in your gut.")
                .font(.caption)
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Spacer()
        }
        .padding(.horizontal, 16)
    }
}

#Preview {
    HStack {
        PlantsPerWeekCard(plantCount: 15, weeklyGoal: 30)
    }
    .padding()
    .background(Color(.systemGray6))
}
