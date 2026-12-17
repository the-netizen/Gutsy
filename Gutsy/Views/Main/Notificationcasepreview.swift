import SwiftUI
import UIKit

struct NotificationBannerPreview: View {
    let title: String
    let message: String
    let imageGroup: SuperSixGroups?

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // App logo shown only for the text-only tiers (no group carried) —
            // stays hidden whenever a mascot is already shown on the right,
            // so each row only ever carries one image.
            if imageGroup == nil {
                Image("gutsy_logo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 20, height: 20)
                    .padding(6)
                    .background(Color(.systemGray5))
                    .clipShape(RoundedRectangle(cornerRadius: 6))
            }

            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text("Gutsy").font(.caption).bold().foregroundColor(.secondary)
                    Spacer()
                    Text("now").font(.caption2).foregroundColor(.secondary)
                }
                Text(title).font(.subheadline).bold().lineLimit(2)
                Text(message).font(.subheadline).lineLimit(4)
            }

            if let imageGroup, let img = UIImage(named: imageGroup.bacteriaImage) {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 60, height: 60)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .clipped()
            }
        }
        .padding(12)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(radius: 4)
        .padding(.horizontal, 8)
    }
}

struct NotificationCasesPreview: View {
    private let cases: [(sectionTitle: String, daysSinceLastLog: Int, currentStreak: Int, plantsPerWeekCount: Int)] = [
        ("Goal reached — 0–1 days unlogged, 30+ plants", 0, 3, 31),
        ("Almost there — 0–1 days unlogged, 3 or fewer to go", 1, 0, 28),
        ("Streak active — 0–1 days unlogged, streak ≥ 2", 0, 5, 18),
        ("Weekly progress — 0–1 days unlogged, no streak", 1, 0, 22),
        ("Missed a couple days — 2–3 days unlogged", 2, 0, 10),
        ("Lapsed — 4–13 days unlogged", 6, 0, 4),
        ("Long lapsed — 14+ days unlogged", 20, 0, 0),
        ("Never logged a meal", Int.max, 0, 0),
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                ForEach(cases, id: \.sectionTitle) { c in
                    VStack(alignment: .leading, spacing: 10) {
                        Text(c.sectionTitle).font(.headline)

                        if c.daysSinceLastLog <= 1 {
                            // These two tiers carry a group mascot — check every group
                            ForEach(SuperSixGroups.allCases, id: \.self) { group in
                                let decision = NotificationContent(
                                    daysSinceLastLog: c.daysSinceLastLog,
                                    currentStreak: c.currentStreak,
                                    plantsPerWeekCount: c.plantsPerWeekCount,
                                    laggingGroup: group
                                )
                                NotificationBannerPreview(
                                    title: decision.title,
                                    message: decision.body,
                                    imageGroup: decision.imageGroup
                                )
                            }
                        } else {
                            // No group carried in these tiers — one row is enough
                            let decision = NotificationContent(
                                daysSinceLastLog: c.daysSinceLastLog,
                                currentStreak: c.currentStreak,
                                plantsPerWeekCount: c.plantsPerWeekCount,
                                laggingGroup: nil
                            )
                            NotificationBannerPreview(
                                title: decision.title,
                                message: decision.body,
                                imageGroup: decision.imageGroup
                            )
                        }
                    }
                }
            }
            .padding()
        }
    }
}

// Fixed widths rather than named simulator devices — avoids the preview silently
#Preview("Compact — iPhone SE width") {
    NotificationCasesPreview().frame(width: 320)
}

#Preview("Standard — iPhone width") {
    NotificationCasesPreview().frame(width: 393)
}

#Preview("Max — iPhone Pro Max width") {
    NotificationCasesPreview().frame(width: 430)
}

#Preview("iPad width") {
    NotificationCasesPreview().frame(width: 744)
}
