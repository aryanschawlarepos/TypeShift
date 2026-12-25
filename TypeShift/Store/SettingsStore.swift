import Combine
import Foundation

@MainActor
final class SettingsStore: ObservableObject {
    @Published var settings: TypeShiftSettings
    @Published var onboardingCompleted: Bool

    init() {
        settings = SharedSettingsStore.load()
        onboardingCompleted = SharedSettingsStore.onboardingCompleted()
    }

    func reload() {
        settings = SharedSettingsStore.load()
        onboardingCompleted = SharedSettingsStore.onboardingCompleted()
    }

    func setGlobalEnabled(_ enabled: Bool) {
        settings.globalEnabled = enabled
        persist()
    }

    func updateDefaultStyle(_ style: TextStyle) {
        settings.defaultStyle = style.sanitized()
        persist()
    }

    func upsertSite(_ rule: SiteRule) {
        if let index = settings.sites.firstIndex(where: { $0.id == rule.id }) {
            settings.sites[index] = rule
        } else {
            settings.sites.append(rule)
        }
        persist()
    }

    func deleteSite(id: String) {
        settings.sites.removeAll { $0.id == id }
        persist()
    }

    func completeOnboarding() {
        onboardingCompleted = true
        SharedSettingsStore.setOnboardingCompleted(true)
    }

    func isFavorite(_ fontID: String) -> Bool {
        settings.favoriteFontIDs.contains(fontID)
    }

    func toggleFavorite(_ fontID: String) {
        if let index = settings.favoriteFontIDs.firstIndex(of: fontID) {
            settings.favoriteFontIDs.remove(at: index)
        } else {
            settings.favoriteFontIDs.insert(fontID, at: 0)
        }
        persist()
    }

    func rememberRecent(_ fontID: String) {
        settings.recentFontIDs.removeAll { $0 == fontID }
        settings.recentFontIDs.insert(fontID, at: 0)
        settings.recentFontIDs = Array(settings.recentFontIDs.prefix(12))
        persist()
    }

    func upsertFontGroup(_ group: FontGroup) {
        var next = group
        next.name = group.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !next.name.isEmpty else { return }
        if let index = settings.fontGroups.firstIndex(where: { $0.id == next.id }) {
            settings.fontGroups[index] = next
        } else {
            settings.fontGroups.append(next)
        }
        persist()
    }

    func deleteFontGroup(id: String) {
        settings.fontGroups.removeAll { $0.id == id }
        persist()
    }

    func toggleFont(_ fontID: String, inGroup groupID: String) {
        guard let index = settings.fontGroups.firstIndex(where: { $0.id == groupID }) else { return }
        if let fontIndex = settings.fontGroups[index].fontIDs.firstIndex(of: fontID) {
            settings.fontGroups[index].fontIDs.remove(at: fontIndex)
        } else {
            settings.fontGroups[index].fontIDs.append(fontID)
        }
        persist()
    }

    private func persist() {
        settings = SharedSettingsStore.save(settings)
    }
}
