import SwiftUI

struct RootTabView: View {
    var body: some View {
        TabView {
            SitesView()
                .tabItem { Label("Sites", systemImage: "globe") }
            GroupsView()
                .tabItem { Label("Groups", systemImage: "folder") }
            FontsView()
                .tabItem { Label("Fonts", systemImage: "textformat") }
            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape") }
        }
    }
}

#Preview {
    RootTabView()
        .environmentObject(SettingsStore())
}
