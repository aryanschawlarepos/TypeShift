import Foundation
import SafariServices

final class SafariWebExtensionHandler: NSObject, NSExtensionRequestHandling {
    func beginRequest(with context: NSExtensionContext) {
        let item = context.inputItems.first as? NSExtensionItem
        let message = item?.userInfo?[SFExtensionMessageKey]
        let response = NSExtensionItem()
        response.userInfo = [SFExtensionMessageKey: handle(message: message)]
        context.completeRequest(returningItems: [response], completionHandler: nil)
    }

    private func handle(message: Any?) -> [String: Any] {
        guard let payload = message as? [String: Any], let type = payload["type"] as? String else {
            return failure("The extension sent an unreadable message.")
        }

        switch type {
        case "getSettings":
            return success(settings: SharedSettingsStore.load())
        case "setSettings":
            let incoming = TypeShiftSettings.from(dictionary: payload["settings"] as? [String: Any])
            return success(settings: SharedSettingsStore.save(incoming))
        case "patchSettings":
            var settings = SharedSettingsStore.load()
            let patch = payload["patch"] as? [String: Any] ?? payload
            if let enabled = patch["globalEnabled"] as? Bool {
                settings.globalEnabled = enabled
            }
            if let style = patch["defaultStyle"] as? [String: Any] {
                settings.defaultStyle = TextStyle.from(dictionary: style)
            }
            return success(settings: SharedSettingsStore.save(settings))
        default:
            return failure("Unknown message type: \(type)")
        }
    }

    private func success(settings: TypeShiftSettings) -> [String: Any] {
        [
            "ok": true,
            "settings": settings.asDictionary()
        ]
    }

    private func failure(_ message: String) -> [String: Any] {
        [
            "ok": false,
            "error": message,
            "settings": SharedSettingsStore.load().asDictionary()
        ]
    }
}
