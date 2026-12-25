import SwiftUI

struct SitesView: View {
    @EnvironmentObject private var store: SettingsStore
    @State private var showingNewSite = false
    @State private var editingSite: SiteRule?

    var body: some View {
        NavigationStack {
            List {
                if store.settings.sites.isEmpty {
                    Text("No site styles yet. Add a domain to start restyling text.")
                        .foregroundStyle(.secondary)
                }
                ForEach(store.settings.sites) { site in
                    Button {
                        editingSite = site
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(site.pattern)
                                .foregroundStyle(.primary)
                            Text(site.enabled ? site.matchKind.title : "Off")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .onDelete { offsets in
                    offsets.map { store.settings.sites[$0].id }.forEach(store.deleteSite)
                }
            }
            .navigationTitle("Sites")
            .toolbar {
                Button("Add Site", systemImage: "plus") {
                    showingNewSite = true
                }
            }
            .sheet(isPresented: $showingNewSite) {
                SiteEditorView(site: SiteRule(pattern: ""))
            }
            .sheet(item: $editingSite) { site in
                SiteEditorView(site: site)
            }
        }
    }
}

struct SiteEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: SettingsStore
    @State private var site: SiteRule
    @State private var style: TextStyle

    init(site: SiteRule) {
        _site = State(initialValue: site)
        _style = State(initialValue: site.style ?? .default)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Match") {
                    TextField("example.com or example.com/articles", text: $site.pattern)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Picker("Match", selection: $site.matchKind) {
                        ForEach(MatchKind.allCases) { kind in
                            Text(kind.title).tag(kind)
                        }
                    }
                    Toggle("Enabled", isOn: $site.enabled)
                }
                Section("Style") {
                    StyleEditorView(style: $style)
                }
            }
            .navigationTitle(site.pattern.isEmpty ? "New Site" : site.pattern)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        var next = site
                        next.pattern = site.pattern.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                        next.style = style.sanitized()
                        store.upsertSite(next)
                        dismiss()
                    }
                    .disabled(site.pattern.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}
