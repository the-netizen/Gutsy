import SwiftUI

/// The four navigable destinations in the floating tab bar.
enum AppTab: String, CaseIterable, Identifiable, Hashable {
    case home
    case discover
    case progress
    case profile

    var id: String { rawValue }

    // Labels
    var title: String {
        switch self {
        case .home: return "Home"
        case .discover: return "Discover"
        case .progress: return "Progress"
        case .profile: return "Profile"
        }
    }

    // Icons
    var systemImage: String {
        switch self {
        case .home: return "house"
        case .discover: return "safari"
        case .progress: return "chart.bar"
        case .profile: return "person"
        }
    }

    // When selected
    var selectedSystemImage: String {
        switch self {
        case .home: return "house.fill"
        case .discover: return "safari.fill"
        case .progress: return "chart.bar.fill"
        case .profile: return "person.fill"
        }
    }

    /// Tabs rendered to the left of the camera button.
    static let leading: [AppTab] = [.home, .discover]

    /// Tabs rendered to the right of the camera button.
    static let trailing: [AppTab] = [.progress, .profile]
}
