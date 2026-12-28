// Vue UI mod entry for BeamNG.drive 0.39+.
// Boots the Marketplace overlay even when the Angular host has not loaded
// ui/modModules yet, and recovers the Lua router if close leaves a blank screen.

const MOD_ID = "marketplaceMod"
const MODULE_URL = "/ui/modModules/marketplaceMod/marketplaceMod.js"

function lua(cmd) {
  try {
    if (window.bngApi && typeof window.bngApi.engineLua === "function") {
      window.bngApi.engineLua(cmd)
      return
    }
  } catch (e) { /* ignore */ }
  try {
    if (window.beamng && typeof window.beamng.sendEngineLua === "function") {
      window.beamng.sendEngineLua(cmd)
    }
  } catch (e) { /* ignore */ }
}

function recover() {
  lua('extensions.load("marketplaceMod"); extensions.marketplaceMod.uiRecoverIfStuck()')
}

function hideOverlay() {
  try {
    const m = window.MarketplaceModMarket
    if (m && m.isOpen && m.isOpen() && m.close) m.close(true)
    const el = document.getElementById("rfm")
    if (el) el.classList.remove("open")
  } catch (e) { /* ignore */ }
}

async function ensureMarket() {
  if (window.MarketplaceModMarket) return window.MarketplaceModMarket
  try {
    await import(MODULE_URL)
  } catch (e) {
    console.error("Marketplace Vue boot: module import failed", e)
  }
  if (window.MarketplaceModMarket) return window.MarketplaceModMarket
  // Angular host path: the module registers itself on load. Give it a tick.
  await new Promise(r => setTimeout(r, 0))
  return window.MarketplaceModMarket || null
}

function bindRouterRecovery() {
  const onRoute = () => {
    const m = window.MarketplaceModMarket
    if (m && m.isOpen && m.isOpen()) return
    recover()
  }
  try {
    window.addEventListener("popstate", onRoute)
  } catch (e) { /* ignore */ }
  try {
    if (window.vueRouter && typeof window.vueRouter.afterEach === "function" && !window.__marketplaceModVueHook) {
      window.__marketplaceModVueHook = window.vueRouter.afterEach(() => onRoute())
    }
  } catch (e) { /* ignore */ }
}

export async function onLoad() {
  lua('extensions.load("marketplaceMod"); extensions.load("marketplaceModLib"); extensions.load("ui_router")')
  await ensureMarket()
  bindRouterRecovery()
  recover()
}

export function onUnload() {
  hideOverlay()
  recover()
  try {
    if (typeof window.__marketplaceModVueHook === "function") {
      window.__marketplaceModVueHook()
      window.__marketplaceModVueHook = null
    }
  } catch (e) { /* ignore */ }
}

export { MOD_ID }
