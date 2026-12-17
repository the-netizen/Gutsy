import Foundation

/// The text of the daily reminder, chosen from how recently and how well the user has been logging.
/// Tone: warm and encouraging, never guilt-tripping, and short enough for a lock screen.
struct NotificationContent {
    let title: String
    let body: String
    let imageGroup: SuperSixGroups?   // mascot to attach, if any

    /// `daysSinceLastLog` is `.max` for someone who has never logged a meal.
    init(daysSinceLastLog: Int, currentStreak: Int, plantsPerWeekCount: Int, weeklyGoal: Int = 30, laggingGroup: SuperSixGroups?) {
        let remaining = max(0, weeklyGoal - plantsPerWeekCount)
        // A nudge toward the plant group they've eaten least this week
        let tip = laggingGroup.map { " Try some \($0.rawValue.lowercased()) today." } ?? ""

        switch daysSinceLastLog {
        // Recently active: the message is about progress
        case 0...1 where remaining == 0:
            title = "🎉 Weekly goal reached"
            body = "\(Self.plants(plantsPerWeekCount)) this week. Log today's meal to keep your gut bacteria thriving."
            imageGroup = laggingGroup
        case 0...1 where remaining <= 3:
            title = "So close: \(Self.plants(remaining)) to go 🌱"
            body = "You're at \(plantsPerWeekCount)/\(weeklyGoal) this week.\(tip)"
            imageGroup = laggingGroup
        case 0...1 where currentStreak >= 2:
            title = "🔥 \(currentStreak)-day streak"
            body = "Log today's meal to keep it going!\(tip)"
            imageGroup = laggingGroup
        case 0...1:
            title = "\(plantsPerWeekCount)/\(weeklyGoal) plants this week 🌱"
            body = "\(Self.plants(remaining)) to hit your weekly goal.\(tip)"
            imageGroup = laggingGroup

        // Away for a bit: friendly, no pressure
        case 2...3:
            title = "Your gut bacteria are getting hungry 🥦"
            body = "It's been \(daysSinceLastLog) days. A quick snap of your next meal gets you back on track."
            imageGroup = nil
        case 4...13:
            title = "We saved your spot 👋"
            body = "Your plant history is waiting. Log one meal to pick up where you left off."
            imageGroup = nil

        // Away for a long time, or brand new
        case 14..<Int.max:
            title = "It's been a while 💛"
            body = "No guilt. One meal photo is all it takes to start again."
            imageGroup = nil
        default:
            title = "Ready to meet your gut bacteria? 🌱"
            body = "Snap your first meal and see how many plants you're eating."
            imageGroup = nil
        }
    }

    /// "1 plant", "5 plants"
    private static func plants(_ count: Int) -> String {
        count == 1 ? "1 plant" : "\(count) plants"
    }
}
