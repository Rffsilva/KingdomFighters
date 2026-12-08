# Project Hal

Hal is a player made of code. It opens the new client (`next/`) in headless Chromium, plays every part of it the way a
person would (it walks, presses Interact, clicks menus, fights), and writes a report with a picture of each step.
One feature of the game is one entry in `features/*.mjs`; `hal.coverage` fails when a page, a courtyard stop or a
courtyard menu has no entry.

## Run

From `next/` (after `npm install`, `npm run data`, `node tools/bundle_data.mjs`):

```
node tools/hal/hal.mjs                         # everything, about 20 minutes; Hal starts its own dev server (port 5197)
node tools/hal/hal.mjs --list                  # what Hal knows, by area
node tools/hal/hal.mjs --only menu,dungeon.crypt   # ids or the start of ids
node tools/hal/hal.mjs --skip online --quick   # leave out an area; --quick leaves out the slow ones
node tools/hal/hal.mjs --base https://play.kingdomfighters.dev/next/   # a deployed build
```

`--out <dir>` (default `hal-run/`, ignored by git), `--jobs <n>` (default 3; 4 is the most a cloud session takes),
`--headed` to watch. `HAL_JOURNEY_MINUTES=20` makes the one-save journey longer (default 5).
Exit code 1 when a feature failed. Read `report.md` (or `report.html` with the pictures); `report.json` is for tools.

PASS: every check held and the page logged no error. WARN: it worked, but something is worth a look (the bot fell,
a room was skipped). FAIL: a check failed, the page threw, or the feature ran out of time; the line names the
feature file and line.

## The parts

- `hal.mjs`: the runner and the `Trial` a feature gets (`context`, `open`, `ready`, `ok`, `warn`, `note`, `fact`, `shot`).
  A page error, a console error or a failed request fails the feature by itself.
- `brain.js`: injected into every page as `window.__hal`. It captures the page's `SimInput`, steps the real sim
  (`__kingdom.step`, `__mode.step`) and holds the players: `walkTo(spot)`, `interact()`, `fight(n, style)` for
  dungeons, `survive(n)`, `world(n)`, `battle(n)`, `duel(n)`, plus `menu()` and `outline()` to read what is on screen.
- `features/shared.js`: `playFloor` (a floor to its chest card, with stall diagnostics), `saved`, `interact`, `menu`.
- `features/*.mjs`: title, courtyard, menus, dungeons (classes, themes, boss floor, the Deep, a fall, the Gatekeeper),
  modes (Survivor, six lands, the god arena, Battles, Duel Pit, Training Room, Tutorial), online (two browsers and a
  local server through `tools/online_ui.ts`, `courtyard_room.ts`, `online_browser.ts`), extras (the journey of one
  save, a phone, the developer pages, coverage).

## Add a feature

Every thread that builds something a player can reach in `next/` adds or extends a feature in the same PR.

```js
{ id: "menu.my_shop", area: "menus", title: "My shop: buy and wear",
  covers: { spots: ["my_shop"], pages: ["kingdom.html"] },   // what hal.coverage counts
  async run(t) {
    const p = await t.open("kingdom.html?fresh=1&class=crusader&level=12&first=0&at=my_shop");
    await t.ready(p, "kingdom");
    await interact(p);                                         // the real key, as a player
    t.ok((await menu(p)).title === "My shop", "the shop opens");
    await p.click("text=Buy");
    t.ok((await saved(p)).gold < 500, "buying costs gold");
    await t.shot(p, "bought");
    t.summary = "bought one piece";
  } }
```

Rules that kept Hal honest:

- **Play, do not poke.** Reach a thing the way a player does (walk, Interact, click). Call the game's own methods only
  to set a scene (`enterDungeon`), never to produce the result you then check.
- **Check the outcome in the save or the sim**, not that a button exists: gold went down, the piece is worn, XP was paid.
- **A fixture is a starting point, not a pass.** Seed a save through `t.context({ storage })` when a feature needs a
  grown Kingdom; say so in a `note`.
- **A bot that stands still is a bot bug first.** `playFloor` returns `stall` with the position, the room and what was
  in the way; look at the picture before blaming the game.
- **A new courtyard stop** goes in `SPOTS` in `features/courtyard.mjs` (the tour fails on a stop it does not know).
- Mark a feature `slow: true` when it takes more than about 20 s, `alone: "online"` when it starts a server.

## Parked systems

Hal plays everything, the parked systems too: every browser it opens previews `kf.parked=none` (a parked system is hidden,
never deleted). `t.context({ parked: "default" })` plays the game as shipped; `courtyard.parked` checks that the stops of the
shipped `PARKED` list do nothing. The Online tools take the same preview through `KF_PARKED`.

## What Hal does not do

- No gamepad: keyboard, mouse and touch only.
- No judgement of looks or sound; the pictures are there for a person to judge.
- It is a plain fighter (walk to the nearest foe, press everything, dodge nothing): a fall on a hard floor is a
  warning, not a balance verdict.
- The Godot game is not played.
