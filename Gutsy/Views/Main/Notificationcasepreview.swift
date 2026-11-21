import SwiftUI
import UIKit

#if DEBUG

/// Visually approximates the iOS notification banner (image, title, body)
/// so every tier and per-group image can be sanity-checked across widths without
/// actually delivering a system notification for each combination.
/// Dev-only scaffolding — wrapped in #if DEBUG so it never ships.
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

            // Attachment thumbnail — right side, matching where iOS actually places it.
            // scaledToFill on purpose, not fit: this reproduces the real compact-banner
            // center-crop (including the wholegrain cropping) — hiding it here would just
            // hide a problem the real notification will still have. The system's own app
            // icon on the left isn't mocked here since it's fixed OS chrome, not something
            // that varies per case or that app code controls.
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

/// Renders every NotificationContent tier — and, for the two tiers that carry an
/// image, one row per SuperSixGroups mascot — so every combination is visible at once.
struct NotificationCasesPreview: View {
    private let cases: [(sectionTitle: String, daysSinceLastLog: Int, currentStreak: Int, plantsPerWeekCount: Int)] = [
        ("Streak active — 0–1 days unlogged, streak ≥ 2", 0, 5, 18),
        ("Weekly progress — 0–1 days unlogged, no streak", 1, 0, 22),
        ("Missed a couple days — 2–3 days unlogged", 2, 0, 10),
        ("Lapsed — 4–13 days unlogged", 6, 0, 4),
        ("Long lapsed — 14+ days unlogged", 20, 0, 0),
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
// falling back to a default if a device-name string doesn't match what's installed,
// and still surfaces real wrapping/truncation issues at each width.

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

#endif
