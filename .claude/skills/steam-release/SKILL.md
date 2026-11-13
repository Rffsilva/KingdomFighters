---
name: steam-release
description: The Steam release of Kingdom Fighters on Windows, Linux and Mac - the desktop export presets, the SteamService layer and its config file, the Release Steam workflow, the one-time Steamworks setup and the gotchas. Use whenever a change touches the desktop builds, SteamService, data/steam/steam_config.tres, release-steam.yml or build-desktop.yml, or when Ricardo gives the App ID, depot IDs or secrets.
---

# Steam release

Design and setup steps: [docs/tech.md](../../../docs/tech.md#steam-release) (and `#desktop-builds`). Spec: project files `specs/steam-release.md`.

## Files
- `data/steam/steam_config.tres` (`SteamConfig`): App ID, three depot IDs, branch `beta`. **The one place the IDs go; all 0 until Ricardo gives them.**
- `scripts/game/steam_service.gd` (autoload `SteamService`): no-op unless the `desktop_release` feature, the `Steam` singleton and an App ID are all there. Never read it from `scripts/sim/` or `scripts/net/`.
- `.github/workflows/release-steam.yml` (inputs `sha`, `branch`, `dry_run`) and `build-desktop.yml` (build only); they duplicate the Godot setup steps, change both together.
- `tools/steam/make_vdf.py` writes the SteamPipe scripts from the config; `--check` tests it.
- `tools/steam/store_art.py` builds the store art kit (capsules, library art, logo, soundtrack cover, 10 screenshots) from the shot tools and Pillow into `/mnt/project-files/steam/store/`; `--check` tests the sizes. Asset sizes are from memory: check them on the Steamworks "Graphical Assets" page.
- `tests/test_steam_service.gd`, `tests/test_desktop_shell.gd`.

## Steps
1. Change: edit the files above. Tests set `SteamService.forced_release` and `DesktopShell.forced_web` to act as either build.
2. Check: `tools/run_test.sh tests/test_steam_service.gd`, `python3 tools/steam/make_vdf.py --check`, parse the workflow YAML.
3. Release: run **Release Steam** with `dry_run` true first; real uploads go to `beta` only. Making a build public is Ricardo's click in Steamworks. `deploy-new-development` step 4b dispatches the beta upload once the App ID is set.
4. When Ricardo gives the IDs: write them into the .tres, nothing else changes; check the secrets exist (`STEAM_BUILD_USER`, `STEAM_CONFIG_VDF`, and the six Apple ones for notarization).

## Gotchas
- A first import after a project change is slow (the ETC2 ASTC copies the macOS export needs; `import_etc2_astc` is on in `project.godot`); run `--import` before exports and tests.
- The export templates are filtered to Windows, Linux and macOS release only (the full set is 1.3 GB); the cache key is `godot-<version>-desktop`.
- Never ship `steam_appid.txt`; the service sets `SteamAppId` itself. The depot VDF excludes it and the workflow fails if one is found.
- GodotSteam is not vendored yet (archive on GitHub, binaries on Codeberg): vendor it under `addons/godotsteam/`, import twice, and prove the Web and Linux Server exports still start. Its `.gdextension` must list desktop libraries only.
- New files under `user://` are covered by Auto-Cloud only if they sit in the folder listed in tech.md.
- The Mac notarization job needs a macos-latest runner and only runs when all Apple secrets exist; without it the app is ad-hoc signed and macOS shows a Gatekeeper warning.
- Never echo a secret; the saved Steam login (`config.vdf`) can expire, then Ricardo redoes setup step 5.
