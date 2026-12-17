import SwiftUI

/// Theme (light / dark / system) and text size. Changes apply to the whole app immediately.
struct AppearanceView: View {
    @Environment(AppearanceSettings.self) private var settings
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        @Bindable var settings = settings

        PreferenceScreen(title: "Appearance") {
            sectionTitle("Theme")
            HStack(alignment: .top, spacing: 12) {
                ForEach(AppTheme.allCases) { theme in
                    ThemeOption(theme: theme, isSelected: settings.theme == theme) {
                        settings.theme = theme
                    }
                }
            }
            .padding(16)
            .preferenceCard()

            sectionTitle("Text size")
            VStack(spacing: 0) {
                Toggle("Follow system size", isOn: Binding(
                    get: { settings.choice.followsSystemTextSize },
                    set: { follow in
                        if follow {
                            settings.choice.followsSystemTextSize = true
                        } else {
                            settings.startCustomTextSize(from: settings.previewTextSize)
                        }
                    }
                ))
                .tint(Color.diversityGood)
                .padding(16)

                Divider().padding(.leading, 16)

                VStack(spacing: 16) {
                    HStack(spacing: 12) {
                        Text("A").font(.caption.bold())
                        Slider(
                            value: Binding(
                                get: { Double(settings.choice.textSizeIndex) },
                                set: { settings.choice.textSizeIndex = Int($0.rounded()) }
                            ),
                            in: 0...Double(AppearanceSettings.textSizes.count - 1),
                            step: 1
                        )
                        .tint(Color.accentColor)
                        Text("A").font(.title2.bold())
                    }
                    .foregroundStyle(.secondary)

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Today's plants").font(.headline)
                        Text("Spinach, lentils and a handful of almonds. 3 new plants this week.")
                            .font(.subheadline)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .background(RoundedRectangle(cornerRadius: 16).fill(Color.accentColor.opacity(0.15)))
                }
                .padding(16)
                .disabled(settings.choice.followsSystemTextSize)
                .opacity(settings.choice.followsSystemTextSize ? 0.4 : 1)
            }
            .preferenceCard()
        }
        .safeAreaInset(edge: .bottom) {
            if settings.hasUnsavedChanges { saveButton }
        }
        .animation(.default, value: settings.hasUnsavedChanges)
        // The preview lives in this screen only. The rest of the app changes when the choice is saved.
        .preferredColorScheme(settings.choice.theme.colorScheme)
        .dynamicTypeSize(settings.previewTextSize)
        .onDisappear { settings.revert() }
    }

    private var saveButton: some View {
        Button {
            settings.save()
            dismiss()
        } label: {
            Text("Save changes")
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(Capsule().fill(Color.accentColor))
                .foregroundStyle(.white)
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 8)
    }

    private func sectionTitle(_ text: LocalizedStringKey) -> some View {
        Text(text).font(.title3)
    }
}

/// One of the mini phone previews in the theme picker
private struct ThemeOption: View {
    let theme: AppTheme
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                preview
                    .frame(height: 110)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(isSelected ? Color.accentColor : Color.gray.opacity(0.25),
                                    lineWidth: isSelected ? 3 : 1)
                    )
                HStack(spacing: 4) {
                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                    }
                    Text(theme.title).font(.subheadline.weight(.semibold))
                }
                .foregroundStyle(isSelected ? Color.accentColor : Color.primary)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    @ViewBuilder
    private var preview: some View {
        switch theme {
        case .light:
            MiniScreen(background: Color(white: 0.94), card: .white)
        case .dark:
            MiniScreen(background: Color(white: 0.07), card: Color(white: 0.2))
        case .system:
            // Left half light, right half dark
            HStack(spacing: 0) {
                MiniScreen(background: Color(white: 0.94), card: .white)
                MiniScreen(background: Color(white: 0.07), card: Color(white: 0.2))
            }
        }
    }
}

/// A tiny stand-in for an app screen: a title bar and two cards
private struct MiniScreen: View {
    let background: Color
    let card: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Capsule().fill(Color.gray.opacity(0.5)).frame(width: 24, height: 6)
            RoundedRectangle(cornerRadius: 6).fill(card).frame(height: 20)
            RoundedRectangle(cornerRadius: 6).fill(card).frame(height: 20)
            Spacer(minLength: 0)
        }
        .padding(10)
        .frame(maxWidth: .infinity)
        .background(background)
    }
}

#Preview {
    AppearanceView()
        .environment(AppearanceSettings())
}
