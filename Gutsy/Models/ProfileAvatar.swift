import Foundation

/// The user's profile picture: one of the Gutsy buddies, or their own photo.
enum ProfileAvatar: Codable, Equatable {
    case buddy(SuperSixGroups)
    case photo(String)          // filename saved through ImageStorage

    /// Pink buddy
    static let `default` = ProfileAvatar.buddy(.fruits)
}
