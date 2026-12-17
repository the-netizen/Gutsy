import SwiftUI
import Observation
import UserNotifications

/// View model for the Notifications screen. Saves the preferences and handles the permission flow.
@MainActor
@Observable
final class NotificationSettings {
    var preferences: NotificationPreferences {
        didSet {
            guard preferences != oldValue else { return }
            defaults.set(try? JSONEncoder().encode(preferences), forKey: Self.storageKey)
        }
    }

    private let defaults: UserDefaults
    private static let storageKey = "notifications.preferences"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        preferences = defaults.data(forKey: Self.storageKey)
            .flatMap { try? JSONDecoder().decode(NotificationPreferences.self, from: $0) }
            ?? NotificationPreferences()
    }

    /// Turns notifications on or off. Turning on asks for system permission the first time.
    /// Returns false when the user has denied permission, so the screen can point them to Settings.
    func setEnabled(_ enabled: Bool) async -> Bool {
        guard enabled else {
            preferences.isEnabled = false
            NotificationManager.shared.cancelAllReminders()
            return true
        }
        switch await NotificationManager.shared.authorizationStatus() {
        case .notDetermined:
            preferences.isEnabled = await NotificationManager.shared.requestPermission()
        case .denied:
            preferences.isEnabled = false
        default:
            preferences.isEnabled = true
        }
        return preferences.isEnabled
    }

    /// If the user switched notifications off in the iPhone's Settings, reflect that here
    func syncWithSystem() async {
        guard preferences.isEnabled else { return }
        if await NotificationManager.shared.authorizationStatus() == .denied {
            preferences.isEnabled = false
            NotificationManager.shared.cancelAllReminders()
        }
    }

    // MARK: - Day and time helpers for the screen

    func isDaySelected(_ weekday: Int) -> Bool {
        preferences.activeDays.contains(weekday)
    }

    /// Picking days by hand. Selecting all seven days is the same as "Everyday",
    /// and at least one day always stays selected.
    func toggleDay(_ weekday: Int) {
        var days = preferences.customDays
        if days.contains(weekday) {
            guard days.count > 1 else { return }
            days.remove(weekday)
        } else {
            days.insert(weekday)
        }
        preferences.customDays = days
        preferences.remindsEveryDay = days == NotificationPreferences.allDays
    }

    func setEveryDay(_ everyDay: Bool) {
        preferences.remindsEveryDay = everyDay
        if everyDay { preferences.customDays = NotificationPreferences.allDays }
    }

    /// The reminder time as a `Date` for `DatePicker`; only the hour and minute matter
    var reminderTime: Date {
        get {
            var parts = DateComponents()
            parts.hour = preferences.hour
            parts.minute = preferences.minute
            return Calendar.current.date(from: parts) ?? .now
        }
        set {
            let parts = Calendar.current.dateComponents([.hour, .minute], from: newValue)
            preferences.minutesAfterMidnight = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
        }
    }
}
