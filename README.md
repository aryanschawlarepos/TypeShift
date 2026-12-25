# TypeShift

TypeShift is an iOS 17+ Safari Web Extension that restyles text on websites you choose. A SwiftUI companion app stores site rules, groups, presets, and font choices. The extension applies those settings in Safari. The bundled library includes 60 redistributable reading fonts across accessibility, serif, sans serif, and monospace faces.

This is a new project, separate from Nocturne.

## Project layout

```
TypeShift/
├── TypeShift.xcodeproj/
├── TypeShift/                         SwiftUI host app
│   ├── TypeShiftApp.swift
│   ├── ContentView.swift
│   ├── Shared/                        Compiled into the app and the extension
│   ├── Store/SettingsStore.swift
│   ├── Views/
│   └── Fonts/                         Bundled reading fonts
├── TypeShift Extension/
│   ├── SafariWebExtensionHandler.swift
│   └── Resources/
│       ├── manifest.json
│       ├── background.js
│       ├── shared.js
│       ├── content.js
│       ├── popup.html
│       └── fonts/
├── licenses/
└── README.md
```

## How the pieces talk

1. The SwiftUI app reads and writes `UserDefaults(suiteName: "group.com.typeshift.safari")`.
2. The Safari popup and background script call `browser.runtime.sendNativeMessage`.
3. `SafariWebExtensionHandler` reads or updates the same App Group and returns JSON.
4. The background script copies that JSON into `browser.storage.local` so `content.js` can style a page at `document_start`.

Content scripts cannot call `sendNativeMessage`. The extension pulls the latest App Group settings when a page loads, the popup opens, or Safari returns to the foreground.

## Data model

- `TextStyle`: font family, weight, size 50-200%, line height, letter spacing, word spacing, paragraph spacing, alignment
- `SiteRule`: pattern, match kind (`domain`, `subdomain`, `path`), enabled flag, optional style, optional group id
- `SiteGroup`: name, enabled flag, shared style, order
- `StylePreset`: named style
- `FontGroup`: a named set of font ids
- `favoriteFontIDs`: fonts starred in the app or Safari popup
- Priority planned for later phases: site setting, then group setting, then global default

The starter build applies a style only when a matching site rule exists and TypeShift is enabled.

## Bundle IDs

- App: `com.typeshift.safari`
- Extension: `com.typeshift.safari.Extension`
- App Group: `group.com.typeshift.safari`

## Open in Xcode

This Windows workspace cannot compile or sign the iOS targets.

1. Open `TypeShift.xcodeproj` on a Mac with Xcode 15 or newer.
2. Set your Team on both targets.
3. Enable the App Groups capability on both targets and check `group.com.typeshift.safari`.
4. Run the TypeShift scheme on an iPhone or iPad.
5. On the device: Settings, Apps, Safari, Extensions, TypeShift. Turn it on and allow website access.

## Test the starter build on an iPhone

1. Finish onboarding, or tap through it after enabling the extension.
2. Open Sites, add `example.com`, leave the match as This domain, and save.
3. In Safari, open `https://example.com`.
4. Open the TypeShift popup and confirm the site is recognized.
5. Reload the page. Body text should use Atkinson Hyperlegible if the font can load. If a site blocks the font, size and spacing should still change.
6. In the Safari popup, search or filter for another reading font such as Literata or OpenDyslexic, then reload and confirm the page uses that face with open line spacing.
7. Turn Enable TypeShift off in the popup, reload, and confirm the original styling returns.
8. Turn the site rule off in the app, reload, and confirm the page is unchanged.

## Not possible, or only partly possible, in iOS Safari

- Closed Shadow DOM cannot be styled.
- Some pages’ Content Security Policy can block a custom font. The extension falls back to loading font bytes with the FontFace API, and still applies spacing if the font itself is blocked.
- Reader View, PDFs, and pages opened inside other apps are outside Safari extension control.
- Icon-font detection is heuristic and will miss unusual icon fonts.

## Later phases

- Site groups, presets, and the remaining live popup spacing controls
- Importing your own font files
- JSON export and import, plus polish for Dynamic Type and VoiceOver
