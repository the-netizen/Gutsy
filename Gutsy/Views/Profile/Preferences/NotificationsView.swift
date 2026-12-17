import SwiftUI

/// Notification on/off (off by default), which days and time to remind, and the two extra alerts
struct NotificationsView: View {
    /// What the next daily reminder would say right now, shown as a real notification banner
    let preview: NotificationContent

    @Environment(NotificationSettings.self) private var settings
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase

    @State private var showPermissionAlert = false
    @State private var isPickingTime = false

    var body: some View {
        @Bindable var settings = settings

        PreferenceScreen(title: "Notifications") {
            VStack(spacing: 0) {
                ToggleRow(
                    title: "Allow Notifications",
                    isOn: Binding(
                        get: { settings.preferences.isEnabled },
                        set: { on in
                            Task {
                                // Asks for system permission the first time. If it was denied, point to Settings
                                if !(await settings.setEnabled(on)) { showPermissionAlert = true }
                            }
                        }
                    )
                )
            }
            .preferenceCard()

            if settings.preferences.isEnabled {
                sectionHeader("PREVIEW")
                NotificationBannerPreview(title: preview.title, message: preview.body, imageGroup: preview.imageGroup)
                    .padding(.horizontal, -8) // the banner brings its own side padding
                sectionHeader("DAILY REMINDER")
                dailyReminderCard(settings: settings)
                sectionHeader("ALERTS")
                alertsCard(settings: settings)
            }
        }
        .animation(.default, value: settings.preferences.isEnabled)
        .alert("Notification permission is needed", isPresented: $showPermissionAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Enable") {
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            }
        } message: {
            Text("Please enable it in iPhone's settings.")
        }
        // Coming back from the iPhone's Settings app: pick up any change made there
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await settings.syncWithSystem() } }
        }
    }

    private func sectionHeader(_ text: LocalizedStringKey) -> some View {
        Text(text)
            .font(.footnote)
            .foregroundStyle(.secondary)
            .padding(.leading, 16)
    }

    /// Sent on the chosen days at the chosen time, unless a meal is already logged that day
    private func dailyReminderCard(settings: NotificationSettings) -> some View {
        VStack(spacing: 0) {
            ToggleRow(
                title: "Everyday",
                subtitle: settings.preferences.remindsEveryDay
                    ? "Receive reminders everyday"
                    : "Select which days to receive reminders",
                isOn: Binding(
                    get: { settings.preferences.remindsEveryDay },
                    set: { settings.setEveryDay($0) }
                )
            )

            dayPicker(settings: settings)

            Divider().padding(.leading, 16)
            timeRow(settings: settings)
        }
        .preferenceCard()
    }

    /// Streak at risk only goes out on a day you could lose a streak. The recap is once a week.
    private func alertsCard(settings: NotificationSettings) -> some View {
        VStack(spacing: 0) {
            ToggleRow(
                title: "Streak at risk",
                subtitle: "Heads up if your streak could end tonight",
                isOn: Binding(
                    get: { settings.preferences.streakAtRisk },
                    set: { settings.preferences.streakAtRisk = $0 }
                )
            )

            Divider().padding(.leading, 16)
            ToggleRow(
                title: "Weekly recap",
                subtitle: "Your diversity score for the past week",
                isOn: Binding(
                    get: { settings.preferences.weeklyRecap },
                    set: { settings.preferences.weeklyRecap = $0 }
                )
            )
        }
        .preferenceCard()
    }

    /// S M T W T F S. Only tappable once "Everyday" is off.
    private func dayPicker(settings: NotificationSettings) -> some View {
        let calendar = Calendar.current
        let symbols = calendar.veryShortWeekdaySymbols
        let fullNames = calendar.weekdaySymbols
        return HStack(spacing: 0) {
            ForEach(1...7, id: \.self) { weekday in
                let selected = settings.isDaySelected(weekday)
                Button { settings.toggleDay(weekday) } label: {
                    Text(symbols[weekday - 1])
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(selected ? Color.accentColor : Color.gray.opacity(0.35)))
                }
                .buttonStyle(.plain)
                .frame(maxWidth: .infinity)
                .disabled(settings.preferences.remindsEveryDay)
                .accessibilityLabel(fullNames[weekday - 1])
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .padding(.horizontal, 8)
        .padding(.bottom, 16)
    }

    private func timeRow(settings: NotificationSettings) -> some View {
        @Bindable var settings = settings
        return VStack(spacing: 0) {
            HStack {
                Text("Remind me at")
                Spacer()
                Button { withAnimation { isPickingTime.toggle() } } label: {
                    Text(settings.reminderTime.formatted(date: .omitted, time: .shortened))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Color.gray.opacity(0.15)))
                }
                .buttonStyle(.plain)
            }
            .padding(16)

            if isPickingTime {
                DatePicker("Reminder time", selection: $settings.reminderTime, displayedComponents: .hourAndMinute)
                    .datePickerStyle(.wheel)
                    .labelsHidden()
                    .frame(maxWidth: .infinity)
            }
        }
    }
}

/// A title (and optional subtitle) with a green switch on the right
private struct ToggleRow: View {
    let title: LocalizedStringKey
    var subtitle: LocalizedStringKey? = nil
    @Binding var isOn: Bool

    var body: some View {
        Toggle(isOn: $isOn) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                if let subtitle {
                    Text(subtitle)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .tint(Color.diversityGood)
        .padding(16)
    }
}

#Preview {
    NotificationsView(preview: NotificationContent(daysSinceLastLog: 1, currentStreak: 3, plantsPerWeekCount: 12, laggingGroup: nil))
        .environment(NotificationSettings())
}
