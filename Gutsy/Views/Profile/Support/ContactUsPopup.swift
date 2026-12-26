import SwiftUI

/// "How can we help you?" popup with the three ways to reach us. The caller handles what each choice opens.
struct ContactUsPopup: View {
    let onSelect: (SupportOption) -> Void

    var body: some View {
        VStack(spacing: 20) {
            Text("How can we help you?")
                .font(.title3.weight(.semibold))

            Image("support_whatsup")
                .resizable()
                .scaledToFit()
                .frame(height: 100)
                .accessibilityHidden(true)

            VStack(spacing: 12) {
                optionButton("Suggestion", icon: "lightbulb", option: .suggestion)
                optionButton("Help and support", icon: "envelope", option: .help)
                optionButton("Bug report", icon: "exclamationmark.triangle.fill", option: .bugReport)
            }

            Text("We read every message and reply within a few days.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Color.bg)
    }

    private func optionButton(_ title: LocalizedStringKey, icon: String, option: SupportOption) -> some View {
        Button { onSelect(option) } label: {
            HStack(spacing: 10) {
                Image(systemName: icon)
                Text(title)
            }
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Capsule().fill(Color.accentColor))
            .foregroundStyle(.white)
        }
    }
}

#Preview {
    ContactUsPopup { _ in }
}
