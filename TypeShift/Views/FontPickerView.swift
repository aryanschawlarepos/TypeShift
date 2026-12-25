import SwiftUI

struct FontPickerView: View {
    @EnvironmentObject private var store: SettingsStore
    @Binding var fontFamily: String
    @State private var filter: FontLibraryFilter = .all

    private var fonts: [FontRecord] {
        filteredFonts(filter: filter, query: "", settings: store.settings)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(libraryFilters(settings: store.settings), id: \.self) { item in
                        FilterBubble(title: filterTitle(item, settings: store.settings), selected: filter == item) {
                            filter = item
                        }
                    }
                }
            }
            FlowLayout(spacing: 8) {
                ForEach(fonts) { font in
                    Button {
                        fontFamily = font.family
                        store.rememberRecent(font.id)
                    } label: {
                        Text(font.family)
                            .font(.custom(font.family, size: 15))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(
                                Capsule().fill(font.family == fontFamily ? Color.accentColor : Color.secondary.opacity(0.12))
                            )
                            .foregroundStyle(font.family == fontFamily ? Color.white : Color.primary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(font.family == fontFamily ? .isSelected : [])
                }
            }
            if fonts.isEmpty {
                Text("No fonts in this bubble yet.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

func libraryFilters(settings: TypeShiftSettings) -> [FontLibraryFilter] {
    var filters: [FontLibraryFilter] = [.all, .favorites, .recent]
    for category in ["accessibility", "serif", "sans", "mono"] {
        filters.append(.category(category))
    }
    for group in settings.fontGroups {
        filters.append(.group(group.id))
    }
    return filters
}

func filterTitle(_ filter: FontLibraryFilter, settings: TypeShiftSettings) -> String {
    switch filter {
    case .all: return "All"
    case .favorites: return "Favorites"
    case .recent: return "Recent"
    case .category(let category):
        switch category {
        case "accessibility": return "Accessibility"
        case "serif": return "Serif"
        case "sans": return "Sans"
        case "mono": return "Mono"
        default: return category.capitalized
        }
    case .group(let id):
        return settings.fontGroups.first(where: { $0.id == id })?.name ?? "Group"
    }
}

func filteredFonts(filter: FontLibraryFilter, query: String, settings: TypeShiftSettings) -> [FontRecord] {
    let catalog = TypeShiftSettings.bundledFonts
    let scoped: [FontRecord]
    switch filter {
    case .all:
        scoped = catalog
    case .favorites:
        scoped = settings.favoriteFontIDs.compactMap { id in catalog.first(where: { $0.id == id }) }
    case .recent:
        scoped = settings.recentFontIDs.compactMap { id in catalog.first(where: { $0.id == id }) }
    case .category(let category):
        scoped = catalog.filter { $0.category == category }
    case .group(let id):
        let ids = settings.fontGroups.first(where: { $0.id == id })?.fontIDs ?? []
        scoped = ids.compactMap { fontID in catalog.first(where: { $0.id == fontID }) }
    }

    let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty else { return scoped }
    return scoped.filter {
        $0.family.localizedCaseInsensitiveContains(trimmed) || $0.category.localizedCaseInsensitiveContains(trimmed)
    }
}
