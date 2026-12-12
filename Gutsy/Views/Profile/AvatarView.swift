import SwiftUI

/// Circular profile picture: a Gutsy buddy on a card background, or the user's own photo.
struct AvatarView: View {
    let avatar: ProfileAvatar
    let size: CGFloat

    var body: some View {
        content
            .frame(width: size, height: size)
            .background(Color.component)
            .clipShape(Circle())
    }

    @ViewBuilder
    private var content: some View {
        switch avatar {
        case .buddy(let group):
            buddy(group)
        case .photo(let filename):
            if let image = ImageStorage.load(from: filename) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                buddy(.fruits) // photo file missing, fall back to the default
            }
        }
    }

    private func buddy(_ group: SuperSixGroups) -> some View {
        Image(group.bacteriaImage)
            .resizable()
            .scaledToFit()
            .padding(size * 0.1)
    }
}
