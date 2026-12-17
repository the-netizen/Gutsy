import Foundation
import Observation

/// The user's saved weekly plant goal, plus the rules for choosing one
@MainActor
@Observable
final class WeeklyGoalSettings {
    /// The research-backed default (American Gut Project)
    static let recommended = 30
    /// Keeps goals realistic: low enough to be a real starting point, high enough to stay challenging
    static let range = 10...50

    /// Shortcuts shown on the goal screen
    static let quickPicks: [(goal: Int, label: String)] = [
        (20, "Starter"), (30, "Steady"), (40, "Ambitious")
    ]

    private(set) var goal: Int

    private let defaults: UserDefaults
    private static let storageKey = "weeklyGoal"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let saved = defaults.object(forKey: Self.storageKey) as? Int ?? Self.recommended
        goal = Self.clamped(saved)
    }

    func save(_ newGoal: Int) {
        goal = Self.clamped(newGoal)
        defaults.set(goal, forKey: Self.storageKey)
    }

    static func clamped(_ value: Int) -> Int {
        min(max(value, range.lowerBound), range.upperBound)
    }

    /// "about 4 a day"
    static func perDay(_ goal: Int) -> Int {
        Int((Double(goal) / 7).rounded())
    }
}
