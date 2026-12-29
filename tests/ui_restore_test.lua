-- Close/exit state-restoration tests for Marketplace.
-- Run: lua5.1 tests/ui_restore_test.lua

package.path = "lua/common/?.lua;lua/ge/extensions/?.lua;" .. package.path

local failed, passed = 0, 0
local function eq(a, b, msg)
  if a ~= b then
    failed = failed + 1
    io.stderr:write("FAIL: " .. msg .. " (got " .. tostring(a) .. ", expected " .. tostring(b) .. ")\n")
  else
    passed = passed + 1
  end
end
local function ok(v, msg) eq(not not v, true, msg) end

local UI = require("marketplaceModUi")

eq(UI.routeName("menu.mainmenu"), "menu", "alias menu.mainmenu -> menu")
eq(UI.routeName({ name = "menu.mods.repository" }), "menu.mods.repository", "angular state name")
eq(UI.routeName({ currentRoute = { resolved = { name = "pause" } } }), "pause", "lua router entry")
eq(UI.routeName({ request = { routeName = "play" } }), "play", "request routeName")
ok(UI.isRepoRoute("menu.mods.repository"), "repo route")
ok(UI.isRepoRoute("pause.mods.repository"), "pause repo route")
ok(not UI.isRepoRoute("menu"), "menu is not repo")
ok(UI.isStuckRoute(nil), "nil route is stuck")
ok(UI.isStuckRoute("unknown"), "unknown is stuck")
ok(UI.isStuckRoute("blank"), "blank is stuck")
ok(not UI.isStuckRoute("menu"), "menu is not stuck")
ok(UI.isSafeReturn("menu"), "menu is safe")
ok(UI.isSafeReturn("pause.mods.local"), "mods local is safe")
ok(not UI.isSafeReturn("menu.mods.repository"), "repo is not a return target")
ok(not UI.isSafeReturn("menu.mods"), "abstract mods is not a return target")
eq(UI.fallbackRoute(false), "menu", "menu fallback")
eq(UI.fallbackRoute(true), "pause", "pause fallback in a level")

local t, why = UI.pickRestoreTarget({ previous = "menu", current = "menu.mods.repository", intercepted = true })
eq(t, "menu", "restore previous menu after repository intercept")
eq(why, "previous", "reason previous")

t, why = UI.pickRestoreTarget({ previous = "menu.mainmenu", current = "unknown", intercepted = true })
eq(t, "menu", "normalize old mainmenu alias")

t, why = UI.pickRestoreTarget({ previous = nil, current = "unknown", intercepted = true, inLevel = false })
eq(t, "menu", "stuck unknown falls back to menu")
eq(why, "fallback", "fallback reason")

t, why = UI.pickRestoreTarget({ previous = nil, current = nil, intercepted = true, inLevel = true })
eq(t, "pause", "in-level fallback is pause")

t, why = UI.pickRestoreTarget({ previous = "play", current = "play", intercepted = false })
eq(t, nil, "overlay-only close on play leaves the route")
eq(why, "session-busy", "play does not restore or recover")

t, why = UI.pickRestoreTarget({ previous = "menu", current = "menu", intercepted = true })
eq(t, "menu", "intercepted close remounts menu even if Lua never left it")

t, why = UI.pickRestoreTarget({ silent = true, previous = "menu", current = "menu.mods.repository" })
eq(t, nil, "silent close does not restore")

ok(UI.needsWatchdog({ visible = false, current = "unknown", intercepted = true }), "watchdog unknown")
ok(UI.needsWatchdog({ visible = false, current = "menu.mods.repository", intercepted = true }), "watchdog leftover repo")
ok(UI.needsWatchdog({ visible = false, current = "menu", pending = "menu.mods.repository" }), "watchdog pending repo")
ok(not UI.needsWatchdog({ visible = true, current = "unknown" }), "no watchdog while open")
ok(not UI.needsWatchdog({ visible = false, current = "menu", intercepted = true }), "menu is healthy")
ok(not UI.needsWatchdog({ visible = false, current = "play", inLevel = true }), "no watchdog in a level")
ok(not UI.needsWatchdog({ visible = false, current = "menu", joining = true }), "no watchdog during BeamMP join")
ok(UI.sessionBusy({ inSession = true }), "BeamMP session is busy")
ok(UI.isBusyRoute("play"), "play is a busy route")
eq(UI.watchdogTarget({ previous = "pause.mods.local", inLevel = true }), "pause.mods.local", "watchdog prefers previous")
eq(UI.watchdogTarget({ inLevel = false }), "menu", "watchdog menu fallback")

t, why = UI.pickRestoreTarget({ previous = "menu", current = "play", joining = true, intercepted = true })
eq(t, nil, "no restore navigation during a BeamMP join")
eq(why, "session-busy", "session busy reason")

-- Integration: marketplaceMod restore talks to a fake Lua router.
local navigated, reloaded = {}, 0
local current = { resolved = { name = "menu.mods.repository" } }
_G.log = function() end
_G.guihooks = { trigger = function() end }
_G.extensions = {
  load = function() end,
  ui_router = {
    getCurrent = function() return current end,
    navigate = function(name) navigated[#navigated + 1] = name; current = { resolved = { name = name } }; return { result = true } end,
    reload = function() reloaded = reloaded + 1; return { result = true } end,
  },
}
_G.ui_router = _G.extensions.ui_router

local M = require("marketplaceMod")
M.onExtensionLoaded()
M.onUiChangedState({ name = "menu.mods.repository" }, { name = "menu" })
M.uiOpen("menu", true)
eq(M._state().uiVisible, true, "uiOpen marks visible")
M.uiClose(false)
eq(navigated[#navigated], "menu", "uiClose navigates back to menu")
eq(M._state().uiVisible, false, "uiClose clears visible")

-- Silent close (Classic repository) must not yank the player off the stock screen.
current = { resolved = { name = "menu.mods.repository" } }
M.uiOpen("menu", true)
navigated = {}
current = { resolved = { name = "menu.mods.repository" } }
M.uiClose(true)
eq(#navigated, 0, "silent close does not navigate")

-- Watchdog recovers a blank/unknown route after close.
navigated = {}
current = { resolved = { name = "menu.mods.repository" } }
M.uiOpen("menu", true)
M.uiClose(false)
M.onUpdate(0.05) -- advance the UI clock so the watch window is active
current = { resolved = { name = "blank" } }
ok(M.uiRecoverIfStuck(), "watchdog recovers blank route")
eq(navigated[#navigated], "menu", "watchdog target menu")

if failed > 0 then
  io.stderr:write(string.format("%d failed, %d passed\n", failed, passed))
  os.exit(1)
end
print(string.format("ui_restore_test: %d passed", passed))
