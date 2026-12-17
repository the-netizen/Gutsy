import SwiftUI

/// Shared layout for the Preferences screens: back button, centred title and a scrolling body.
struct PreferenceScreen<Content: View>: View {
    let title: LocalizedStringKey
    @ViewBuilder let content: Content
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            topBar
            ScrollView {
                VStack(alignment: .leading, spacing: 16) { content }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 24)
            }
        }
        .background(Color.bg)
    }

    private var topBar: some View {
        ZStack {
            Text(title).font(.title2)
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "chevron.left")
                        .font(.headline)
                        .foregroundStyle(Color.accentColor)
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(Color.component).shadow(color: .black.opacity(0.1), radius: 6, y: 2))
                }
                .accessibilityLabel("Back")
                Spacer()
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
    }
}

extension View {
    /// White rounded card used for grouped settings
    func preferenceCard() -> some View {
        background(RoundedRectangle(cornerRadius: 20).fill(Color.component))
    }
}
