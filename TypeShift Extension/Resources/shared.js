(function (root) {
  const DEFAULT_STYLE = {
    fontFamily: "Atkinson Hyperlegible",
    fontWeight: 400,
    sizePercent: 100,
    lineHeight: 1.65,
    letterSpacing: 0,
    wordSpacing: 0,
    paragraphSpacing: 0,
    alignment: "siteDefault"
  };

  const DEFAULT_SETTINGS = {
    globalEnabled: true,
    defaultStyle: DEFAULT_STYLE,
    sites: [],
    groups: [],
    presets: [],
    favoriteFontIDs: [],
    recentFontIDs: ["atkinson-hyperlegible"],
    fontGroups: [],
    updatedAt: 0
  };

  function clamp(value, min, max, fallback) {
    const number = Number(value);
    if (!Number.isFinite(number)) return fallback;
    return Math.min(max, Math.max(min, number));
  }

  function sanitizeStyle(input) {
    const source = input && typeof input === "object" ? input : {};
    const alignment = ["siteDefault", "left", "center", "right", "justify"].includes(source.alignment)
      ? source.alignment
      : "siteDefault";
    return {
      fontFamily: (source.fontFamily && String(source.fontFamily).trim()) || DEFAULT_STYLE.fontFamily,
      fontWeight: clamp(source.fontWeight, 100, 900, 400),
      sizePercent: clamp(source.sizePercent, 50, 200, 100),
      lineHeight: clamp(source.lineHeight, 0.8, 3, 1.65),
      letterSpacing: clamp(source.letterSpacing, -2, 12, 0),
      wordSpacing: clamp(source.wordSpacing, -4, 24, 0),
      paragraphSpacing: clamp(source.paragraphSpacing, 0, 48, 0),
      alignment
    };
  }

  function cloneSettings(input) {
    const source = input && typeof input === "object" ? input : {};
    return {
      globalEnabled: source.globalEnabled !== false,
      defaultStyle: sanitizeStyle(source.defaultStyle),
      sites: Array.isArray(source.sites) ? source.sites : [],
      groups: Array.isArray(source.groups) ? source.groups : [],
      presets: Array.isArray(source.presets) ? source.presets : [],
      favoriteFontIDs: Array.isArray(source.favoriteFontIDs) ? source.favoriteFontIDs : [],
      recentFontIDs: Array.isArray(source.recentFontIDs) ? source.recentFontIDs : [],
      fontGroups: Array.isArray(source.fontGroups) ? source.fontGroups : [],
      updatedAt: Number(source.updatedAt) || Date.now()
    };
  }

  function normalizeHost(value) {
    return String(value || "")
      .trim()
      .toLowerCase()
      .replace(/^www\./, "");
  }

  function parsePattern(pattern) {
    const raw = String(pattern || "").trim().toLowerCase();
    const slash = raw.indexOf("/");
    if (slash === -1) return { host: normalizeHost(raw), path: "" };
    return { host: normalizeHost(raw.slice(0, slash)), path: raw.slice(slash) };
  }

  function siteMatches(rule, locationLike) {
    if (!rule || !rule.pattern) return false;
    const parsed = parsePattern(rule.pattern);
    const host = normalizeHost(locationLike.hostname);
    const path = locationLike.pathname || "/";
    if (rule.matchKind === "path") {
      const expected = parsed.path || "/";
      return host === parsed.host && (path === expected || path.startsWith(expected.endsWith("/") ? expected : expected + "/"));
    }
    if (rule.matchKind === "subdomain") {
      return host === parsed.host || host.endsWith("." + parsed.host);
    }
    return host === parsed.host;
  }

  function resolveStyle(settings, locationLike) {
    const safe = cloneSettings(settings);
    if (!safe.globalEnabled) return { active: false, style: safe.defaultStyle, source: "off" };

    const site = (safe.sites || []).find((rule) => siteMatches(rule, locationLike));
    if (site) {
      if (site.enabled === false) return { active: false, style: safe.defaultStyle, source: "site-off" };
      return { active: true, style: sanitizeStyle(site.style || safe.defaultStyle), source: "site" };
    }

    return { active: false, style: safe.defaultStyle, source: "none" };
  }

  function findSiteRule(settings, locationLike) {
    const safe = cloneSettings(settings);
    return (safe.sites || []).find((rule) => siteMatches(rule, locationLike)) || null;
  }

  root.TypeShiftShared = {
    DEFAULT_STYLE,
    DEFAULT_SETTINGS,
    sanitizeStyle,
    cloneSettings,
    resolveStyle,
    findSiteRule
  };
})(typeof globalThis !== "undefined" ? globalThis : window);
