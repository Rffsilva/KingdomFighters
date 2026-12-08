---
name: project-hal
description: Project Hal is the bot that plays the new client (next/) end to end in headless Chromium and tries every feature - the title, every courtyard stop and menu, trades, ten classes, six dungeons, the Deep, Survivor, six Open World lands, Battles, the Duel Pit, Training, the Tutorial, Online with two browsers, a phone - and writes a pass / warn / fail report with pictures. Use when Ricardo asks to play the game end to end, "run Hal", test everything or check nothing broke; before a /next deploy or a release; and whenever a thread builds or changes something a player can reach in next/ (add a Hal feature for it and run the matching ones).
---

# Project Hal

The tool is `next/tools/hal/` and its manual is [next/tools/hal/README.md](../../../next/tools/hal/README.md) (run, parts, how to add a feature, the rules). This skill says when and how to use it.

## Run it
```
cd next && node tools/hal/hal.mjs            # everything, about 20 minutes in the cloud with --jobs 4
node tools/hal/hal.mjs --list
node tools/hal/hal.mjs --only <ids or id starts> [--quick] [--skip online]
```
Needs `npm install`, `npm run data`, `node tools/bundle_data.mjs` and Playwright's Chromium (cloud sessions have it in `/opt/node-tools`: `export NODE_PATH=/opt/node-tools/node_modules`; Hal and the other next tools find it through `tools/playwright_any.cjs`). Hal starts its own dev server; `--base <url>` plays a deployed build instead.

- **A thread's own change**: run only the features that touch it (`--only menu.castle,courtyard`), about a minute. Do not run the whole thing for a small change.
- **The whole run** is a long run: on Ricardo's Windows machine through Remote Control when he is there to approve it, else in the cloud, and say which.
- Give Ricardo `report.html` and the `shots/` folder (copy the run to `/mnt/project-files/hal/<date>/`), and lead with the fails and warnings in plain words.

## Read the report
PASS: every check held, no page error. WARN: it worked, with something to look at. FAIL: a check failed, the page logged an error, or time ran out (the line names `features/<file>.mjs:<line>`).
Before calling a fail a game bug, open the feature's last picture and its notes: a bot that stands still is a bot bug first (`stall` in the notes gives position, room and what blocked it). A real game bug gets fixed in the same thread when small, else a line in docs/todo.md.

## When you build something in next/
1. Add or extend a feature in `next/tools/hal/features/` in the same PR (the README has the shape). A new page, courtyard stop or courtyard menu without one fails `hal.coverage`.
2. Play it like a player: walk, Interact, click; check the result in the save or the sim.
3. Run it, and the features around it, and put the lines in the PR.

## Known limits (2026-12-08)
Hal plays the parked systems too (it previews `kf.parked=none`; `parked: "default"` in `t.context` plays the game as shipped, and `courtyard.parked` checks the shipped list is closed). Under load a first key press can be dropped: retry a key that opens a menu. No gamepad. The fighter bot is plain, so falls on hard floors (the Deep, Crypt floors 2 and 3 at low level, a few classes on some seeds) are warnings, not balance findings. `index.html` (the migration spike page) is left out: it needs the packed art atlas. Online features need `npx tsx` (downloaded on first use) and run one at a time.
