# Batch 3, bundle E, round 3

1. The courtyard's room retried a refused entry for ever ("You are not in that Kingdom", "Sign in again", or another window / removal hanging up). It now stops and says why in a toast. (src/modes/courtyard_room.ts)
2. A saved roster that could not be read was replaced by the next save with nothing kept. The unreadable text is now kept once under `kf.next.save.v2.broken`. (src/client/roster.ts)
3. A send that found the server ahead replaced the whole local copy and lost a character made on this device since its last sync. It now merges like a first meeting (local-only characters stay, conflicts ask the player). (src/online/vault_sync.ts)
4. "Press again" for the great clock stayed armed after the focus moved away. It now disarms when focus leaves or after 3 s. (src/modes/timeline_page.ts)
5. A god's arena showed no boss bar at the start (the god stood 1700 px away). In an arena the bar always shows; open fields keep the old reach. (src/modes/mode_kit.ts, src/modes/world_mode.ts)
6. A pad whose mapping is not "standard" (or a disconnected pad left in the list) was read as a standard one, firing wrong buttons. The first standard pad is read; others only when none is standard. Same in menus, cards, the result card and the title. (src/client/pads.ts new, input.ts, ui/nav.ts, card_overlay.ts, result_overlay.ts, launcher.ts)
7. An empty Skill slot (fewer than three Specials) showed a framed slot with a key letter. It shows no letter and is dim. (src/view/snapshot.ts, src/client/hud.ts)
8. The pause menu opened with the Start button showed keyboard hints ("Enter Choose, Esc Resume") until a second pad press. The first pad press with no menu open now sets the pad hints. (src/ui/nav.ts)

## For others
None.

## Not checked
Two real browser pages against a local server (sign up, friend link, run with one closing, server restart) and the Open World map and chest card on a pad were not played: time. A mocked pad was run through the title, Survivor cards, pause, tutorial and the courtyard buttons with no errors beyond item 8.
