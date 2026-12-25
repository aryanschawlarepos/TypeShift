import SwiftUI

struct FontsView: View {
    @EnvironmentObject private var store: SettingsStore
    @State private var query = ""
    @State private var filter: FontLibraryFilter = .all
    @State private var selectedFontID: String?
    @State private var editingGroup: FontGroup?

    private var fonts: [FontRecord] {
        filteredFonts(filter: filter, query: query, settings: store.settings)
    }

    private var selectedFont: FontRecord? {
        TypeShiftSettings.bundledFonts.first(where: { $0.id == selectedFontID }) ?? fonts.first
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if let selectedFont {
                        previewCard(selectedFont)
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(libraryFilters(settings: store.settings), id: \.self) { item in
                                FilterBubble(title: filterTitle(item, settings: store.settings), selected: filter == item) {
                                    filter = item
                                }
                            }
                        }
                        .padding(.horizontal, 2)
                    }

                    if fonts.isEmpty {
                        emptyState
                    } else {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 156), spacing: 12)], spacing: 12) {
                            ForEach(fonts) { font in
                                FontBubble(
                                    font: font,
                                    selected: font.id == selectedFont?.id,
                                    favorite: store.isFavorite(font.id),
                                    onSelect: {
                                        selectedFontID = font.id
                                        store.rememberRecent(font.id)
                                    },
                                    onFavorite: { store.toggleFavorite(font.id) }
                                )
                                .contextMenu {
                                    Button(store.isFavorite(font.id) ? "Remove Favorite" : "Add Favorite") {
                                        store.toggleFavorite(font.id)
                                    }
                                    ForEach(store.settings.fontGroups) { group in
                                        Button(group.fontIDs.contains(font.id) ? "Remove from \(group.name)" : "Add to \(group.name)") {
                                            store.toggleFont(font.id, inGroup: group.id)
                                        }
                                    }
                                    Button("New Group with This Font") {
                                        editingGroup = FontGroup(name: "", fontIDs: [font.id])
                                    }
                                }
                            }
                        }
                    }

                    groupsSection
                }
                .padding(16)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Fonts")
            .searchable(text: $query, prompt: "Search fonts")
            .toolbar {
                Button("New Group", systemImage: "plus") {
                    editingGroup = FontGroup(name: "")
                }
            }
            .sheet(item: $editingGroup) { group in
                FontGroupEditorView(group: group)
            }
        }
    }

    private func previewCard(_ font: FontRecord) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(font.family)
                    .font(.custom(font.family, size: 28))
                Spacer()
                Button {
                    store.toggleFavorite(font.id)
                } label: {
                    Image(systemName: store.isFavorite(font.id) ? "star.fill" : "star")
                        .font(.title3)
                }
                .accessibilityLabel(store.isFavorite(font.id) ? "Remove favorite" : "Add favorite")
            }
            Text("The quick brown fox jumps over the lazy dog.")
                .font(.custom(font.family, size: 20))
            Text("Sphinx of black quartz, judge my vow.")
                .font(.custom(font.family, size: 17))
                .foregroundStyle(.secondary)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 28, style: .continuous))
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(filter == .favorites ? "No favorites yet" : "Nothing in this bubble")
                .font(.headline)
            Text(filter == .favorites ? "Tap the star on a font bubble to keep it here." : "Try another bubble or clear the search.")
                .foregroundStyle(.secondary)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var groupsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Font groups")
                .font(.headline)
            if store.settings.fontGroups.isEmpty {
                Text("Create a group for evening reading, dyslexia-friendly faces, or any set you want close at hand.")
                    .foregroundStyle(.secondary)
            }
            ForEach(store.settings.fontGroups) { group in
                Button {
                    editingGroup = group
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(group.name)
                                .foregroundStyle(.primary)
                            Text("\(group.fontIDs.count) fonts")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .foregroundStyle(.tertiary)
                    }
                    .padding(14)
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                .buttonStyle(.plain)
                .contextMenu {
                    Button("Delete Group", role: .destructive) {
                        store.deleteFontGroup(id: group.id)
                        if filter == .group(group.id) { filter = .all }
                    }
                }
            }
        }
    }
}

struct FontGroupEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: SettingsStore
    @State private var group: FontGroup

    init(group: FontGroup) {
        _group = State(initialValue: group)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    TextField("Group name", text: $group.name)
                        .textFieldStyle(.roundedBorder)
                    Text("Tap bubbles to add or remove fonts.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    FlowLayout(spacing: 8) {
                        ForEach(TypeShiftSettings.bundledFonts) { font in
                            let included = group.fontIDs.contains(font.id)
                            Button {
                                if included {
                                    group.fontIDs.removeAll { $0 == font.id }
                                } else {
                                    group.fontIDs.append(font.id)
                                }
                            } label: {
                                Text(font.family)
                                    .font(.custom(font.family, size: 15))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(Capsule().fill(included ? Color.accentColor : Color.secondary.opacity(0.12)))
                                    .foregroundStyle(included ? Color.white : Color.primary)
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(included ? .isSelected : [])
                        }
                    }
                }
                .padding(16)
            }
            .navigationTitle(group.name.isEmpty ? "New Font Group" : group.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        store.upsertFontGroup(group)
                        dismiss()
                    }
                    .disabled(group.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}
