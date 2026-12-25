const api = globalThis.browser ?? globalThis.chrome;
const STORAGE_KEY = "typeShiftSettings";
const NATIVE_APP_ID = "com.typeshift.safari";

function cloneDefaults() {
  return {
    globalEnabled: true,
    defaultStyle: {
      fontFamily: "Atkinson Hyperlegible",
      fontWeight: 400,
      sizePercent: 100,
      lineHeight: 1.65,
      letterSpacing: 0,
      wordSpacing: 0,
      paragraphSpacing: 0,
      alignment: "siteDefault"
    },
    sites: [],
    groups: [],
    presets: [],
    favoriteFontIDs: [],
    recentFontIDs: ["atkinson-hyperlegible"],
    updatedAt: Date.now()
  };
}

async function sendNative(message) {
  if (!api.runtime || !api.runtime.sendNativeMessage) {
    throw new Error("Native messaging is unavailable.");
  }
  return api.runtime.sendNativeMessage(NATIVE_APP_ID, message);
}

async function readLocal() {
  const stored = await api.storage.local.get(STORAGE_KEY);
  return stored[STORAGE_KEY] || cloneDefaults();
}

async function writeLocal(settings) {
  await api.storage.local.set({ [STORAGE_KEY]: settings });
  return settings;
}

async function pullNativeSettings() {
  try {
    const response = await sendNative({ type: "getSettings" });
    if (response && response.ok && response.settings) {
      await writeLocal(response.settings);
      return response.settings;
    }
  } catch (error) {
    console.warn("TypeShift could not read App Group settings.", error);
  }
  return readLocal();
}

async function pushNative(message) {
  const response = await sendNative(message);
  if (!response || response.ok === false) {
    throw new Error((response && response.error) || "The containing app rejected the settings update.");
  }
  if (response.settings) await writeLocal(response.settings);
  return response;
}

async function syncAndBroadcast() {
  const settings = await pullNativeSettings();
  try {
    const tabs = await api.tabs.query({});
    await Promise.all(
      tabs.map((tab) => {
        if (!tab.id) return Promise.resolve();
        return api.tabs.sendMessage(tab.id, { type: "typeshift:settingsUpdated", settings }).catch(() => {});
      })
    );
  } catch (_error) {
    // Tabs without content scripts are ignored.
  }
  return settings;
}

api.runtime.onInstalled.addListener(() => {
  syncAndBroadcast();
});

if (api.runtime.onStartup) {
  api.runtime.onStartup.addListener(() => {
    syncAndBroadcast();
  });
}

api.runtime.onMessage.addListener((message, _sender, sendResponse) => {
  const type = message && message.type;
  if (!type) return;

  (async () => {
    if (type === "getSettings") {
      sendResponse({ ok: true, settings: await pullNativeSettings() });
      return;
    }
    if (type === "setSettings") {
      sendResponse(await pushNative({ type: "setSettings", settings: message.settings || {} }));
      return;
    }
    if (type === "patchSettings") {
      sendResponse(await pushNative({ type: "patchSettings", patch: message.patch || {} }));
      return;
    }
    sendResponse({ ok: false, error: "Unknown message type." });
  })().catch((error) => {
    sendResponse({ ok: false, error: String(error && error.message ? error.message : error) });
  });

  return true;
});

syncAndBroadcast();
