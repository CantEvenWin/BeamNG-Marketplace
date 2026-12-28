# Changelog

## 1.1.0

- Fixed closing Marketplace leaving BeamNG.drive on a black/blank screen on 0.39–0.41, where the Vue UI and Lua router own menu navigation.
- Close, Esc, and Back now restore the previous menu, pause, or play route through `ui_router`, with a short watchdog if the screen stays blank.
- Added a Vue UI mod entry so the overlay still boots on the current UI stack.
- Toggle Marketplace is registered on the current input-action path as well as the legacy one.
- Opening the stock Mods Manager uses the Lua router on current game versions.
- Compatibility labels know about BeamNG.drive 0.40 and 0.41.

## 1.0.0

- Initial public release
