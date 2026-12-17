import Foundation

/// What the user chose on the Notifications screen. Plain value type so it can be saved as JSON
/// and handed to `NotificationManager` without any UI types.
struct NotificationPreferences: Codable, Equatable, Sendable {
    /// Calendar weekday numbers: 1 = Sunday ... 7 = Saturday
    static let allDays: Set<Int> = Set(1...7)

    /// Off until the user turns it on and allows notifications in the system prompt
    var isEnabled = false
    var remindsEveryDay = true
    var customDays: Set<Int> = NotificationPreferences.allDays
    var minutesAfterMidnight = 19 * 60 + 30
    var streakAtRisk = true
    var weeklyRecap = true

    var activeDays: Set<Int> { remindsEveryDay ? Self.allDays : customDays }
    var hour: Int { minutesAfterMidnight / 60 }
    var minute: Int { minutesAfterMidnight % 60 }

    /// Value shown on the Profile row, e.g. "7:30 PM"
    var summary: String {
        guard isEnabled else { return "Off" }
        var parts = DateComponents()
        parts.hour = hour
        parts.minute = minute
        let date = Calendar.current.date(from: parts) ?? .now
        return date.formatted(date: .omitted, time: .shortened)
    }
}
