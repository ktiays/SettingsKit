import SwiftUI

struct SettingsSidebar<SectionID: Hashable, Destination: Hashable>: View {
    let catalog: SettingsCatalog<SectionID>
    let navigation: SettingsNavigation<SectionID, Destination>
    let searchText: String
    @State private var expandedGroups: Set<String> = []
    @State private var knownGroups: Set<String> = []

    var body: some View {
        List(selection: selection) {
            ForEach(catalog.filteredGroups(matching: searchText)) { group in
                if let title = group.title, group.isCollapsible {
                    SwiftUI.Section(isExpanded: expansion(for: group)) {
                        rows(in: group)
                    } header: {
                        Text(title)
                    }
                } else if let title = group.title {
                    SwiftUI.Section(title) {
                        rows(in: group)
                    }
                } else {
                    SwiftUI.Section {
                        rows(in: group)
                    }
                }
            }
        }
        .listStyle(.sidebar)
        .toolbar(removing: .sidebarToggle)
        .accessibilityIdentifier("settings.sidebar")
        .overlay {
            if !searchText.isEmpty, catalog.filteredGroups(matching: searchText).isEmpty {
                ContentUnavailableView.search(text: searchText)
                    .allowsHitTesting(false)
            }
        }
        .onChange(of: catalog.groups.map(\.id), initial: true) { _, identifiers in
            let current = Set(identifiers)
            expandedGroups.formIntersection(current)
            for group in catalog.groups where !knownGroups.contains(group.id) && group.isInitiallyExpanded {
                expandedGroups.insert(group.id)
            }
            knownGroups = current
            revealSelection()
        }
        .onChange(of: navigation.location?.section) { _, _ in
            revealSelection()
        }
    }

    private var selection: Binding<SectionID?> {
        Binding {
            navigation.location?.section
        } set: { section in
            if let section {
                navigation.select(section)
            }
        }
    }

    private func rows(in group: SettingsGroup<SectionID>) -> some View {
        ForEach(group.sections) { section in
            if let image = section.image, let color = section.iconColor {
                Label {
                    Text(section.title)
                } icon: {
                    SettingsSectionIcon(image: image, isSystemImage: section.systemImage != nil, color: color)
                }
                .labelStyle(SettingsSectionLabelStyle())
                .tag(section.id)
            } else {
                Label {
                    Text(section.title)
                } icon: {
                    if let image = section.image {
                        if section.systemImage != nil {
                            image.foregroundStyle(.secondary)
                        } else {
                            image
                                .resizable()
                                .scaledToFit()
                                .foregroundStyle(.secondary)
                                .frame(width: 16, height: 16)
                        }
                    }
                }
                .tag(section.id)
            }
        }
    }

    private func expansion(for group: SettingsGroup<SectionID>) -> Binding<Bool> {
        Binding {
            !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || expandedGroups.contains(group.id)
        } set: { isExpanded in
            guard searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                return
            }
            if isExpanded {
                expandedGroups.insert(group.id)
            } else {
                expandedGroups.remove(group.id)
            }
        }
    }

    private func revealSelection() {
        guard
            let selection = navigation.location?.section,
            let group = catalog.groups.first(where: {
                $0.sections.contains {
                    $0.id == selection
                }
            })
        else {
            return
        }
        expandedGroups.insert(group.id)
    }
}

/// The sidebar preserves the optical margins of system symbols and scales custom images to fit.
private struct SettingsSectionIcon: View {
    let image: Image
    let isSystemImage: Bool
    let color: Color

    private static let size: CGFloat = 20
    private static let customImageSize: CGFloat = 13
    private static let cornerRadius: CGFloat = 5

    var body: some View {
        Group {
            if isSystemImage {
                image.font(.system(size: 12, weight: .medium))
            } else {
                image
                    .resizable()
                    .scaledToFit()
                    .fontWeight(.medium)
                    .frame(width: Self.customImageSize, height: Self.customImageSize)
            }
        }
        .foregroundStyle(.white)
        .frame(width: Self.size, height: Self.size)
        .background {
            // The shadow keeps the icon distinct from a selection highlight of the same color.
            RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous)
                .fill(color.gradient)
                .shadow(color: .black.opacity(0.3), radius: 1, y: 0.5)
        }
        .accessibilityHidden(true)
    }
}

/// Places a colored section icon and its title with the spacing of the system settings sidebar.
private struct SettingsSectionLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 8) {
            configuration.icon
            configuration.title
        }
    }
}
