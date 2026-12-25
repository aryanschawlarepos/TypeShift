import Foundation

enum SharedSettingsStore {
    static var defaults: UserDefaults? {
        UserDefaults(suiteName: AppGroup.identifier)
    }

    static func load() -> TypeShiftSettings {
        guard let defaults else { return .default }
        if let data = defaults.data(forKey: AppGroup.settingsKey) {
            do {
                return try JSONDecoder().decode(TypeShiftSettings.self, from: data)
            } catch {
                if let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                    return TypeShiftSettings.from(dictionary: object)
                }
            }
        }
        return .default
    }

    @discardableResult
    static func save(_ settings: TypeShiftSettings) -> TypeShiftSettings {
        var next = settings
        next.defaultStyle = next.defaultStyle.sanitized()
        next.touch()
        guard let defaults else { return next }
        do {
            let data = try JSONEncoder().encode(next)
            defaults.set(data, forKey: AppGroup.settingsKey)
            defaults.synchronize()
        } catch {
            // Keep the in-memory value even if persistence fails.
        }
        return next
    }

    static func onboardingCompleted() -> Bool {
        defaults?.bool(forKey: AppGroup.onboardingKey) ?? false
    }

    static func setOnboardingCompleted(_ completed: Bool) {
        defaults?.set(completed, forKey: AppGroup.onboardingKey)
        defaults?.synchronize()
    }
}
