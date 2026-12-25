const api = globalThis.browser ?? globalThis.chrome;
const shared = globalThis.TypeShiftShared;
const fonts = globalThis.TypeShiftFonts || [];
const domainEl = document.getElementById("domain");
const enabledEl = document.getElementById("global-enabled");
const previewEl = document.getElementById("preview");
const statusEl = document.getElementById("status");
const filtersEl = document.getElementById("filters");
const fontsEl = document.getElementById("fonts");
const searchEl = document.getElementById("font-search");
const sizeDownEl = document.getElementById("size-down");
const sizeUpEl = document.getElementById("size-up");
const sizeValueEl = document.getElementById("size-value");
const SIZE_STEP = 10;
const SIZE_MIN = 50;
const SIZE_MAX = 200;

let currentHost = "";
let currentSettings = shared.cloneSettings(shared.DEFAULT_SETTINGS);
let previewSettings = null;
let currentFilter = "all";
let searchQuery = "";
let selectedFamily = shared.DEFAULT_STYLE.fontFamily;
const faceLoads = new Map();
const rowObserver = typeof IntersectionObserver === "function"
  ? new IntersectionObserver((entries) => {
      for (const entry of entries) {
        if (!entry.isIntersecting) continue;
        const row = entry.target;
        const font = fontByID(row.dataset.fontId);
        if (font) {
          loadFace(font).then(() => {
            const name = row.querySelector(".name");
            if (name) name.style.fontFamily = `"${font.family}", sans-serif`;
          });
        }
        rowObserver.unobserve(row);
      }
    }, { root: fontsEl, rootMargin: "48px" })
  : null;

function fontByFamily(family) {
  return fonts.find((font) => font.family === family) || null;
}

function fontByID(id) {
  return fonts.find((font) => font.id === id) || null;
}

function filters() {
  const items = [
    { id: "all", title: "All" },
    { id: "favorites", title: "Favorites" },
    { id: "recent", title: "Recent" },
    { id: "accessibility", title: "Accessibility" },
    { id: "serif", title: "Serif" },
    { id: "sans", title: "Sans" },
    { id: "mono", title: "Mono" }
  ];
  for (const group of currentSettings.fontGroups || []) {
    items.push({ id: `group:${group.id}`, title: group.name || "Group" });
  }
  return items;
}

function visibleFonts() {
  let list;
  if (currentFilter === "favorites") {
    list = (currentSettings.favoriteFontIDs || []).map(fontByID).filter(Boolean);
  } else if (currentFilter === "recent") {
    list = (currentSettings.recentFontIDs || []).map(fontByID).filter(Boolean);
  } else if (currentFilter.startsWith("group:")) {
    const group = (currentSettings.fontGroups || []).find((item) => `group:${item.id}` === currentFilter);
    list = ((group && group.fontIDs) || []).map(fontByID).filter(Boolean);
  } else if (["accessibility", "serif", "sans", "mono"].includes(currentFilter)) {
    list = fonts.filter((font) => font.category === currentFilter);
  } else {
    list = fonts;
  }
  const query = searchQuery.trim().toLowerCase();
  if (!query) return list;
  return list.filter((font) => font.family.toLowerCase().includes(query) || font.category.includes(query));
}

function renderFilters() {
  filtersEl.innerHTML = "";
  for (const filter of filters()) {
    const button = document.createElement("button");
    button.type = "button";
    button.className = "bubble";
    button.textContent = filter.title;
    button.setAttribute("aria-selected", String(filter.id === currentFilter));
    button.addEventListener("click", () => {
      currentFilter = filter.id;
      renderFilters();
      renderFonts();
    });
    filtersEl.appendChild(button);
  }
}

