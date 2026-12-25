import SwiftUI

struct GroupsView: View {
    @EnvironmentObject private var store: SettingsStore

    var body: some View {
        NavigationStack {
            List {
                if store.settings.groups.isEmpty {
                    Text("Groups will let one style cover several sites. A site can belong to one group.")
                        .foregroundStyle(.secondary)
                }
                ForEach(store.settings.groups.sorted { $0.order < $1.order }) { group in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(group.name)
                        Text(group.enabled ? "On" : "Off")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Groups")
        }
    }
}
