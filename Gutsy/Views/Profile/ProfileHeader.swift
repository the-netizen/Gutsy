import SwiftUI

/// Profile picture with a progress ring around it showing this week's unique plant count.
/// The ring colour follows the overall diversity score, like the Overall Diversity card.
/// New users (no meals logged yet) get an empty grey ring and no count pill.
struct ProfileHeader: View {
    let avatar: ProfileAvatar
    let plantCount: Int
    let weeklyGoal: Int
    let diversityPercentage: Double
    let isNewUser: Bool
    let displayName: String
    let subtitle: String

    private let avatarSize: CGFloat = 130
    private let ringWidth: CGFloat = 6

    private var progress: Double {
        guard weeklyGoal > 0 else { return 0 }
        return min(Double(plantCount) / Double(weeklyGoal), 1.0)
    }

    private var ringColor: Color { DiversityStyle.color(for: diversityPercentage) }

    var body: some View {
        VStack(spacing: 4) {
            avatarRing
            Text(displayName)
                .font(.title3)
                .padding(.top, 6)
            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(isNewUser
            ? "\(displayName), \(subtitle)"
            : "\(displayName), \(subtitle), \(plantCount) of \(weeklyGoal) plants this week")
    }

    private var avatarRing: some View {
        ZStack {
            // Track
            Circle()
                .stroke(Color.gray.opacity(0.2), lineWidth: ringWidth)

            // Weekly progress, starts at 12 o'clock
            if !isNewUser {
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(ringColor, style: StrokeStyle(lineWidth: ringWidth, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.easeOut(duration: 0.8), value: progress)
            }

            AvatarView(avatar: avatar, size: avatarSize - 2 * (ringWidth + 4))
        }
        .frame(width: avatarSize, height: avatarSize)
        .overlay(alignment: .bottom) {
            if !isNewUser {
                Text("\(plantCount)/\(weeklyGoal) plants")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(ringColor)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(Color.component))
                    .overlay(Capsule().stroke(ringColor.opacity(0.4), lineWidth: 1))
                    .offset(y: 12)
            }
        }
        .padding(.bottom, isNewUser ? 0 : 12)
    }
}

#Preview("New user") {
    ProfileHeader(avatar: .default, plantCount: 0, weeklyGoal: 30, diversityPercentage: 0,
                  isNewUser: true, displayName: "A health enthusiast", subtitle: "new user")
        .background(Color.bg)
}

#Preview("Existing user") {
    ProfileHeader(avatar: .default, plantCount: 4, weeklyGoal: 30, diversityPercentage: 22,
                  isNewUser: false, displayName: "A health enthusiast", subtitle: "Careful Diversity")
        .background(Color.bg)
}
