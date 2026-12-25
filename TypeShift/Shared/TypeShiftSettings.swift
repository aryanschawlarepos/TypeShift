import Foundation

enum MatchKind: String, Codable, CaseIterable, Identifiable {
    case domain
    case subdomain
    case path

    var id: String { rawValue }

    var title: String {
        switch self {
        case .domain: return "This domain"
        case .subdomain: return "Domain and subdomains"
        case .path: return "This path only"
        }
    }
}

enum TextAlignmentOption: String, Codable, CaseIterable, Identifiable {
    case siteDefault
    case left
    case center
    case right
    case justify

    var id: String { rawValue }

    var title: String {
        switch self {
        case .siteDefault: return "Site default"
        case .left: return "Left"
        case .center: return "Center"
        case .right: return "Right"
        case .justify: return "Justify"
        }
    }
}

struct TextStyle: Codable, Equatable {
    var fontFamily: String
    var fontWeight: Int
    var sizePercent: Double
    var lineHeight: Double
    var letterSpacing: Double
    var wordSpacing: Double
    var paragraphSpacing: Double
    var alignment: TextAlignmentOption

    static let `default` = TextStyle(
        fontFamily: "Atkinson Hyperlegible",
        fontWeight: 400,
        sizePercent: 100,
        lineHeight: 1.65,
        letterSpacing: 0,
        wordSpacing: 0,
        paragraphSpacing: 0,
        alignment: .siteDefault
    )

    func sanitized() -> TextStyle {
        var next = self
        next.fontFamily = fontFamily.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? TextStyle.default.fontFamily : fontFamily
        next.fontWeight = min(max(fontWeight, 100), 900)
        next.sizePercent = min(max(sizePercent, 50), 200)
        next.lineHeight = min(max(lineHeight, 0.8), 3)
        next.letterSpacing = min(max(letterSpacing, -2), 12)
        next.wordSpacing = min(max(wordSpacing, -4), 24)
        next.paragraphSpacing = min(max(paragraphSpacing, 0), 48)
        return next
    }

    func asDictionary() -> [String: Any] {
        [
            "fontFamily": fontFamily,
            "fontWeight": fontWeight,
            "sizePercent": sizePercent,
            "lineHeight": lineHeight,
            "letterSpacing": letterSpacing,
            "wordSpacing": wordSpacing,
            "paragraphSpacing": paragraphSpacing,
            "alignment": alignment.rawValue
        ]
    }

    static func from(dictionary: [String: Any]?) -> TextStyle {
        guard let dictionary else { return .default }
        var style = TextStyle.default
        if let value = dictionary["fontFamily"] as? String { style.fontFamily = value }
        if let value = dictionary["fontWeight"] as? Int { style.fontWeight = value }
        if let value = dictionary["fontWeight"] as? Double { style.fontWeight = Int(value) }
        if let value = dictionary["sizePercent"] as? Double { style.sizePercent = value }
        if let value = dictionary["sizePercent"] as? Int { style.sizePercent = Double(value) }
        if let value = dictionary["lineHeight"] as? Double { style.lineHeight = value }
        if let value = dictionary["letterSpacing"] as? Double { style.letterSpacing = value }
        if let value = dictionary["wordSpacing"] as? Double { style.wordSpacing = value }
        if let value = dictionary["paragraphSpacing"] as? Double { style.paragraphSpacing = value }
        if let raw = dictionary["alignment"] as? String, let alignment = TextAlignmentOption(rawValue: raw) {
            style.alignment = alignment
        }
        return style.sanitized()
    }
}

struct SiteRule: Codable, Equatable, Identifiable {
    var id: String
    var pattern: String
    var matchKind: MatchKind
    var enabled: Bool
    var style: TextStyle?
    var groupID: String?

    init(
        id: String = UUID().uuidString.lowercased(),
        pattern: String,
        matchKind: MatchKind = .domain,
        enabled: Bool = true,
        style: TextStyle? = .default,
        groupID: String? = nil
    ) {
        self.id = id
        self.pattern = pattern
        self.matchKind = matchKind
        self.enabled = enabled
        self.style = style
        self.groupID = groupID
    }
}

struct SiteGroup: Codable, Equatable, Identifiable {
    var id: String
    var name: String
    var enabled: Bool
    var style: TextStyle
    var order: Int

    init(
        id: String = UUID().uuidString.lowercased(),
        name: String,
        enabled: Bool = true,
        style: TextStyle = .default,
        order: Int = 0
    ) {
        self.id = id
        self.name = name
        self.enabled = enabled
        self.style = style
        self.order = order
    }
}

