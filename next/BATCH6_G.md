# Batch 6, round 2, bundle G: shell, saves, the built game, touch, Online, server

Played against the built site (`tools/build_site.mjs` steps, atlas packs, served on its own port), the dev server, a local Node game server and two to three Chromium pages (a guest at 844x390 touch). Tests: `test/client/batch6_g.test.ts`, `server/test/batch6_g.test.ts`.

## Fixed

1. The "Your device and your account differ" card (a second device, or a new browser on a signed-in account) threw "get_datetime_string_from_unix_time is not a function" and never showed: the line "saved 2026-12-10 20:20 UTC" under each copy needs that Godot call. `src/gd/runtime.ts` (hand-written runtime, outside this bundle).
2. In an Online party, a friend whose Skill had a picked tree node broke the party's game the moment the Skill was used (the owner's session names an upgraded Skill with `var_to_str` / `str_to_var`, which did not exist). `src/gd/runtime.ts`.
3. A party run started from the Kingdom's courtyard was drawn a whole screen below the window: the courtyard's picture is hidden but still in the page, and the run's canvas came after it. The run showed black with only the courtyard's quest note, tip and minimap over it. The run's canvas is fixed to the window, and the courtyard's fixed notes, minimap, guide arrow and touch layer are put out of sight while a run is on. `src/online/run_view.ts`, `src/client/kingdom_main.ts`.
4. After any Online run the courtyard picture stayed black (the labels came back, the courtyard did not): closing the run's picture emptied Pixi's global pools, which the courtyard still draws with. `src/online/run_view.ts`.
5. A server restart or lost connection during a party run left "Connection lost. Trying to get back into the Kingdom." on screen for ever: the room was only entered again once the run's view had gone, and nothing made it go. The courtyard room is re-entered at once and the run leaves by itself. `src/modes/courtyard_room.ts`.
6. A player whose phone froze for a few seconds while the floor was built (art decoded, shaders compiled; it happened on a slow machine every second run) was dropped from the party by the server after 4 seconds of silence and lost the run. For 30 seconds after a descent starts (or one joins) the allowed silence is 15 seconds; later it is 4 as before. `server/src/rooms/worldHost.ts`.
7. Pressing Interact (A) on an Online result card left the run and then threw two errors (the loop drew on the picture it had just taken down). `src/online/run_view.ts`.
8. A character with one unreadable field in the browser save (a list that is a number, a half-written or hand-edited save) made the whole fighter unreadable: the courtyard then started a new Hero in its slot and the old fighter was gone. The field is left out and everything else is kept; the same for the account chest (gold and gear kept when one list is broken). A level outside 1 to 30 or a missing name ("null") is made sane. `src/client/local_save.ts`.
9. When the browser would not take the save (storage full, or a private window that blocks it) the game said nothing and the progress was lost at the next page. A bar now says so once. `src/client/roster.ts`.
10. On a phone a second finger on a held button (the Unique held for Block, a held Unique) let the button go when the first finger lifted. A button is held until every finger is off it; the fingers are forgotten when the page is sent to the background or loses focus so a lost "finger up" can never keep a guard raised. `src/client/input.ts`.
11. Offline, a page asked for under an address not seen before (a door's `?from=kingdom`, a lesson's link, `?mode=duel`) failed with the browser's error page although the page was cached under its plain name. `public/sw.js`.
12. The Keys page listed "Orders", the key of the parked Battles. `src/client/keymap.ts`.

## Checked and fine

The built site: every page of a fresh profile and of a saved family with no console error, no 404 and no missing pack (atlas pictures drawn right in the dungeon, Open World and Survive pages); a second visit and offline play of every page from the cache; roster saves of before (a v1 save, old quest ids, a Unique pick and Skill nodes that no longer exist, an unknown class and unknown gear, huge numbers, trade flags), a corrupt roster text, a null roster, a roster whose slots are not a list, a private window, a full storage: every page loads and keeps the fighter. A two-player dungeon run played to the chest and the pay (both machines pay the same XP and gold, the Friends quest counts once), a party Survive run to its win card and pay, the owner closing the tab on the result card and mid-run (the guest carries on as host), a guest by friend link, 182 stop menus opened in the room in three minutes with no error and no lost link, a server restart with both in the courtyard (both back at once), the touch guest at 844x390 (skill buttons sit on their icons).

## For others

- `src/game/owner_session.ts` and `src/game/vault_merge.ts` (generated) call `G.var_to_str`, `G.str_to_var` and `G.Time.get_datetime_string_from_unix_time`; they are now in `src/gd/runtime.ts`. If the runtime is ever regenerated or replaced, keep them (the golden traces never reach them).
- A party's story quest "v_win" paid one of two players who won the same Survive run (Bob got 1000 gold, Ann none, both had the same flag): `src/modes/quest*.ts` (quest check runs on the page's own tick; not chased).
- The run's guests get their Survive card hand only from the owner's `waiting` count; a forced hand for a second seat did not deal (checked by hand-setting `run.waiting`, so possibly my test, not a defect).
- First visit offline: the page loaded before the service worker took control (its own scripts) is not in the cache, so closing the network right after the very first visit leaves holes until a second visit. A fix needs the page to tell the worker what it loaded (`public/sw.js` plus `src/client/boot.ts`); not done.
- `GlobalResourceRegistry.release()` of Pixi 8.23 destroys pooled batches still used by another Application: any future code that destroys a second Pixi app on a page that keeps one must not pass `true` to `destroy`.

## Not checked

Two pads at once and a pad whose mapping changes mid-run (read only: `pads.ts` sums every standard pad, as the comment says "first wins"); the guest's Survive card pick on touch (a forced hand did not reach the second seat); the update path from an older service-worker cache with a tab left open (lazy chunks of the old build are gone from the server); a save written to the server while a room runs; two guests with the same name; Postgres store.
