-- Marketplace UI routing helpers. Pure Lua: no game APIs.
-- Used to restore the BeamNG screen after the Marketplace overlay closes.

local U = {}

U.REPO_STATE = "menu.mods.repository"

-- Angular / Lua-router names that mean "the stock repository screen".
U.REPO_ROUTES = {
  ["menu.mods.repository"] = true,
  ["pause.mods.repository"] = true,
}

-- Routes that leave the player looking at an empty Angular host / blank UI.
U.STUCK_ROUTES = {
  [""] = true,
  unknown = true,
  blank = true,
  none = true,
  ["menu.blank"] = true,
  blankstate = true,
}

-- Routes that mean a level, loading screen, or play session is in progress.
U.BUSY_ROUTES = {
  play = true,
  loading = true,
  ["menu.loading"] = true,
}

-- Old Angular names that 0.39+ replaced with Vue / Lua-router names.
U.ROUTE_ALIASES = {
  ["menu.mainmenu"] = "menu",
  mainmenu = "menu",
  ["/mainmenu"] = "menu",
}

function U.normalizeRoute(name)
  if type(name) ~= "string" then return nil end
  name = name:match("^%s*(.-)%s*$") or name
  if name == "" then return nil end
  return U.ROUTE_ALIASES[name] or name
end

local function firstString(...)
  for i = 1, select("#", ...) do
    local v = select(i, ...)
    if type(v) == "string" and v ~= "" then return v end
  end
  return nil
end

-- Accepts a route name, an Angular state, or a Lua-router navigation entry.
function U.routeName(entry)
  if entry == nil then return nil end
  if type(entry) == "string" then return U.normalizeRoute(entry) end
  if type(entry) ~= "table" then return nil end
  local n = firstString(entry.routeName, entry.name, entry.state, entry.route, entry.routename, entry.screenId)
  if n then return U.normalizeRoute(n) end
  if type(entry.resolved) == "table" then
    n = U.routeName(entry.resolved)
    if n then return n end
  end
  if type(entry.request) == "table" then
    n = U.routeName(entry.request)
    if n then return n end
  end
  if entry.toRoute ~= nil then
    n = U.routeName(entry.toRoute)
    if n then return n end
  end
  if entry.currentRoute ~= nil then
    n = U.routeName(entry.currentRoute)
    if n then return n end
  end
  if type(entry.routeNode) == "table" then
    n = U.routeName(entry.routeNode)
    if n then return n end
  end
  return nil
end

function U.isRepoRoute(name)
  name = U.normalizeRoute(name)
  if not name then return false end
  if U.REPO_ROUTES[name] then return true end
  return name:find("mods.repository", 1, true) ~= nil
end

function U.isStuckRoute(name)
  name = U.normalizeRoute(name)
  if not name then return true end
  local l = name:lower()
  if U.STUCK_ROUTES[l] then return true end
  return false
end

function U.isBusyRoute(name)
  name = U.normalizeRoute(name)
  if not name then return false end
  local l = name:lower()
  if U.BUSY_ROUTES[l] then return true end
  if l:find("loading", 1, true) then return true end
  return false
end

-- A route we can send the player back to after closing Marketplace.
function U.isSafeReturn(name)
  name = U.normalizeRoute(name)
  if not name then return false end
  if U.isRepoRoute(name) or U.isStuckRoute(name) then return false end
  if name == "menu.mods" or name == "pause.mods" then return false end
  return true
end

function U.fallbackRoute(inLevel)
  return inLevel and "pause" or "menu"
end

-- Recovery / restore must stay idle while a level, load, or BeamMP session owns the UI.
function U.sessionBusy(opts)
  opts = type(opts) == "table" and opts or {}
  if opts.joining or opts.inSession or opts.loading then return true end
  if U.isBusyRoute(opts.current) or U.isBusyRoute(opts.pending) then return true end
  return false
end

-- Decide where to go after the overlay closes.
-- opts: previous, current, inLevel, intercepted, silent
-- Returns target route or nil (leave the current screen alone), plus a reason.
function U.pickRestoreTarget(opts)
  opts = type(opts) == "table" and opts or {}
  if opts.silent then return nil, "silent" end
  if U.sessionBusy(opts) then return nil, "session-busy" end
  local prev = U.normalizeRoute(opts.previous)
  local cur = U.normalizeRoute(opts.current)
  local intercepted = opts.intercepted == true
  if U.isSafeReturn(prev) then
    if cur and prev == cur and not intercepted and not U.isStuckRoute(cur) then
      return nil, "already-there"
    end
    return prev, "previous"
  end
  if not intercepted and U.isSafeReturn(cur) then
    return nil, "overlay-only"
  end
  if intercepted or U.isStuckRoute(cur) or U.isRepoRoute(cur) or not cur then
    return U.fallbackRoute(opts.inLevel == true), "fallback"
  end
  return nil, "noop"
end

-- After a close, should the watchdog force a recovery navigation?
function U.needsWatchdog(opts)
  opts = type(opts) == "table" and opts or {}
  if opts.visible then return false end
  if opts.silent then return false end
  if U.sessionBusy(opts) then return false end
  local cur = U.normalizeRoute(opts.current)
  local pending = U.normalizeRoute(opts.pending)
  if U.isStuckRoute(cur) then return true end
  if U.isRepoRoute(cur) or U.isRepoRoute(pending) then return true end
  return false
end

function U.watchdogTarget(opts)
  opts = type(opts) == "table" and opts or {}
  local prev = U.normalizeRoute(opts.previous)
  if U.isSafeReturn(prev) then return prev end
  return U.fallbackRoute(opts.inLevel == true)
end

return U
