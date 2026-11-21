import SwiftUI

/// Reusable small circular icon-only button — used for the back, gallery, and flip-camera controls.
struct IconButton: View {
    let systemImage: String
    let action: () -> Void
    var tint: Color = .white

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.title2.weight(.semibold))
                .foregroundColor(tint)
                .padding(12)
                .background(Color(.systemGray))
                .clipShape(Circle())
        }
    }
}

#Preview {
    HStack(spacing: 16) {
        IconButton(systemImage: "chevron.left", action: {})
        IconButton(systemImage: "photo.on.rectangle", action: {})
        IconButton(systemImage: "arrow.triangle.2.circlepath.camera", action: {})
    }
    .padding()
//    .background(.gray)
}
