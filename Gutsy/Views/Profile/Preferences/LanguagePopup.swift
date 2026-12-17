import SwiftUI

/// "Select Language" popup: tap a language to choose it
struct LanguagePopup: View {
    @Environment(LanguageSettings.self) private var settings
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 20) {
            ZStack {
                Text("Select Language").font(.title3.weight(.semibold))
                HStack {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.headline)
                            .foregroundStyle(Color.accentColor)
                            .frame(width: 44, height: 44)
                            .background(Circle().fill(Color.component).shadow(color: .black.opacity(0.1), radius: 6, y: 2))
                    }
                    .accessibilityLabel("Close")
                    Spacer()
                }
            }

            VStack(spacing: 12) {
                ForEach(AppLanguage.allCases) { language in
                    option(language)
                }
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Color.bg)
    }

    private func option(_ language: AppLanguage) -> some View {
        let selected = settings.language == language
        return Button {
            settings.language = language
            dismiss()
        } label: {
            HStack(spacing: 8) {
                Text(language.flag)
                Text(language.name).font(.headline)
                Spacer()
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(Color.accentColor)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(Capsule().fill(selected ? Color.accentColor.opacity(0.15) : Color.gray.opacity(0.12)))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

#Preview {
    LanguagePopup()
        .environment(LanguageSettings())
}
