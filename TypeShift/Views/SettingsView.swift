import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: SettingsStore
    @State private var style: TextStyle = .default

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Enable TypeShift", isOn: Binding(
                        get: { store.settings.globalEnabled },
                        set: { store.setGlobalEnabled($0) }
                    ))
                }
                Section("Default style") {
                    StyleEditorView(style: $style)
                    Button("Save default style") {
                        store.updateDefaultStyle(style)
                    }
                }
                Section("About") {
                    Text("Settings stay on this device in the TypeShift App Group. There are no accounts, analytics, or network calls.")
                    Text("Closed Shadow DOM, some strict font policies, Reader View, and in-app browsers cannot be fully restyled.")
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Settings")
            .onAppear {
                style = store.settings.defaultStyle
            }
        }
    }
}
