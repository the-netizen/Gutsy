import Foundation
import UserNotifications
import UIKit

class NotificationManager: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationManager()
    private let reminderID = "dailyMealReminder"
    private let streakID = "streakAtRiskReminder"
    private let recapID = "weeklyRecap"

    private override init() {
        super.init()
        UNUserNotificationCenter.current().delegate = self
    }

    func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    // Lets banners show even while the app is open in the foreground —
    // mainly so the DEBUG test button is actually visible when tapped.
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound])
    }

    func authorizationStatus() async -> UNAuthorizationStatus {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
    }

    func cancelAllReminders() {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: [reminderID, streakID, recapID])
    }

    /// Re-plans every reminder from the user's preferences. Call when the app goes to the background,
    /// so the message reflects what they've logged by then.
    func refreshReminders(
        mealLogs: [MealLog],
        plantsPerWeekCount: Int,
        weeklyGoal: Int,
        currentStreak: Int,
        laggingGroup: SuperSixGroups?,
        preferences: NotificationPreferences
    ) {
        cancelAllReminders()
        guard preferences.isEnabled else { return }

        let calendar = Calendar.current
        let loggedToday = mealLogs.contains { calendar.isDateInToday($0.date) }

        scheduleDailyReminder(
            mealLogs: mealLogs,
            plantsPerWeekCount: plantsPerWeekCount,
            weeklyGoal: weeklyGoal,
            currentStreak: currentStreak,
            laggingGroup: laggingGroup,
            preferences: preferences,
            loggedToday: loggedToday,
            calendar: calendar
        )
        if preferences.streakAtRisk, currentStreak > 0, !loggedToday {
            scheduleStreakAtRisk(streak: currentStreak, calendar: calendar)
        }
        if preferences.weeklyRecap {
            scheduleWeeklyRecap()
        }
    }

    /// The next time a reminder is due: an allowed weekday at the chosen time, still in the future.
    /// Today is skipped if a meal is already logged.
    private func nextReminderDate(preferences: NotificationPreferences, loggedToday: Bool, calendar: Calendar) -> Date? {
        let today = calendar.startOfDay(for: .now)
        for offset in 0...7 {
            guard let day = calendar.date(byAdding: .day, value: offset, to: today),
                  let fireDate = calendar.date(bySettingHour: preferences.hour, minute: preferences.minute, second: 0, of: day),
                  // The current minute still counts, so a time set to "now" fires right away
                  fireDate > Date.now.addingTimeInterval(-60),
                  preferences.activeDays.contains(calendar.component(.weekday, from: fireDate)),
                  !(offset == 0 && loggedToday) else { continue }
            return fireDate
        }
        return nil
    }

    private func scheduleDailyReminder(
        mealLogs: [MealLog],
        plantsPerWeekCount: Int,
        weeklyGoal: Int,
        currentStreak: Int,
        laggingGroup: SuperSixGroups?,
        preferences: NotificationPreferences,
        loggedToday: Bool,
        calendar: Calendar
    ) {
        let center = UNUserNotificationCenter.current()
        guard let fireDate = nextReminderDate(preferences: preferences, loggedToday: loggedToday, calendar: calendar) else {
            print("✅ NotificationManager: no reminder due — nothing scheduled")
            return
        }

        let daysSinceLastLog = Self.daysSinceLastLog(mealLogs, calendar: calendar)

        let decision = NotificationContent(
            daysSinceLastLog: daysSinceLastLog,
            currentStreak: currentStreak,
            plantsPerWeekCount: plantsPerWeekCount,
            weeklyGoal: weeklyGoal,
            laggingGroup: laggingGroup
        )
        let content = makeContent(from: decision)

        let when = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate)
        // A calendar trigger for a minute that has already started would never fire, so send it in a moment
        let trigger: UNNotificationTrigger = fireDate > .now
            ? UNCalendarNotificationTrigger(dateMatching: when, repeats: false)
            : UNTimeIntervalNotificationTrigger(timeInterval: 3, repeats: false)
        center.add(UNNotificationRequest(identifier: reminderID, content: content, trigger: trigger)) { error in
            if let error {
                print("❌ NotificationManager: failed to schedule — \(error.localizedDescription)")
            } else {
                print("🔔 NotificationManager: scheduled for \(fireDate) — \"\(content.title)\"")
            }
        }
    }

    /// Tonight at 9pm, only when there's a streak to lose and nothing logged yet
    private func scheduleStreakAtRisk(streak: Int, calendar: Calendar) {
        guard let fireDate = calendar.date(bySettingHour: 21, minute: 0, second: 0, of: .now),
              fireDate > .now else { return }
        let content = UNMutableNotificationContent()
        content.sound = .default
        content.title = "🔥 Your \(streak)-day streak is at risk"
        content.body = "Heads up: log a meal tonight to keep it alive."
        let when = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: when, repeats: false)
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: streakID, content: content, trigger: trigger))
    }

    /// Every Sunday at 6pm. The text is fixed because a repeating notification can't change its content.
    private func scheduleWeeklyRecap() {
        let content = UNMutableNotificationContent()
        content.sound = .default
        content.title = "Your weekly recap is ready"
        content.body = "See your diversity score for the past week."
        var when = DateComponents()
        when.weekday = 1
        when.hour = 18
        let trigger = UNCalendarNotificationTrigger(dateMatching: when, repeats: true)
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: recapID, content: content, trigger: trigger))
    }

    // Calendar-day distance
    // so a log at 11:58pm followed by a check 4 minutes later still reads as a day boundary crossed.
    static func daysSinceLastLog(_ mealLogs: [MealLog], calendar: Calendar) -> Int {
        mealLogs.first.map {
            calendar.dateComponents(
                [.day],
                from: calendar.startOfDay(for: $0.date),
                to: calendar.startOfDay(for: .now)
            ).day ?? .max
        } ?? .max
    }

    // put notif content in real system notification.
    private func makeContent(from decision: NotificationContent) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.sound = .default
        content.title = decision.title
        content.body = decision.body
        attach(decision.imageGroup, to: content)
        return content
    }

    private func attach(_ group: SuperSixGroups?, to content: UNMutableNotificationContent) {
        guard let group,
              let image = UIImage(named: group.bacteriaImage),
              let data = image.pngData() else { return }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".png")
        guard (try? data.write(to: url)) != nil,
              let attachment = try? UNNotificationAttachment(identifier: group.bacteriaImage, url: url) else { return }
        content.attachments = [attachment]
    }

    #if DEBUG
//    /// Fires the currently-computed reminder content in 5 seconds, bypassing the
//    /// "already logged today" check and the 19:30 schedule — testing only.
//    /// Compiled out of release builds, so it can never ship.
//    func debugFireNow(
//        mealLogs: [MealLog],
//        plantsPerWeekCount: Int,
//        currentStreak: Int,
//        laggingGroup: SuperSixGroups?
//    ) {
//        let calendar = Calendar.current
//        let daysSinceLastLog = Self.daysSinceLastLog(mealLogs, calendar: calendar)
//        let decision = NotificationContent(
//            daysSinceLastLog: daysSinceLastLog,
//            currentStreak: currentStreak,
//            plantsPerWeekCount: plantsPerWeekCount,
//            laggingGroup: laggingGroup
//        )
//        let content = makeContent(from: decision)
//        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false)
//        UNUserNotificationCenter.current().add(
//            UNNotificationRequest(identifier: "debugReminder", content: content, trigger: trigger)
//        )
//        print("🧪 NotificationManager: debug reminder firing in 5s — \"\(content.title)\"")
//    }
    #endif
}
