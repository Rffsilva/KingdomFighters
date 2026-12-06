---
name: port-to-ts
description: Port a GDScript class of Kingdom Fighters (scripts/sim, scripts/game, scripts/server) to TypeScript in next/ with gd2ts and prove it matches Godot with a golden trace. Use for the Godot to PixiJS migration, whenever a script gains or changes logic that next/ already ports, or when a G.ext is unresolved.
---

# Port a GDScript class to TypeScript

The migration keeps the `.gd` files as the source of truth until Godot is gone; `next/src/sim` and `next/src/game` are generated, never edited by hand.

1. **Generate.** Sim: `npm run sim:gen` (from `next/`). Game and server logic: add the file's stem to `LIST` in `next/tools/gen_game.sh` and run `npm run game:gen` (`gd2ts.py --extra scripts/game/x.gd,...`). Inner classes are split into their own files; the generator lists parse failures (`SKIPPED`) and per-class errors.
2. **Fix by the tool, not the output.** An error names the construct: add a runtime shim in `next/src/gd/runtime.ts`, a builtin in `gd2ts.py`, or list widget/IO functions in `SKIP_FUNCS` (file reads and writes, `Control` builders, icons). Never leave file IO or drawing in a ported class. What the logic reaches outside itself for goes in `next/src/game/externals.ts` (`G.setExternal`).
3. **Watch the int/float trap.** The generator tracks types to tell `int / int` (truncates) from float division; a float that holds a whole number is only safe when its type is known (`float`, `Vector2.x`). A golden mismatch off by one is usually this.
4. **Golden.** A Godot script in `tools/golden/trace_<name>.gd` writes seeded ops or calls and their results with `GoldenCodec` (`tools/golden/record.sh <name>` makes `next/test/golden/<name>.json.gz`); a test in `next/test/game/` replays them with `setup()` and compares (`plain`, `sorted`, `summaryDiff` in `test/game/setup.ts`). Existing ones: `trace_sheet` (CharacterSheet, AccountStore), `trace_vault`, `trace_gear` (700 static calls on a pool), `trace_quests`, `trace_survivor`, `trace_courtyard`. The wall clock (`saved_at`) and Godot's `Resource` sub-paths (`file::Sub_1`) are ignored.
5. **Run.** `npm run data` (Godot 4.7.1, `godot --headless --import` first), then `npx vitest run test/game` and `npx tsc --noEmit -p .` in `next/`. Merge to `main`; never move `live`.

Update this skill when the generator or the golden pattern changes.

**Runtime traps found by the online tests (2026-12-05).** A generated class that works in a golden can still break once two real clients talk: check `String.$split` keeps Godot's `maxsplit` (the WebRTC signal relay `w|id|o|...` broke without it), that every `G.ext('X')` the net classes call is installed (`Marshalls` base64 and utf8 are in `next/src/online/client.ts`), and that dictionaries are `$duplicate()`d, not `.duplicate()`d. Test netcode with `next/test/online/` (two clients, in-process `Gateway`) and, for WebRTC, `npx tsx next/tools/online_browser.ts` from `next/`.

More from the online results work (2026-12-06): a running game calls `link.release_listeners()` and takes the link's signals, so the room's own `ended` hook goes silent during a run: ask `OnlineRoom.lost()` (the link's `_over` flag) instead. `var_to_bytes` is tagged JSON: any new value type a game puts in its notes (64-bit seeds were BigInt) needs a tag in `src/gd/runtime.ts` `varEnc`/`varDec`, or the owner's card or note sync throws only when a level-up happens. Run `MODE=survivors|world|siege|duel|dungeon npx tsx tools/online_ui.ts` (add `CARDS=1` or `DROP=1`) to see an online run end, pay and reconnect in two browsers.
