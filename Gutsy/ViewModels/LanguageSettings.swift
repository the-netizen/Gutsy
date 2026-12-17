import Foundation
import Observation

enum AppLanguage: String, CaseIterable, Identifiable {
    case english = "en"
    case arabic = "ar"

    var id: String { rawValue }

    /// Always shown in its own language so people can find it
    var name: String {
        switch self {
        case .english: "English"
        case .arabic: "عربي"
        }
    }

    var flag: String {
        switch self {
        case .english: "🇺🇸"
        case .arabic: "🇸🇦"
        }
    }
}

/// The user's chosen app language. Only the choice is stored for now;
/// translating the app and right-to-left layout come in a later stage.
@MainActor
@Observable
final class LanguageSettings {
    var language: AppLanguage {
        didSet { defaults.set(language.rawValue, forKey: Self.storageKey) }
    }

    private let defaults: UserDefaults
    private static let storageKey = "appLanguage"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        language = defaults.string(forKey: Self.storageKey).flatMap(AppLanguage.init) ?? .english
    }
}
