(() => {
  const api = globalThis.browser ?? globalThis.chrome;
  const shared = globalThis.TypeShiftShared;
  const fonts = globalThis.TypeShiftFonts || [];
  const STYLE_ID = "typeshift-style";
  const SIZE_ATTR = "data-typeshift-base";
  const SKIP_FONT = ":not(script):not(style):not(noscript):not(svg):not(pre):not(code):not(kbd):not(samp):not(math):not(.fa):not(.fas):not(.far):not(.fab):not(.material-icons)";
  const SKIP_SIZE = "script,style,noscript,svg,pre,code,kbd,samp,math,.fa,.fas,.far,.fab,.material-icons";

  const state = {
    settings: shared.cloneSettings(shared.DEFAULT_SETTINGS),
    observer: null,
    loadedFonts: new Set(),
    sizeScale: 1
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
      ${paragraphs}
    `;
  }

  function skippedForSize(el) {
    return !el || el.nodeType !== 1 || Boolean(el.closest(SKIP_SIZE));
  }

  function parentAlreadyScaled(el) {
    const parent = el.parentElement;
    return Boolean(
      parent &&
      parent.hasAttribute(SIZE_ATTR) &&
      parent.style.getPropertyPriority("font-size") === "important"
    );
  }

  function dependsOnParentSize(el) {
    const parent = el.parentElement;
    if (!parent) return false;
    const before = getComputedStyle(el).fontSize;
    const previous = parent.style.getPropertyValue("font-size");
    const priority = parent.style.getPropertyPriority("font-size");
    const probe = `${(parseFloat(before) || 16) + 17}px`;
    parent.style.setProperty("font-size", probe, "important");
    const after = getComputedStyle(el).fontSize;
    if (previous) parent.style.setProperty("font-size", previous, priority);
    else parent.style.removeProperty("font-size");
    return before !== after;
  }

  function captureBase(el, scale) {
    if (skippedForSize(el) || el.hasAttribute(SIZE_ATTR)) return;
    const computed = parseFloat(getComputedStyle(el).fontSize);
    if (!Number.isFinite(computed) || computed <= 0) return;
    const inheritedFromScaledParent = scale !== 1 && parentAlreadyScaled(el) && dependsOnParentSize(el);
    const base = inheritedFromScaledParent ? computed / scale : computed;
    el.setAttribute(SIZE_ATTR, String(base));
  }

  function captureTree(root, scale) {
    if (!root) return;
    if (root.nodeType === 11) {
      root.childNodes.forEach((child) => captureTree(child, scale));
      return;
    }
    if (root.nodeType !== 1) return;
    if (root === document.documentElement || root === document.head) {
      if (document.body) captureTree(document.body, scale);
      return;
    }
    captureBase(root, scale);
    root.querySelectorAll("*").forEach((el) => captureBase(el, scale));
  }

  function scaleElement(el, scale) {
    if (skippedForSize(el)) return;
    const base = Number(el.getAttribute(SIZE_ATTR));
    if (!Number.isFinite(base) || base <= 0) return;
    el.style.setProperty("font-size", `${base * scale}px`, "important");
  }

  function scaleTree(root, scale) {
    if (!root || scale === 1) return;
    captureTree(root, scale);
    if (root.nodeType === 11) {
      root.childNodes.forEach((child) => scaleTree(child, scale));
      return;
    }
    if (root.nodeType !== 1) return;
    if (root === document.documentElement || root === document.head) {
      if (document.body) scaleTree(document.body, scale);
      return;
    }
    scaleElement(root, scale);
    root.querySelectorAll("*").forEach((el) => scaleElement(el, scale));
  }

  function clearSizeScale() {
    document.querySelectorAll(`[${SIZE_ATTR}]`).forEach((el) => {
      el.style.removeProperty("font-size");
      el.removeAttribute(SIZE_ATTR);
    });
    state.sizeScale = 1;
  }

  function applySizeScale(sizePercent) {
    const scale = sizePercent / 100;
    if (!document.body || scale === 1) {
      clearSizeScale();
      return;
    }
    state.sizeScale = scale;
    scaleTree(document.body, scale);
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
    clearSizeScale();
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
    applySizeScale(resolved.style.sizePercent);
    if (!state.observer) {
      state.observer = new MutationObserver((mutations) => {
        if (!document.getElementById(STYLE_ID)) {
          apply();
          return;
        }
        if (state.sizeScale === 1) return;
        mutations.forEach((mutation) => {
          mutation.addedNodes.forEach((node) => scaleTree(node, state.sizeScale));
        });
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
