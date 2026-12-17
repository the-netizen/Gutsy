import SwiftUI

/// Pick a weekly plant goal with +/- or quick picks, see progress this week, then save
struct WeeklyGoalView: View {
    /// Plants logged so far this week
    let plantCount: Int

    @Environment(WeeklyGoalSettings.self) private var settings
    @Environment(\.dismiss) private var dismiss
    @State private var draft = WeeklyGoalSettings.recommended

    private static let researchURL = URL(string: "https://www.americangut.org")!

    var body: some View {
        PreferenceScreen(title: "Weekly goal") {
            goalCard
            quickPicks
            progressCard
            if draft == WeeklyGoalSettings.recommended { whyBanner }
        }
        .safeAreaInset(edge: .bottom) { saveButton }
        .onAppear { draft = settings.goal }
    }

    // MARK: - Pieces

    private var goalCard: some View {
        VStack(spacing: 12) {
            Text("plants per week").foregroundStyle(.secondary)
            HStack(spacing: 24) {
                stepButton("minus", enabled: draft > WeeklyGoalSettings.range.lowerBound) { draft -= 1 }
                Text("\(draft)")
                    .font(.system(size: 64, weight: .semibold))
                    .minimumScaleFactor(0.5)
                    .contentTransition(.numericText())
                stepButton("plus", enabled: draft < WeeklyGoalSettings.range.upperBound) { draft += 1 }
            }
            HStack(spacing: 8) {
                Text("about \(WeeklyGoalSettings.perDay(draft)) a day").foregroundStyle(.secondary)
                if draft == WeeklyGoalSettings.recommended {
                    Text("Recommended")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.diversityGood)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(Color.diversityGood.opacity(0.2)))
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(20)
        .preferenceCard()
        .animation(.default, value: draft)
    }

    private func stepButton(_ icon: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.headline)
                .frame(width: 48, height: 48)
        }
        .buttonStyle(StepButtonStyle())
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.35)
        .accessibilityLabel(icon == "plus" ? "Increase goal" : "Decrease goal")
    }

    private var quickPicks: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("QUICK PICKS")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .padding(.leading, 4)
            HStack(spacing: 10) {
                ForEach(WeeklyGoalSettings.quickPicks, id: \.goal) { pick in
                    let selected = draft == pick.goal
                    Button { draft = pick.goal } label: {
                        VStack(spacing: 2) {
                            Text("\(pick.goal)").font(.title3.weight(.medium))
                            Text(LocalizedStringKey(pick.label)).font(.footnote).foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(RoundedRectangle(cornerRadius: 16)
                            .fill(selected ? Color.accentColor.opacity(0.15) : Color.component))
                        .overlay(RoundedRectangle(cornerRadius: 16)
                            .stroke(Color.accentColor, lineWidth: selected ? 2 : 0))
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
        }
    }

    private var progressCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("This week").font(.headline)
                Spacer()
                Text("\(plantCount)/\(draft) plants").foregroundStyle(.secondary)
            }
            ProgressView(value: min(Double(plantCount), Double(draft)), total: Double(draft))
                .tint(Color.accentColor)
            Text(plantCount >= draft
                 ? "Congrats, you have reached this week's goal!"
                 : "\(draft - plantCount) more to reach \(draft) plants this week")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .preferenceCard()
    }

    /// Only shown for the 30 plant goal, since that's the number the research is about
    private var whyBanner: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Why 30 plants is ideal?", systemImage: "book")
                .font(.headline)
            Text("In the American Gut Project, a citizen-science study of over 10,000 people, those who ate 30 or more different plants a week had more diverse gut bacteria than those who ate 10 or fewer. A varied gut microbiome is linked to better gut health, and different plants feed different bacteria. This is an association, not proof, so treat 30 as a great target rather than a strict rule.")
                .font(.footnote)
                .foregroundStyle(.secondary)
            Link("Learn more at the American Gut Project", destination: Self.researchURL)
                .font(.footnote)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 20).fill(Color.accentColor.opacity(0.12)))
    }

    private var saveButton: some View {
        Button {
            settings.save(draft)
            dismiss()
        } label: {
            Text("Save goal")
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(Capsule().fill(Color.accentColor))
                .foregroundStyle(.white)
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 8)
    }
}

/// Plain outlined circle that fills with the accent color only while it's being pressed
private struct StepButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(configuration.isPressed ? Color.white : Color.primary)
            .background(Circle().fill(configuration.isPressed ? Color.accentColor : Color.clear))
            .overlay(Circle().stroke(Color.gray.opacity(configuration.isPressed ? 0 : 0.3)))
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

#Preview {
    WeeklyGoalView(plantCount: 21)
        .environment(WeeklyGoalSettings())
}
