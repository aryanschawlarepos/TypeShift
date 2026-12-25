(() => {
  const api = globalThis.browser ?? globalThis.chrome;
  const shared = globalThis.TypeShiftShared;
  const fonts = globalThis.TypeShiftFonts || [];
  const STYLE_ID = "typeshift-style";
  const SKIP_FONT = ":not(script):not(style):not(noscript):not(svg):not(pre):not(code):not(kbd):not(samp):not(math):not(.fa):not(.fas):not(.far):not(.fab):not(.material-icons)";

  const state = {
    settings: shared.cloneSettings(shared.DEFAULT_SETTINGS),
    observer: null,
    loadedFonts: new Set()
  };

  function currentLocation() {
    return { hostname: location.hostname, pathname: location.pathname };
  }

  function fontRecord(family) {
    return fonts.find((font) => font.family === family) || null;
  }

  function fallbackStack(family) {
    const record = fontRecord(family);
    if (record && record.category === "serif") return `"${family}", "Literata", Georgia, serif`;
    if (record && record.category === "mono") return `"${family}", "Source Code Pro", ui-monospace, monospace`;
    return `"${family}", "Atkinson Hyperlegible", sans-serif`;
  }

  function styleCss(style) {
    const align = style.alignment === "siteDefault" ? "" : `text-align: ${style.alignment} !important;`;
    const tracking = style.letterSpacing === 0 ? "" : `letter-spacing: ${style.letterSpacing}px !important;`;
    const wordSpacing = style.wordSpacing === 0 ? "" : `word-spacing: ${style.wordSpacing}px !important;`;
    const size = style.sizePercent === 100 ? "" : `font-size: ${style.sizePercent}% !important;`;
    const paragraphs = style.paragraphSpacing > 0
      ? `html.typeshift-on p, html.typeshift-on li { margin-bottom: ${style.paragraphSpacing}px !important; }`
      : "";
    return `
      html.typeshift-on body,
      html.typeshift-on body *${SKIP_FONT} {
        font-family: ${fallbackStack(style.fontFamily)} !important;
        font-weight: ${style.fontWeight} !important;
        line-height: ${style.lineHeight} !important;
        ${tracking}
        ${wordSpacing}
        ${align}
      }
      ${size ? `html.typeshift-on body { ${size} }` : ""}
      ${paragraphs}
    `;
  }

  async function loadFace(family, fileName, weight) {
    const url = api.runtime.getURL(fileName);
    const descriptors = weight ? { weight: String(weight) } : undefined;
    try {
      const face = new FontFace(family, `url(${url})`, descriptors);
      await face.load();
      document.fonts.add(face);
      return;
    } catch (_error) {
      // Page CSP can block extension font URLs. Fall back to the raw bytes.
    }
    const response = await fetch(url);
    const buffer = await response.arrayBuffer();
    const face = new FontFace(family, buffer, descriptors);
    await face.load();
    document.fonts.add(face);
  }

  async function ensureFont(family) {
    if (state.loadedFonts.has(family)) return;
    const record = fontRecord(family);
    if (!record) return;
    await loadFace(family, record.fileName);
    if (record.boldFileName) {
      await loadFace(family, record.boldFileName, 700);
    }
    state.loadedFonts.add(family);
  }

  function teardown() {
    document.documentElement.classList.remove("typeshift-on");
    const style = document.getElementById(STYLE_ID);
    if (style) style.remove();
    if (state.observer) {
      state.observer.disconnect();
      state.observer = null;
    }
  }

  async function apply() {
    const resolved = shared.resolveStyle(state.settings, currentLocation());
    if (!resolved.active) {
      teardown();
      return;
    }
    try {
      await ensureFont(resolved.style.fontFamily);
    } catch (_error) {
      // Keep spacing and size even if the custom font cannot load.
    }
    let styleEl = document.getElementById(STYLE_ID);
    if (!styleEl) {
      styleEl = document.createElement("style");
      styleEl.id = STYLE_ID;
      (document.documentElement || document.head).appendChild(styleEl);
    }
    styleEl.textContent = styleCss(resolved.style);
    document.documentElement.classList.add("typeshift-on");
    if (!state.observer) {
      state.observer = new MutationObserver(() => {
        if (!document.getElementById(STYLE_ID)) apply();
      });
      state.observer.observe(document.documentElement, { childList: true, subtree: true });
    }
  }

  async function loadSettings() {
    try {
      const stored = await api.storage.local.get("typeShiftSettings");
      if (stored && stored.typeShiftSettings) {
        state.settings = shared.cloneSettings(stored.typeShiftSettings);
      }
    } catch (_error) {
      state.settings = shared.cloneSettings(shared.DEFAULT_SETTINGS);
    }
  }

  if (api && api.runtime && api.runtime.onMessage) {
    api.runtime.onMessage.addListener((message, _sender, sendResponse) => {
      if (!message) return;
      if (message.type === "typeshift:settingsUpdated") {
        if (message.settings) {
          state.settings = shared.cloneSettings(message.settings);
          apply();
        } else {
          loadSettings().then(apply);
        }
        return;
      }
      if (message.type === "typeshift:getStatus") {
        const resolved = shared.resolveStyle(state.settings, currentLocation());
        sendResponse({ active: resolved.active, source: resolved.source, host: location.hostname });
      }
    });
  }

  loadSettings().then(apply);
})();