struct StylePreset: Codable, Equatable, Identifiable {
    var id: String
    var name: String
    var style: TextStyle

    init(id: String = UUID().uuidString.lowercased(), name: String, style: TextStyle) {
        self.id = id
        self.name = name
        self.style = style
    }
}

struct FontRecord: Codable, Equatable, Identifiable {
    var id: String
    var family: String
    var category: String
    var fileName: String
    var boldFileName: String?
    var license: String
    var bundled: Bool
}

struct FontGroup: Codable, Equatable, Identifiable {
    var id: String
    var name: String
    var fontIDs: [String]

    init(id: String = UUID().uuidString.lowercased(), name: String, fontIDs: [String] = []) {
        self.id = id
        self.name = name
        self.fontIDs = fontIDs
    }
}

struct TypeShiftSettings: Codable, Equatable {
    var globalEnabled: Bool
    var defaultStyle: TextStyle
    var sites: [SiteRule]
    var groups: [SiteGroup]
    var presets: [StylePreset]
    var favoriteFontIDs: [String]
    var recentFontIDs: [String]
    var fontGroups: [FontGroup]
    var updatedAt: Double

    static var bundledFonts: [FontRecord] { FontCatalog.fonts }

    static let `default` = TypeShiftSettings(
        globalEnabled: true,
        defaultStyle: .default,
        sites: [],
        groups: [],
        presets: [],
        favoriteFontIDs: [],
        recentFontIDs: ["atkinson-hyperlegible"],
        fontGroups: [],
        updatedAt: Date().timeIntervalSince1970
    )

    enum CodingKeys: String, CodingKey {
        case globalEnabled, defaultStyle, sites, groups, presets
        case favoriteFontIDs, recentFontIDs, fontGroups, updatedAt
    }

    init(
        globalEnabled: Bool,
        defaultStyle: TextStyle,
        sites: [SiteRule],
        groups: [SiteGroup],
        presets: [StylePreset],
        favoriteFontIDs: [String],
        recentFontIDs: [String],
        fontGroups: [FontGroup],
        updatedAt: Double
    ) {
        self.globalEnabled = globalEnabled
        self.defaultStyle = defaultStyle
        self.sites = sites
        self.groups = groups
        self.presets = presets
        self.favoriteFontIDs = favoriteFontIDs
        self.recentFontIDs = recentFontIDs
        self.fontGroups = fontGroups
        self.updatedAt = updatedAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        globalEnabled = try container.decodeIfPresent(Bool.self, forKey: .globalEnabled) ?? true
        defaultStyle = try container.decodeIfPresent(TextStyle.self, forKey: .defaultStyle) ?? .default
        sites = try container.decodeIfPresent([SiteRule].self, forKey: .sites) ?? []
        groups = try container.decodeIfPresent([SiteGroup].self, forKey: .groups) ?? []
        presets = try container.decodeIfPresent([StylePreset].self, forKey: .presets) ?? []
        favoriteFontIDs = try container.decodeIfPresent([String].self, forKey: .favoriteFontIDs) ?? []
        recentFontIDs = try container.decodeIfPresent([String].self, forKey: .recentFontIDs) ?? ["atkinson-hyperlegible"]
        fontGroups = try container.decodeIfPresent([FontGroup].self, forKey: .fontGroups) ?? []
        updatedAt = try container.decodeIfPresent(Double.self, forKey: .updatedAt) ?? Date().timeIntervalSince1970
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(globalEnabled, forKey: .globalEnabled)
        try container.encode(defaultStyle, forKey: .defaultStyle)
        try container.encode(sites, forKey: .sites)
        try container.encode(groups, forKey: .groups)
        try container.encode(presets, forKey: .presets)
        try container.encode(favoriteFontIDs, forKey: .favoriteFontIDs)
        try container.encode(recentFontIDs, forKey: .recentFontIDs)
        try container.encode(fontGroups, forKey: .fontGroups)
        try container.encode(updatedAt, forKey: .updatedAt)
    }

    mutating func touch() {
        updatedAt = Date().timeIntervalSince1970
    }

    func asDictionary() -> [String: Any] {
        let encoder = JSONEncoder()
        guard let data = try? encoder.encode(self),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return [:]
        }
        return object
    }

    static func from(dictionary: [String: Any]?) -> TypeShiftSettings {
        guard let dictionary,
              let data = try? JSONSerialization.data(withJSONObject: dictionary),
              let decoded = try? JSONDecoder().decode(TypeShiftSettings.self, from: data) else {
            return .default
        }
        return decoded
    }
}
