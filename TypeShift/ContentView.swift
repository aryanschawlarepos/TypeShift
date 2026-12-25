import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: SettingsStore

    var body: some View {
        Group {
            if store.onboardingCompleted {
                RootTabView()
            } else {
                OnboardingView()
            }
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(SettingsStore())
}
