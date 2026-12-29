# Changelog

## 1.1.1

- Opening Marketplace from Mods → Repository now finishes the BeamNG 0.41 Lua router handshake, so the transition cannot sit pending on `menu.mods.repository`.
- Using My Mods / Mod Manager, updates, or Browse no longer leaves an empty loading screen if the overlay is hidden or the UI modules reload.
- If the overlay disappears, Marketplace restores the main menu, or the pause menu when a level is loaded, unless the game is already navigating, a level is loading, or a BeamMP join/session is in progress.
- Overlay hide, unload, and route-acknowledgement reasons are written to `beamng.log`.
- Marketplace no longer ships a Vue UI mod entry. That entry made BeamNG reload every Vue UI mod when BeamMP turned Marketplace off during a join, which could send the player back to the main menu.

## 1.1.0

- Fixed closing Marketplace leaving BeamNG.drive on a black/blank screen on 0.39–0.41, where the Vue UI and Lua router own menu navigation.
- Close, Esc, and Back now restore the previous menu, pause, or play route through `ui_router`, with a short watchdog if the screen stays blank.
- Added a Vue UI mod entry so the overlay still boots on the current UI stack.
- Toggle Marketplace is registered on the current input-action path as well as the legacy one.
- Opening the stock Mods Manager uses the Lua router on current game versions.
- Compatibility labels know about BeamNG.drive 0.40 and 0.41.

## 1.0.0

- Initial public release
