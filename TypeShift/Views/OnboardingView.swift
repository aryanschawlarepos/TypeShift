import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject private var store: SettingsStore

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("Restyle text on the sites you choose.")
                        .font(.largeTitle.weight(.bold))
                    Text("TypeShift is a Safari extension. iOS keeps extensions off until you turn them on and allow website access.")
                        .font(.body)
                        .foregroundStyle(.secondary)

                    step(number: 1, title: "Open Settings", detail: "Go to Apps, then Safari, then Extensions.")
                    screenshotPlaceholder("Settings path")
                    step(number: 2, title: "Turn on TypeShift", detail: "Enable the extension, then tap TypeShift.")
                    screenshotPlaceholder("Extension toggle")
                    step(number: 3, title: "Allow websites", detail: "Choose All Websites, or allow the sites you want to restyle.")
                    screenshotPlaceholder("Website access")
                    step(number: 4, title: "Open a page in Safari", detail: "Use the extensions button to turn TypeShift on for that site and preview the style.")
                    screenshotPlaceholder("Safari popup")

                    Button("I've enabled the extension") {
                        store.completeOnboarding()
                    }
                    .buttonStyle(.borderedProminent)
                    .frame(maxWidth: .infinity)
                }
                .padding(24)
            }
            .navigationTitle("TypeShift")
        }
    }

    private func step(number: Int, title: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("\(number). \(title)")
                .font(.headline)
            Text(detail)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }

    private func screenshotPlaceholder(_ label: String) -> some View {
        RoundedRectangle(cornerRadius: 16, style: .continuous)
            .fill(Color.secondary.opacity(0.12))
            .frame(height: 140)
            .overlay {
                Text("Screenshot placeholder: \(label)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityLabel("Screenshot placeholder for \(label)")
    }
}

#Preview {
    OnboardingView()
        .environmentObject(SettingsStore())
}