function renderFonts() {
  if (rowObserver) rowObserver.disconnect();
  fontsEl.innerHTML = "";
  const list = visibleFonts();
  if (!list.length) {
    statusEl.textContent = currentFilter === "favorites"
      ? "Star a font to keep it in Favorites."
      : "No fonts match this filter.";
    return;
  }
  if (statusEl.textContent === "Star a font to keep it in Favorites." || statusEl.textContent === "No fonts match this filter.") {
    updateStatus();
  }
  for (const font of list) {
    const row = document.createElement("div");
    row.className = "font-row";
    row.dataset.fontId = font.id;
    row.setAttribute("role", "option");
    row.setAttribute("aria-selected", String(font.family === selectedFamily));

    const button = document.createElement("button");
    button.type = "button";
    button.className = "name";
    button.textContent = font.family;
    button.addEventListener("click", () => {
      chooseFont(font).catch((error) => {
        statusEl.textContent = String(error && error.message ? error.message : error);
      });
    });

    const star = document.createElement("button");
    star.type = "button";
    star.className = "star";
    const favorite = (currentSettings.favoriteFontIDs || []).includes(font.id);
    star.textContent = favorite ? "★" : "☆";
    star.setAttribute("aria-pressed", String(favorite));
    star.setAttribute("aria-label", favorite ? `Remove ${font.family} from favorites` : `Add ${font.family} to favorites`);
    star.addEventListener("click", (event) => {
      event.stopPropagation();
      toggleFavorite(font);
    });

    row.append(button, star);
    fontsEl.appendChild(row);
    if (rowObserver) rowObserver.observe(row);
    else {
      loadFace(font).then(() => {
        button.style.fontFamily = `"${font.family}", sans-serif`;
      });
    }
  }
}

function loadFace(font) {
  if (faceLoads.has(font.id)) return faceLoads.get(font.id);
  const url = api.runtime && api.runtime.getURL ? api.runtime.getURL(font.fileName) : font.fileName;
  const promise = new FontFace(font.family, `url(${url})`)
    .load()
    .then((face) => {
      document.fonts.add(face);
      return face;
    })
    .catch(() => null);
  faceLoads.set(font.id, promise);
  return promise;
}

async function renderPreview(family) {
  const style = currentStyle();
  previewEl.style.fontFamily = `"${family}", sans-serif`;
  previewEl.style.lineHeight = String(style.lineHeight);
  previewEl.style.fontSize = `${16 * style.sizePercent / 100}px`;
  renderSize(style.sizePercent);
  const record = fontByFamily(family);
  if (record) await loadFace(record);
}

function renderSize(sizePercent) {
  const size = shared.sanitizeStyle({ sizePercent }).sizePercent;
  sizeValueEl.textContent = `${Math.round(size)}%`;
  sizeDownEl.disabled = size <= SIZE_MIN;
  sizeUpEl.disabled = size >= SIZE_MAX;
}

function siteStyleFor(settings) {
  const existing = shared.findSiteRule(settings, { hostname: currentHost, pathname: "/" });
  return shared.sanitizeStyle({
    ...((existing && existing.style) || settings.defaultStyle),
    fontFamily: selectedFamily
  });
}

function writeSiteStyle(settings, style) {
  const existing = shared.findSiteRule(settings, { hostname: currentHost, pathname: "/" });
  if (existing) {
    existing.enabled = true;
    existing.style = shared.sanitizeStyle(style);
    return;
  }
  settings.sites.push({
    id: crypto.randomUUID(),
    pattern: currentHost,
    matchKind: "domain",
    enabled: true,
    style: shared.sanitizeStyle(style)
  });
}

function previewMode() {
  return !(api.runtime && api.runtime.sendMessage);
}

async function activeLocation() {
  try {
    if (api.tabs && api.tabs.query) {
      const tabs = await api.tabs.query({ active: true, currentWindow: true });
      const tab = tabs && tabs[0];
      if (tab && tab.url) {
        const url = new URL(tab.url);
        return {
          tabId: tab.id || null,
          hostname: url.hostname.replace(/^www\./, ""),
          pathname: url.pathname || "/"
        };
      }
    }
  } catch (_error) {
    // Fall through to preview handling when the tab URL is unavailable.
  }
  return {
    tabId: null,
    hostname: previewMode() ? "example.com" : "",
    pathname: "/"
  };
}

function currentStyle() {
  const site = shared.findSiteRule(currentSettings, { hostname: currentHost, pathname: "/" });
  return shared.sanitizeStyle((site && site.style) || currentSettings.defaultStyle);
}

async function readSettings() {
  if (previewMode()) {
    return shared.cloneSettings(previewSettings || shared.DEFAULT_SETTINGS);
  }
  const response = await api.runtime.sendMessage({ type: "getSettings" });
  return shared.cloneSettings(response && response.settings);
}

