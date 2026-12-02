---
name: web-build
description: How the browser build of Kingdom Fighters is put together and checked - the small core plus content packs loaded on demand, where new art and music must be assigned, the offline service worker, and the Playwright tools that play and measure an exported build. Use whenever you add art, music or a place (so it lands in a pack, not the core), change loading, the web export, the deploy workflow or the HTML shell, or when something works on desktop but not in the browser.
---

# Web build (browser first, Ricardo 2026-12-02)

The browser is the main platform. The first download must stay small; total content may grow freely because it arrives in packs. Design and numbers: [docs/tech.md, Content packs](../../../docs/tech.md#content-packs).

## Rules
- **New art or music goes in a pack, not the core.** After adding a dungeon theme, land, god, race, armor set, weapon or track, run `python3 tools/gen_content_packs.py` and commit `data/packs/packs.json`; `tests/test_content_packs.gd` fails when a path maps to no pack or two. Core holds only what a level 1 character needs for the menu, courtyard and tutorial (budget: core pck under 60 MiB, no pack over 15 MiB).
- **Ask `ContentPacks.the().exists(path)`, never `ResourceLoader.exists`,** for art or sound that may live in a pack: it also requests the pack. A loader that remembers a miss must drop it on `pack_loaded`.
- **Known needs wait behind `PackLoadingBar.wait_for(tree, ids)` at scene entry; unknown needs never block** (another player's gear, a Training Room pick: draw without it, it pops in). Music never blocks.
- Desktop, server, editor and tests have no manifest: everything counts as present. Do not add web-only branches to the sim.
- Anything lossy (picture quality, music bitrate, the sfx bank) is Ricardo's call; measured options are listed in docs/tech.md "Squeezing the packs".

## Build and check (cloud or local)
1. `godot --headless --path . --export-release "Web" build/web/index.html`, then `python3 tools/split_web_packs.py` (needs `pillow`; about 4 minutes; `--no-squeeze` for a quick split), then `python3 tools/web/make_pwa.py`. Exact lines: grep `split_web_packs` and `web_measure` in docs/commands.md.
2. `node tools/web_check.mjs --mode play` and `--mode offline`: a real Crypt and Scrapmoor entry on the split build, Retry, offline reload. `tools/check_web_export.gd` on the core.
3. `node tools/web_measure.mjs`: first-load bytes and seconds, memory, frame times. Headless Chromium draws in software, so frame times only compare builds.

## Gotchas
- A browser keeps sound locked until the first key or click: a check must press a key before it expects a stream.
- Autoloads are not compile-time names in `--script` tests: `ContentPacks` is a `class_name` reached with `ContentPacks.the()`.
- After switching commits, run `--import` before tests (stale class cache). Run tests with `tools/run_test.sh <test> ~/godot/godot`.
- The web templates are fetched out of the 1.3 GB .tpz by HTTP range (only `web_nothreads_*`).
- Exported `.tres` are binary and drop `PackedStringArray` exports: use `Array[String]`.
- Pack file names carry a content hash; the service worker keeps one core cache per build id and never touches packs.
