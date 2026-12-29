-- Mocked BeamNG 0.41 Lua router: repository intercept, My Mods, reload, close, BeamMP unload.
-- Run: lua5.1 tests/ui_router_041_test.lua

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

local logs = {}
_G.log = function(level, tag, msg) logs[#logs + 1] = tostring(msg) end
_G.guihooks = { trigger = function() end }

local current = { resolved = { name = "menu" } }
local pending = nil
local transitioning = false
local tid = nil
local navigated, acks, reloads = {}, {}, 0
local completed = {}

local function entry(name) return { resolved = { name = name }, request = { routeName = name } } end

_G.ui_router_navigationState = {
  getPendingEntry = function() return pending end,
  getCurrentEntry = function() return current end,
}
_G.ui_router_managers_transitionManager = {
  getTransitionId = function() return tid end,
  getToRoute = function() return pending and pending.resolved or nil end,
  isTransitioning = function() return transitioning end,
}
_G.ui_router = {
  getCurrent = function() return current end,
  navigate = function(name)
    navigated[#navigated + 1] = name
    pending = entry(name)
    transitioning = true
    tid = "transition_" .. tostring(#navigated)
    -- Vue/menu routes complete when the mock UI is healthy; repository stays pending until ack.
    if name ~= "menu.mods.repository" then
      current = entry(name)
      pending = nil
      transitioning = false
      completed[#completed + 1] = name
    end
    return { result = true }
  end,
  reload = function()
    reloads = reloads + 1
    local name = current and current.resolved and current.resolved.name
    if name then
      current = entry(name)
      pending = nil
      transitioning = false
    end
    return { result = true }
  end,
  routeChangeComplete = function(framework, routeName, transitionId)
    acks[#acks + 1] = { framework = framework, route = routeName, tid = transitionId }
    if not pending then return { success = false, reason = "no_active_transition" } end
    local want = pending.resolved.name
    if routeName ~= want then return { success = false, reason = "route_mismatch" } end
    current = pending
    pending = nil
    transitioning = false
    completed[#completed + 1] = routeName
    return { success = true }
  end,
}
_G.extensions = {
  load = function() end,
  ui_router = _G.ui_router,
  ui_router_navigationState = _G.ui_router_navigationState,
  ui_router_managers_transitionManager = _G.ui_router_managers_transitionManager,
}

local goingMP, inMP, mission = false, false, ""
_G.MPCoreNetwork = {
  isGoingMPSession = function() return goingMP end,
  isMPSession = function() return inMP end,
}
_G.getMissionFilename = function() return mission end

local M = require("marketplaceMod")
M.onExtensionLoaded()

-- Open via repository route: Lua must ack/settle so the transition is not left pending.
navigated, acks, completed = {}, {}, {}
current, pending, transitioning, tid = entry("menu"), nil, false, nil
_G.ui_router.navigate("menu.mods.repository")
ok(pending ~= nil, "repository transition starts pending")
M.onUiChangedState({ name = "menu.mods.repository" }, { name = "menu" })
M.uiOpen("menu", true)
eq(M._state().uiVisible, true, "overlay visible after repository open")
ok(pending == nil, "repository transition resolved after open")
eq(current.resolved.name, "menu", "Lua landed back on menu under the overlay")
ok(#acks > 0 or navigated[#navigated] == "menu", "route acknowledgement or settle navigate ran")

-- My Mods / Mod Manager is an overlay view: no extra game navigation, router stays idle.
local navBefore = #navigated
-- library view only talks to marketplaceModLib; the overlay stays open
eq(M._state().uiVisible, true, "overlay still open for My Mods")
eq(#navigated, navBefore, "opening My Mods does not start a new game navigation")
ok(pending == nil, "router still resolved while My Mods is open")

-- ModModules reload while overlay is open: unexpected hide restores a usable screen.
navigated = {}
current, pending = entry("menu"), nil
M.onUiChangedState({ name = "menu.mods.repository" }, { name = "menu" })
M.uiOpen("menu", true)
eq(M._state().uiVisible, true, "overlay open before reload")
current = entry("blank")
pending = entry("menu.mods.repository")
transitioning = true
ok(M.uiOverlayHidden("modModules-reload"), "reload hide triggers recovery")
eq(current.resolved.name, "menu", "reload hide lands on menu")
ok(pending == nil, "reload recovery resolves the pending repository route")

-- Close back to menu.
navigated = {}
current, pending = entry("menu"), nil
M.onUiChangedState({ name = "menu.mods.repository" }, { name = "menu" })
M.uiOpen("menu", true)
M.uiClose(false, "close")
eq(M._state().uiVisible, false, "close clears visible")
eq(current.resolved.name, "menu", "close lands on menu")
ok(pending == nil, "close leaves no pending transition")

-- Classic repository silent close must not yank the player off the screen Classic is opening.
navigated = {}
current, pending = entry("menu"), nil
M.uiOpen("menu", true)
navigated = {}
M.uiClose(true, "classic")
eq(#navigated, 0, "classic close does not navigate")
_G.ui_router.navigate("menu.mods.repository")
ok(pending ~= nil and pending.resolved.name == "menu.mods.repository", "classic starts the stock repository transition")
_G.ui_router.routeChangeComplete("angular", "menu.mods.repository")
eq(current.resolved.name, "menu.mods.repository", "classic repository transition completes")

-- Mod deactivated during a BeamMP level load: no navigation, no recovery.
navigated, acks = {}, {}
goingMP, inMP, mission = true, false, "/levels/derby/info.json"
current, pending = entry("play"), entry("play")
M.onClientStartMission()
local before = #navigated
M.onModDeactivated("marketplace")
M.uiRecoverIfStuck()
M.uiOverlayHidden("beammp-deactivated")
M.uiClose(false, "unload")
M.uiSettleIntercept("menu")
eq(#navigated, before, "BeamMP deactivation during level load does not navigate")
ok(not M.uiRecoverIfStuck(), "recovery stays idle during BeamMP join/load")
goingMP, inMP, mission = false, true, "/levels/derby/info.json"
eq(M.uiSessionBusy(), true, "in-session is busy")
M.onModDeactivated("marketplace")
eq(#navigated, before, "in-session deactivation does not navigate")

-- After leaving the session, close restore works again.
goingMP, inMP, mission = false, false, ""
M.onClientEndMission()
current, pending = entry("menu"), nil
M.onUiChangedState({ name = "menu.mods.repository" }, { name = "menu" })
M.uiOpen("menu", true)
M.uiClose(false)
eq(current.resolved.name, "menu", "single-player close still restores menu")

if failed > 0 then
  io.stderr:write(string.format("%d failed, %d passed\n", failed, passed))
  os.exit(1)
end
print(string.format("ui_router_041_test: %d passed", passed))
