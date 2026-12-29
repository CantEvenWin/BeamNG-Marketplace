// JS close/exit restore helpers. Run: node tests/ui_restore_test.mjs
import {
  routeNameOf, isRepoRoute, isStuckRoute, isSafeReturn, pickRestoreTarget, FALLBACK_STATES, REPO_STATE,
  sessionBusy, isBusyRoute,
} from "../ui/modModules/marketplaceMod/marketplaceMod.js";

let failed = 0, passed = 0;
function eq(a, b, msg) {
  if (a !== b) { failed++; console.error(`FAIL: ${msg} (got ${JSON.stringify(a)}, expected ${JSON.stringify(b)})`); }
  else passed++;
}
function ok(v, msg) { eq(!!v, true, msg); }

eq(routeNameOf("menu.mainmenu"), "menu", "alias menu.mainmenu");
eq(routeNameOf({ name: REPO_STATE }), REPO_STATE, "angular state");
eq(routeNameOf({ currentRoute: { resolved: { name: "pause" } } }), "pause", "router entry");
ok(isRepoRoute("menu.mods.repository"), "repo");
ok(isStuckRoute("unknown"), "unknown stuck");
ok(isStuckRoute(null), "null stuck");
ok(isSafeReturn("menu"), "menu safe");
ok(!isSafeReturn("menu.mods"), "abstract mods unsafe");
ok(FALLBACK_STATES.includes("menu") && FALLBACK_STATES.includes("pause") && FALLBACK_STATES.includes("play"), "fallbacks include Vue routes");
ok(isBusyRoute("play"), "play busy");
ok(sessionBusy({ joining: true }), "join busy");
ok(!sessionBusy({ current: "menu" }), "menu not busy");

let r = pickRestoreTarget({ previous: "menu", current: "menu.mods.repository", intercepted: true });
eq(r.target, "menu", "restore previous");
r = pickRestoreTarget({ previous: "menu.mainmenu", current: "unknown", intercepted: true });
eq(r.target, "menu", "alias previous");
r = pickRestoreTarget({ current: "blank", intercepted: true });
eq(r.target, "menu", "blank falls back to menu");
r = pickRestoreTarget({ current: "blank", intercepted: true, inLevel: true });
eq(r.target, "pause", "in-level fallback pause");
r = pickRestoreTarget({ previous: "play", current: "play", intercepted: false });
eq(r.target, null, "overlay-only stays");
eq(r.reason, "session-busy", "play stays put");
r = pickRestoreTarget({ previous: "menu", current: "menu", intercepted: true });
eq(r.target, "menu", "intercept remounts menu");
r = pickRestoreTarget({ silent: true, previous: "menu", current: REPO_STATE });
eq(r.target, null, "silent skip");
r = pickRestoreTarget({ previous: "menu", current: "play", intercepted: true, joining: true });
eq(r.target, null, "no restore during a BeamMP join");
eq(r.reason, "session-busy", "session busy reason");

if (failed) {
  console.error(`${failed} failed, ${passed} passed`);
  process.exit(1);
}
console.log(`ui_restore_test.mjs: ${passed} passed`);
