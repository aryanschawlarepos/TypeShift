import SwiftUI

struct FontPickerView: View {
    @EnvironmentObject private var store: SettingsStore
    @Binding var fontFamily: String
    @State private var filter: FontLibraryFilter = .all
    @State private var query = ""

    private var fonts: [FontRecord] {
        filteredFonts(filter: filter, query: query, settings: store.settings)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            TextField("Search fonts", text: $query)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(libraryFilters(settings: store.settings), id: \.self) { item in
                        FilterBubble(title: filterTitle(item, settings: store.settings), selected: filter == item) {
                            filter = item
                        }
                    }
                }
            }
            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(fonts) { font in
                        FontChoiceRow(
                            font: font,
                            selected: font.family == fontFamily,
                            favorite: store.isFavorite(font.id),
                            onSelect: {
                                fontFamily = font.family
                                store.rememberRecent(font.id)
                            },
                            onFavorite: { store.toggleFavorite(font.id) }
                        )
                    }
                }
            }
            .frame(maxHeight: 280)
            if fonts.isEmpty {
                Text("No fonts match this filter.")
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
