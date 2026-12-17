import SwiftUI
import UIKit
import Observation

enum AppTheme: String, CaseIterable, Identifiable {
    case light, dark, system

    var id: String { rawValue }

    var title: LocalizedStringKey {
        switch self {
        case .light: "Light"
        case .dark: "Dark"
        case .system: "System"
        }
    }

    /// Plain string for the Profile row, which shows the current choice as a value
    var name: String {
        switch self {
        case .light: "Light"
        case .dark: "Dark"
        case .system: "System"
        }
    }

    /// nil means "follow the phone's setting"
    var colorScheme: ColorScheme? {
        switch self {
        case .light: .light
        case .dark: .dark
        case .system: nil
        }
    }

    var interfaceStyle: UIUserInterfaceStyle {
        switch self {
        case .light: .light
        case .dark: .dark
        case .system: .unspecified
        }
    }
}

/// The user's theme and text size choices.
///
/// `choice` is what the Appearance screen is previewing. The rest of the app only follows `saved`,
/// so nothing changes outside that screen until `save()` is called.
@MainActor
@Observable
final class AppearanceSettings {
    /// Steps on the text size slider, smallest to largest (`.large` is the iOS default)
    static let textSizes: [DynamicTypeSize] = [.xSmall, .small, .medium, .large, .xLarge, .xxLarge, .xxxLarge]
    private static let defaultSizeIndex = 3

    /// The three values that make up the user's choice
    struct Choice: Equatable {
        var theme: AppTheme = .system
        var followsSystemTextSize = true
        var textSizeIndex = AppearanceSettings.defaultSizeIndex

        /// nil while following the system text size
        var textSize: DynamicTypeSize? {
            followsSystemTextSize ? nil : AppearanceSettings.textSizes[textSizeIndex]
        }
    }

    /// What's on screen right now, saved or not
    var choice: Choice
    private(set) var saved: Choice

    var theme: AppTheme {
        get { choice.theme }
        set { choice.theme = newValue }
    }

    var hasUnsavedChanges: Bool { choice != saved }

    var savedTheme: AppTheme { saved.theme }

    /// The text size the Appearance screen should preview, including the phone's own size when following the system
    var previewTextSize: DynamicTypeSize {
        choice.textSize ?? DynamicTypeSize(UIApplication.shared.preferredContentSizeCategory) ?? .large
    }

    private let defaults: UserDefaults

    private enum Keys {
        static let theme = "appearance.theme"
        static let followSystem = "appearance.followSystemTextSize"
        static let sizeIndex = "appearance.textSizeIndex"
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        var loaded = Choice()
        loaded.theme = defaults.string(forKey: Keys.theme).flatMap(AppTheme.init) ?? .system
        loaded.followsSystemTextSize = defaults.object(forKey: Keys.followSystem) as? Bool ?? true
        let savedIndex = defaults.object(forKey: Keys.sizeIndex) as? Int ?? Self.defaultSizeIndex
        loaded.textSizeIndex = min(max(savedIndex, 0), Self.textSizes.count - 1)
        choice = loaded
        saved = loaded
    }

    func save() {
        saved = choice
        defaults.set(choice.theme.rawValue, forKey: Keys.theme)
        defaults.set(choice.followsSystemTextSize, forKey: Keys.followSystem)
        defaults.set(choice.textSizeIndex, forKey: Keys.sizeIndex)
    }

    /// Drops any preview that wasn't saved
    func revert() {
        choice = saved
    }

    /// Turning "Follow system size" off starts the slider at the size the user is already seeing
    func startCustomTextSize(from current: DynamicTypeSize) {
        choice.textSizeIndex = Self.textSizes.firstIndex { $0 >= current } ?? Self.textSizes.count - 1
        choice.followsSystemTextSize = false
    }
}

// MARK: - Applying the choice

private extension DynamicTypeSize {
    var contentSizeCategory: UIContentSizeCategory {
        switch self {
        case .xSmall: .extraSmall
        case .small: .small
        case .medium: .medium
        case .large: .large
        case .xLarge: .extraLarge
        case .xxLarge: .extraExtraLarge
        default: .extraExtraExtraLarge
        }
    }
}

private struct AppearanceModifier: ViewModifier {
    let settings: AppearanceSettings

    func body(content: Content) -> some View {
        content
            // Set on the window rather than in SwiftUI, so full-screen covers and sheets follow
            // along instead of keeping their old theme. Only saved choices get here.
            .onChange(of: settings.saved, initial: true) { _, choice in
                Self.apply(choice)
            }
    }

    private static func apply(_ choice: AppearanceSettings.Choice) {
        let windows = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
        for window in windows {
            window.overrideUserInterfaceStyle = choice.theme.interfaceStyle
            if let size = choice.textSize {
                window.traitOverrides.preferredContentSizeCategory = size.contentSizeCategory
            } else {
                window.traitOverrides.remove(UITraitPreferredContentSizeCategory.self)
            }
        }
    }
}

extension View {
    /// Applies the user's chosen theme and text size to the whole app. Use once, at the root.
    func appearance(_ settings: AppearanceSettings) -> some View {
        modifier(AppearanceModifier(settings: settings))
    }
}
