import SwiftUI

/// Temporary body for tabs whose real content hasn't been built yet
struct TabPagePlaceholder: View {
    let subtitle: String

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                Image("gutsy_logo")
                    .resizable()
                    .scaledToFit()
                    .frame(height: 28)
                    .padding(.top, 16)

                Text(subtitle)
                    .font(.body)
                    .foregroundStyle(.secondary)

                Spacer(minLength: 120)

                Text("Coming soon")
                    .font(.headline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                Spacer(minLength: 100)
            }
            .padding(.horizontal, 16)
        }
        .background(Color.bg)
    }
}

#Preview {
    TabPagePlaceholder(subtitle: "Learn about your gut microbiome")
}
