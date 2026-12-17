import SwiftUI

struct PlantsPerWeekVisual: View {
    let progress: Double   // 0.0 to 1.0
    var totalTicks = 30       // one tick per plant in the weekly goal

    var body: some View {
        ZStack {
            ForEach(0..<totalTicks, id: \.self) { index in
                RoundedRectangle(cornerRadius: 2)
                    .fill(tickColor(for: index))
                    .frame(width: 3, height: 15)
                    .offset(y: -45)
                    .rotationEffect(.degrees(Double(index) * (360.0 / Double(totalTicks))))
            }
        }
    }

    private func tickColor(for index: Int) -> Color {
        let filledTicks = Int((min(progress, 1.0) * Double(totalTicks)).rounded(.down))
        return index < filledTicks ? Color.accentColor : Color(.systemGray4)
    }
}

#Preview {
    PlantsPerWeekVisual(progress: 0.4)
        .frame(width: 100, height: 100)
}
