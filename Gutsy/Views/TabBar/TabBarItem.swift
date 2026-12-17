import SwiftUI

/// A single icon + label button inside `FloatingTabBar`
struct TabBarItem: View {
    let tab: AppTab
    @Binding var selection: AppTab

    private var isSelected: Bool { selection == tab }

    var body: some View {
        Button {
            // Animate the pill sliding to the newly selected tab.
            withAnimation(.easeInOut(duration: 0.2)) { selection = tab }
        } label: {
            VStack(spacing: 4) {
                Image(systemName: isSelected ? tab.selectedSystemImage : tab.systemImage)
                    .font(.system(size: 22, weight: .regular))
                    .frame(height: 26) // fixed so mixed glyph heights don't shift the label
                Text(tab.title)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            // Fixed-width tabs: stop growing before labels break mid-word
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
            // Selected = accent; unselected = primary text colour.
            .foregroundStyle(isSelected ? Color.accentColor : Color.primary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background {
                // Soft grey pill behind the active tab
                Capsule()
                    .fill(Color.primary.opacity(isSelected ? 0.06 : 0))
            }
            .contentShape(Capsule()) // whole pill area is tappable, not just the glyph
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tab.title)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }
}

private struct TabBarItemPreview: View {
    @State private var selection: AppTab = .home
    var body: some View {
        HStack {
            ForEach(AppTab.allCases) { tab in
                TabBarItem(tab: tab, selection: $selection)
            }
        }
        .padding()
        .background(Color.bg)
    }
}

#Preview {
    TabBarItemPreview()
}
