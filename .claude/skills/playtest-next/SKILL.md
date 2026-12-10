---
name: playtest-next
description: Play the new PixiJS/TypeScript web build (https://play.kingdomfighters.dev/next/, or a local dev server) with bots in a real Chrome via Playwright: make a character of each of the ten classes, level it to 5 through Survivor, clear a dungeon floor and an Open World land, screenshot, and log every crash, stuck state and UI problem. Use when Ricardo asks to test, playtest or "play through" the next build, to check that every class can reach level 5, or to find bugs by playing rather than reading code.
---

# Playtest the next build

**Since 2026-12-08 the whole-game check is Project Hal** (`node next/tools/hal/hal.mjs`, skill `project-hal`): one runner, every feature, a pass / warn / fail report. Use the scripts below for what Hal does not do: leveling each class to 5 through Survivor on a real GPU, and the first-minutes timing table.

The game lives in the page (`window.__mode`, `window.__kingdom`), so a bot can step the real sim in a tight in-page loop without rendering: a 20 minute Survivor run takes about a minute. The scripts are in `next/tools/playtest/` (Python + Playwright, drives the installed Chrome with its real GPU; `pip install playwright`, no browser download). Run them from a scratch folder; they write `logs/` and `shots/` in the current directory. `KF_BASE=http://localhost:5173/` points them at a dev server.

## Run
```
python turbo_survivor.py <class> [seconds]      # level 5 via Survivor runs; REACHED LEVEL line; 9 of 10 classes need under 10 min
python dungeon_bot.py <class> [theme] [level]   # floor 1 of a dungeon at level 5; RESULT cleared floor / RESULT end
python world_bot.py <class> [land]              # Open World land, all camps; RESULT kills visited
```
Run four at once with `xargs -P 4`; more starts to hurt. Classes: barbarian gladiator crusader druid wizard scholar cleric monk ranger assassin.

## The first minutes of a new player
`node next/tools/first_minutes.mjs [baseUrl] [class]` (Node, Playwright's own headless Chromium, no real Chrome needed) starts with empty storage at the title, makes a family, and plays what a new player gets: the first fight in the Crypt, the chest, the card. It prints the clicks before playing and, in game seconds, the first hit, kill, level up, drop and the chest. Run it before and after any change to the title, the creator, the start of `kingdom.html`, XP or the Crypt's first floor, and put both tables in the PR. `PAGE=...` measures one page (a seed, a floor), `SHOTS=<dir>` saves a picture per milestone. "never" on a milestone is a finding: the first run of it found that a cleared floor could not be walked to its chest.

## How it works (so you can extend it)
- Hook: an init script wraps the mode's `step` once to capture the `SimInput` constructor (`window.__SI`), then `window.__chunk(n)` / `__bot(n)` / `__wbot(n)` build inputs and call `mode.step(input)` n times. `auto_flags = 0x7fffffff` turns every combat option on (that is what Survivor does itself).
- Facing numbers: 0 E, 1 SE, 2 S, 3 SW, 4 W, 5 NW, 6 N, 7 NE. Survivor card picks: the overlay ignores keys for 350 ms of real time, so the chunk returns when `overlay.open` and Python presses Enter.
- XP is paid only when a Survivor run ends (fall or win), not when you leave it. Pages opened with `?class=` use a sample character and save nothing; open the page without `?class=` after the launcher made a save to level a real one.
- Dungeons: BFS on `map.is_floor`, steering to tile centres; stuck detection (position unchanged 40 ticks) swaps in other directions. The chest check needs `runner.at_chest(0)`.
- Open World: BFS over `map.open_cells` (1200 px cells) to the nearest unvisited camp centre, chase what wakes. The player is `mode.me`.
- The bots steer at tile centres and can hang on a room corner (Crypt floor 1, seeds 6 and 8): look at the picture before calling a floor stuck.
- A bot that stands still is a bot bug first: check position before blaming the game (the three stuck dungeon runs of the first pass were never checked).

## Headless checks of the other modes (`next/tools/playtest/browser/`, Node + Playwright, 2026-12-07)
These run in headless Chromium against a dev server (`KF_BASE`, default `http://localhost:5199/`; `NODE_PATH=/opt/node-tools/node_modules node <script>`), from a scratch folder (they write screenshots there):
- `tutorial.cjs`: every lesson, every step, played through its own demo track; prints a step whose demo does not complete it.
- `duel.cjs duel|training`: real keys for 3 s, then a bot plays the best of three to the result card.
- `battle.cjs "?class=barbarian&level=20&seed=5"`: a whole siege to the result card.
- `spots.cjs`: stands at each courtyard stop (`kingdom.html?at=<spot>`), presses Interact and prints what opened.
- Online: `npx tsx tools/online_browser.ts`, `tools/online_ui.ts` and `tools/courtyard_room.ts` (two pages against a local Node server; never the live one).
Every page sets `window.__mode` and `window.__shell`. `SimInput.move_dir` is a facing number (0 to 7, -1 none), not a vector. A fighter's `health` is a method. The browser save is the roster `kf.next.save.v2` (`{slots, active, chest}`).

## Forcing a moment in the browser (no bot needed)
In `kingdom.html?theme=0&floor=1&seed=12`, from `page.evaluate`: a fall is `sc.outcome = 'fell'; sc.outcomeTicks = 31` (`sc = __kingdom.scene`); a cleared floor at its chest is `for (const r of sc.runner.rooms) r.set('cleared', true)` then the fighter's `pos` set to `sc.map.tile_to_px(sc.runner.chest_feature(0).get('tile'))` times 100 (a little below it), then Interact (`KeyP`). `__shell.pause()` opens the pause menu, `__kingdom.toasts.push(...)` shows a toast. The title page in dev is `launcher.html` (`#play`, `#characters`), not `/`.

## Gotchas from the hundred fixes (2026-12-08)
- In dev, `await import('/src/sim/sim_input.ts')` inside `page.evaluate` gives the real `SimInput`: no init-script hook needed.
- `kingdom.html` needs about 5 s after `__kf.ready` before keys count, and a bare key press counts only once the mode polled input (wait about 0.9 s). `mode.useSpot({id, name}, mode.scene)` opens a stop's menu without walking; the courtyard is rebuilt at every menu close.
- A lived-in castle: `realm.buildings.set('keep', 6)`, `realm.treasury`, `realm.goods.set(...)`, `realm.renown`. Skill points without play: `__game.sheet.skill_xp.set(skill.data_path(), 10000000)`.
- A Survivor result card shows only if the run ends inside `mode.step` (not by setting `run.fell`), and ignores Interact for its first 60 ticks. `__tutorial.onLessonDone()` shows the lesson card without finishing a lesson.
- `page.goto` to the same page with another `#hash` does not reload it: open a new page (or `reload()`). `hub.html` no longer saves a Hero when there is no save.
- `npx tsx` downloads on first use. Long heredoc scripts can be refused by the shell's safety check: write the script file with the Write tool.
- Many helpers at once: one `git worktree` each with its own copy of `next/node_modules` and links to `next/data` and `next/build`, one vite port each; keep `next/node_modules`, `next/data`, `next/build` in `.git/info/exclude` (the links are not caught by the folder rules of `.gitignore`).

## Bug batches of 100 (bug week, 2026-12-08)
- The rules every helper gets are `/mnt/project-files/specs/bug-batches-rules.md` (what counts as a fix, hard rules, the list file each one writes). Four Sonnet helpers with one area each (castle, runs, menus, shell and Online plus `next/server`), one worktree and one vite port each.
- One round gives about 50: helpers report 10 to 16 each and do not pad. Run a second round on the same areas with **new angles** (odd and corrupt saves, long sessions, a mocked pad through `navigator.getGamepads`, 844x390 touch, resize and rotation, clock jumps, two windows of one account, every "For others" item handed to the file's owner), then one helper alone on the leftovers. Yield falls each round (52, 37, 8).
- Hal's dev server serves the main checkout: never merge a helper branch while a Hal run is going (the reload fails whatever feature is playing). Run Hal before the helpers start or after the last merge.
- Playwright's `isEnabled()` and `click()` treat `aria-disabled="true"` as disabled: a bot's click on a spent button waits and times out. Check `isEnabled` and give the click a short timeout.
- `next/tools/playtest/browser/odd_addresses.cjs` opens every page with wrong address values (class, land, seed, floor, `#page`) and prints error pages. `__mode.settle()` shows a Survivor result card; `mode.useSpot(...)` then `__shell.menu.closeAll()` runs through the stops fast; snapshot positions in tests are sim units (x100); `next/server` needs its own `npm install` before its tests; `src/ui` has no DOM test environment (only pure parts get vitest cases).

- Batch 4 lessons: the menus' `Game` reads `Date.now`, not `mode.clock` (move time with an init script that patches `Date.now`); boss floors spawn the boss on wake (put the player in `boss_room`); `npx vite --port N` silently takes the next free port when N is busy (read the log); a helper for the rules works in the main checkout (it needs the imported Godot project) and follows `sim-to-ts`; a restarted session leaves a helper's commits in its worktree: read `git log` there before starting it again.

- Batch 5 lessons (five helpers, 52 fixes; the new angles gave 8 to 12 each): casting every Skill in the generated sim against its card text finds rule bugs no page shows (the helper works in the main checkout, follows `sim-to-ts`; a new FighterState variable moves every golden, so reuse a field such as `path_origin`; `next/data` is stale after a `.tres` edit until `npm run data` and `node tools/bundle_data.mjs`). The specs of a round go in `/mnt/project-files/specs/bug-batch-<N>.md` (bundles with file ownership and angles). Hand every "For others" item to one last helper working alone in the main checkout after the merge: it gave 11 more. `stack.closeAll()` in hub.html navigates away. The first dev load of kingdom.html can take over 15 s: wait for `__kf.ready`. A helper that adds a line to the hint (a floor's opening words) breaks tests that step a few ticks and expect an empty hint: run `test/client test/modes test/ui test/online` on the merged code, and rerun `test/online/descent.test.ts` alone before believing a failure (it is timing-sensitive under load).

- Batch 6 lessons (2026-12-10, ten helpers in three rounds: 44, 38, 25): the richest ground was **code merged in the last two days** and **flows played to their end**: the story quests played in order found that Skills never gained experience (a Godot class nobody ported: when a counter never moves, grep `scripts/game` for the class that feeds it); party runs on a local Node server with two or three pages gave 8 to 12 a helper (the generated code can call a Godot function the hand-written `src/gd/runtime.ts` lacks, and no golden reaches it); the **built site** (`tools/build_site.mjs`, atlas packs) was clean. Helpers who only read old files gave 4 to 9. Setup in a fresh container: Godot 4.7.1 from the GitHub release zip, `--import`, `npm ci` in `next/` and `next/server/`, `npm run data`, `node tools/bundle_data.mjs`, `npm run atlas` (about 20 min in all). `sim:golden` does not re-record the sheet and dungeon_run goldens (`tools/golden/record.sh sheet`, `dungeon_run`). The glossary JSON is generated (`tools/glossary_dump.gd`): fix words in `scripts/game/glossary.gd`, never only in `next/src/ui/data/glossary.json`. Helpers cannot stop servers by pattern (use pid files). `test/online/vault_sync.test.ts` also fails under load and passes alone. Count doubles between helpers once (five of 107).

## Known gaps
No Survivor card or Open World check in headless Chromium beyond the Python bots. Courtyard quests are not played (only a walk and a screenshot). Dungeon bots do not use Specials or Dodge by hand. Survivor "win" (72000 ticks) works; Super is not triggered by hand.

## Report
Per class: level reached, runs, deaths, errors (`PAGEERR`, `CONSOLE`, `HTTP`), screenshots of anything odd. Then fix what is a code bug in a PR (a bot failure is not one), and list design observations separately. The first report is in the thread of 2026-12-06.