async function saveSettings(settings) {
  if (previewMode()) {
    previewSettings = shared.cloneSettings(settings);
    currentSettings = previewSettings;
    return;
  }
  const response = await api.runtime.sendMessage({ type: "setSettings", settings });
  if (!response || response.ok === false) {
    throw new Error((response && response.error) || "Could not save the font choice.");
  }
  currentSettings = shared.cloneSettings(response.settings);
  const locationLike = await activeLocation();
  if (locationLike.tabId) {
    api.tabs.sendMessage(locationLike.tabId, { type: "typeshift:settingsUpdated", settings: currentSettings }).catch(() => {});
  }
}

function updateStatus() {
  const match = shared.findSiteRule(currentSettings, { hostname: currentHost, pathname: "/" });
  if (!currentSettings.globalEnabled) {
    statusEl.textContent = "TypeShift is off.";
  } else if (!match) {
    statusEl.textContent = "Tap a font to restyle this site.";
  } else if (match.enabled === false) {
    statusEl.textContent = "This site is turned off.";
  } else {
    statusEl.textContent = `This site uses ${selectedFamily}.`;
  }
}

async function refresh() {
  const locationLike = await activeLocation();
  currentHost = locationLike.hostname;
  domainEl.textContent = currentHost || "This page";
  currentSettings = await readSettings();
  enabledEl.checked = currentSettings.globalEnabled;
  selectedFamily = currentStyle().fontFamily;
  renderPreview(selectedFamily);
  renderFilters();
  updateStatus();
  renderFonts();
}

async function chooseFont(font) {
  if (!currentHost) {
    statusEl.textContent = "Open a website to apply a font.";
    return;
  }
  selectedFamily = font.family;
  const next = shared.cloneSettings(currentSettings);
  writeSiteStyle(next, { ...siteStyleFor(next), fontFamily: font.family });
  next.recentFontIDs = [font.id, ...(next.recentFontIDs || []).filter((id) => id !== font.id)].slice(0, 12);
  await saveSettings(next);
  await renderPreview(font.family);
  renderFilters();
  renderFonts();
  statusEl.textContent = `This site uses ${font.family}. Reload if the page does not update.`;
}

async function changeSize(delta) {
  if (!currentHost) {
    statusEl.textContent = "Open a website to change the font size.";
    return;
  }
  const next = shared.cloneSettings(currentSettings);
  const style = siteStyleFor(next);
  style.sizePercent = style.sizePercent + delta;
  writeSiteStyle(next, style);
  await saveSettings(next);
  await renderPreview(selectedFamily);
  updateStatus();
}

async function toggleFavorite(font) {
  const next = shared.cloneSettings(currentSettings);
  if ((next.favoriteFontIDs || []).includes(font.id)) {
    next.favoriteFontIDs = next.favoriteFontIDs.filter((id) => id !== font.id);
  } else {
    next.favoriteFontIDs = [font.id, ...(next.favoriteFontIDs || [])];
  }
  await saveSettings(next);
  renderFonts();
}

searchEl.addEventListener("input", () => {
  searchQuery = searchEl.value;
  renderFonts();
});

sizeDownEl.addEventListener("click", () => {
  changeSize(-SIZE_STEP).catch((error) => {
    statusEl.textContent = String(error && error.message ? error.message : error);
  });
});

sizeUpEl.addEventListener("click", () => {
  changeSize(SIZE_STEP).catch((error) => {
    statusEl.textContent = String(error && error.message ? error.message : error);
  });
});

enabledEl.addEventListener("change", async () => {
  if (!previewMode()) {
    await api.runtime.sendMessage({ type: "patchSettings", patch: { globalEnabled: enabledEl.checked } });
    const locationLike = await activeLocation();
    if (locationLike.tabId) {
      api.tabs.sendMessage(locationLike.tabId, { type: "typeshift:settingsUpdated" }).catch(() => {});
    }
  } else {
    currentSettings.globalEnabled = enabledEl.checked;
  }
  refresh();
});

refresh().catch((error) => {
  statusEl.textContent = String(error && error.message ? error.message : error);
});
