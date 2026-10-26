# To do

Everything that is designed or wanted but **not built yet**, in one place, so it can be tracked and picked up later. Started 2026-10-25 (the user: "add all your not build yet to a To do list ... I want to start tracking things that can be done later"). The design docs say how each thing should work; this list says what is still missing, **and what each entry is waiting for**.

**Who keeps it**: every thread that closes runs the **todo-on-close** skill (`.claude/skills/todo-on-close/`): it adds what it left unbuilt, ticks what it built, and re-checks every entry's *Waiting for*. The coordinator runs **todo-ready** (`.claude/skills/todo-ready/`) whenever the user asks what can be done: it lists what is ready, starts it, and asks the user about entries that need a decision. For ideas beyond the list, it runs **next-steps** (`.claude/skills/next-steps/`), which surveys the whole project and suggests what to work on next.

## How an entry reads

```
- [ ] **Title**: what is missing, in a sentence or two. (added 2026-10-25, gems thread; design: [link](design/x.md))
  **Status:** ready · **Size:** M · **Waiting for:** nothing
  **Ask:** only on `ask` entries: the question for the user, with the recommended answer.
```

| Status | Meaning | Waiting for |
|---|---|---|
| `ready` | Nothing is missing: it can be built now. | `nothing` |
| `blocked` | It needs another entry (or an unbuilt system) first. | That entry's **exact title**, so it can be found. |
| `ask` | The design lacks a decision only the user can make. | `the user's answer` (the question is in **Ask**). |
| `on request` | Done only when the user asks (balance passes, tuning). | `the user asking` (and play time, if said). |

**Size**: S (a small change in one system), M (a feature, one PR), L (several PRs or a new system). When something this entry waited for is built, change its status in the same PR. Ideas with no decision behind them belong in [decisions.md](decisions.md) under "Later", not here.

## Server-hosted Kingdoms (see [design/server.md](design/server.md))
- [x] **Phases 0, 1 and 2** (built 2026-10-25): the load check, the Online rooms on the server, email and password accounts made with access invites, Kingdoms with admins, players and their own invite codes, recovery by key or mailed code, the Online page.
- [x] **Sign-in merge with a conflict page** (built 2026-10-25): the device's characters and chest are brought together with the account's, a conflict is chosen by the player.
- [ ] **Merge two chests piece by piece**: the conflict page picks a whole chest (device or account); combining the pieces, gems and gold of both is not built. (added 2026-10-25, accounts thread; design: [design/server.md](design/server.md))
  **Status:** on request · **Size:** M · **Waiting for:** the user asking
- [ ] **Going live**: the server is deployed and the game uses it by default (2026-10-25); left for Ricardo: open the bootstrap access link in the Fly logs to make the owner account (and save the recovery key), then make access links for friends; optionally a Brevo account for the mailed reset code (`fly secrets set BREVO_API_KEY=... MAIL_FROM=...`). (added 2026-10-25)
  **Status:** blocked · **Size:** S · **Waiting for:** the user's Fly setup (and Brevo, for mail)
- [ ] **Second machine and failover**: the Fly machine is on the trial plan, which stops it every 5 minutes (found 2026-10-25: "Trial machine stopping", SIGINT, back in about 20 s, every room dropped). Once Ricardo adds a card, run two machines behind the proxy (or one plus a warm standby) so a restart or deploy doesn't drop the rooms; rooms live in one process, so this needs the Kingdom's room to move to the other machine (and the volume `kf_data` is per machine, so accounts need the shared store the server doc plans). Checkpointing runs belongs to the "continue dungeon after disconnect" work. (added 2026-10-25, server crash thread; design: [design/server.md](design/server.md))
  **Status:** blocked · **Size:** L · **Waiting for:** the user adding a card on Fly (https://fly.io/trial), then deciding if one machine is enough
- [ ] **Keep rooms and dungeon runs across a server restart**: a restart (Fly trial stop, deploy) drops every room and run; saves are already written the moment they change, but a descent in progress is lost. Checkpoint a run's state (the referee's copy) to the volume and let the party re-enter it, with the "continue dungeon after disconnect" work. Godot gets no close request on SIGINT/SIGTERM (checked 2026-10-25), so checkpoints must be periodic, not on shutdown. (added 2026-10-25, server crash thread; design: [design/dungeons.md](design/dungeons.md))
  **Status:** ready · **Size:** L · **Waiting for:** nothing (coordinate with the "continue dungeon after disconnect" thread)
- [ ] **Require a confirmed email**: email confirmation is built and released (2026-10-25, link mailed on registering) but it only records the state; nothing needs it. (added 2026-10-25, server progression; design: [design/server.md](design/server.md))
  **Status:** ask · **Size:** S · **Waiting for:** the user's answer
  **Ask:** should anything need a confirmed email, such as making Kingdom invites or being paid XP and loot? Recommended: no for now; add it only if fake accounts become a problem.
- [ ] **Courtyard sim: fighters from the vault**: the server's courtyard sim (built and released 2026-10-25) builds each player's fighter from the character they declared; it should use the vault's character. (added 2026-10-25, server progression; design: [design/server.md](design/server.md))
  **Status:** ready · **Size:** M · **Waiting for:** nothing
- [ ] **Try the courtyard sim in real browsers**: it was released without a browser test; watch for snap-backs while walking, at doors, and on the training pen's edge, and loosen `DRIFT_UNITS` or the ease step if honest players get corrected. (added 2026-10-25, server progression)
  **Status:** blocked · **Size:** S · **Waiting for:** the user playing with friends and reporting snap-backs
- [ ] **Close the slow grind and the unchecked saves** (2026-10-25: descents are trusted for now, `DungeonReferee.trusting`, so even XP and gold are unchecked until Ricardo wants anti-cheat back): the vault allowance (released 2026-10-25) limits XP and gold, but Skills, gear and chest pieces are unchecked and a slow grind within the refill rate is still possible; closing it needs solo dungeons run by the server (the referee follows co-op descents only). Backups and regions are not needed for now, Ricardo. (added 2026-10-25, server progression; design: [design/server.md](design/server.md))
  **Status:** ready · **Size:** L · **Waiting for:** nothing

- [x] The **web build's Pages deploy step fails** on `live` (runs 308 and 313: build and export pass, the `deploy` job fails in 2 seconds), so the web game may not be updating. Check the repository's Pages source (GitHub Actions) and the `github-pages` environment rules. (added 2026-10-25, easier soldiers thread) Fixed 2026-10-25: the environment only accepts main, so a push to `live` now runs `release-web.yml`, which dispatches the deploy on main for that commit.
  **Status:** ready · **Size:** S · **Waiting for:** nothing (needs a look at the repository settings and the failed job's log)
## Progression and the Trainer (see [design/progression.md](design/progression.md#the-trainer-built-2026-10-25))
- [x] **The Trainer** (built 2026-10-25): an NPC at his own rack in the courtyard where levels are picked (stat points, Skill offers) and **Reset points** respends every stat point for free; Skills are never reset. See [design/progression.md](design/progression.md#the-trainer-built-2026-10-25).
- [ ] **A gold price for Reset points**: reset is free for now (_Proposed_); a cost in gold (e.g. per level picked) can be added, with the number in data (a `StatRules` or `data/loot_config.tres` knob) and the gold taken from the account chest like the Gemsmith's prices. (added 2026-10-25, Trainer thread; design: [progression.md](design/progression.md#the-trainer-built-2026-10-25))
  **Status:** ask · **Size:** S · **Waiting for:** the user's answer
  **Ask:** Should resetting stat points cost gold? Recommended: keep it free while the game is in testing, and add a small price later if respeccing feels too cheap.
- [x] **The Trainer in the Online courtyard** (built 2026-10-25, play-readiness audit): in a Kingdom's room the Trainer takes the player to the Characters screen's Trainer page and the lobby puts them back in the room (`OnlineMode.rejoin`, `CharactersScreen.trainer_back`); the PeerJS rooms still point to Kingdom.

## Dungeons and missions (see [design/dungeons.md](design/dungeons.md))
- [x] **Playing a dungeon, solo** (built 2026-10-25): the Dungeon door, the gate hall, the Gatekeeper (dungeon level, monster level, the staging area), a run with sleeping monsters, locked rooms, ambushes, spikes, mini-boss drops, and the end. See [design/dungeons.md](design/dungeons.md#playing-a-dungeon-built-2026-10-25-solo).
- [x] **Playing a dungeon, the rest** (built 2026-10-25): kills' XP, the end chest (Use by it: loot to the account chest, its XP to the character, the nearly-full warning, the reveal) and the Level up pages (`CharacterSheet.picked_level`; since 2026-10-25 at the Trainer, no longer opened by the run or a Kingdom slot button). Not the Arena door: see **The Arena** below. See [design/dungeons.md](design/dungeons.md#playing-a-dungeon-built-2026-10-25-solo).
- [x] **The Arena, first version** (built 2026-10-25, the recommended option while the user's answer is pending): a duel pit against an AI rival, a win gives Fighter-rank XP. See [design/experience.md](design/experience.md#the-arena-built-2026-10-25).
- [ ] **The Arena, what it could be**: the duel pit is built (`arena.gd`) but its door is closed again, "coming soon" (the user's answer on the decision card, 2026-10-25). Open: what the Arena should be (duel pit, survival waves, ...), and if the pit returns: no loot, no limit on duels (it can be farmed; a daily cap on Arena XP is the recommended fix), no co-op or Online, no rival ranks or ladder. Lift the door by returning "" from `Courtyard.arena_blocked()`. (added 2026-10-25, playing a dungeon thread)
  **Status:** on request · **Size:** M · **Waiting for:** the user choosing what the Arena is
- [ ] **Difficulty modes in a dungeon**: the Gatekeeper's menu now has a Difficulty row (built 2026-10-25, `DungeonRun.mode`, `OPEN_MODES`) with only Easy open; Medium (x150%, loses items on death) and Hardcore (x200%, permadeath) are shown closed ("soon"). Designed in [design/experience.md](design/experience.md) and [design/loot-drops.md](design/loot-drops.md). The user: Easy only for now. (added 2026-10-25, playing a dungeon thread)
  **Status:** on request · **Size:** M · **Waiting for:** the user asking for Medium or Hardcore (open a mode by adding it to `DungeonRun.OPEN_MODES`; Hardcore's permadeath deleting the character is the recommended rule)
- [x] **Projectiles pull levers** (built 2026-10-25): a player's projectile that reaches a lever pulls it (`DungeonRunner._projectile_reaches`), and a gate that opens more than 700 px away says so and plays a soft chime (`gate_chime`).
- [x] **Dungeon set dressing** (built 2026-10-25): wall art, floor decals, torches, rugs per theme, see [design/dungeons.md](design/dungeons.md#set-dressing-built-2026-10-25).
- [ ] **Dressing for the other themes and rooms**: the caves, flooded ruins and frozen keep each need a dressing set when they are built (add it in `tools/gen_dungeon_looks.py`, the create-dungeon skill says so). Not built: light that reveals fog of war, animated props that react to fights (torches knocked by Skills), standing props that block movement (they would need sim walls), the gate hall's and the courtyard's own dressing. Density and colors are Proposed: **Status:** on request · **Size:** S · **Waiting for:** Ricardo's eye after playing (tweak `every` and colors in the generator), or a new theme (added 2026-10-25, dungeon dressing thread)
- [x] **Co-op descents** (built 2026-10-25, rollback through the room's host): the Online gate hall's party goes down together, up to 4, one game for all (`DungeonGame`, `PartySession`, `OnlineDescent`). See [design/online.md](design/online.md#co-op-descents-built-2026-10-25).
- [ ] **Tombstone numbers and sounds** (built 2026-10-25): the tombstone's 5 hits, 30% Health on revive and 2 s of grace (`SimConfig`) are Proposed and need a play test; the tombstone reuses the bones' sounds and has no sound of its own; a revived player of a party that left (a gone player's tombstone) just stands idle. (added 2026-10-25, tombstone thread; design: [design/dungeons.md](design/dungeons.md)) 
  **Status:** on request · **Size:** S · **Waiting for:** the user asking
- [x] **One live dungeon per Kingdom** (built 2026-10-25, Ricardo's rule: a single running dungeon slot, finished when everyone opens their chest or closed at the Gatekeeper, which pays unopened chests to the right Armories; design: [design/dungeons.md](design/dungeons.md)). Loose ends: (1) a player who re-enters a won dungeon after the last checkpoint sees their chest unopened in their game when the server already paid it (the server answers nothing; harmless); (2) a dungeon with nobody left in the Kingdom who can close it stays until someone Enters (members only may close); (3) not tried in two real browsers. Needs a server release. Status: on request.
- [ ] **Continue dungeons, loose ends** (added 2026-10-25, continue dungeons thread; built: [design/dungeons.md](design/dungeons.md)): (1) ~~a cleared dungeon whose party was disconnected before breaking the end chest is not kept~~ (built 2026-10-25: the server opens the chest for a player who leaves a cleared dungeon, so it is paid instead, and a won dungeon stays live for the members' chests, see "One live dungeon per Kingdom"); (2) solo runs in Kingdom mode can't be continued (the lag thread owns that sim; save to `user://`); (3) returning players come back with full Health and Mana, not as they were; (4) the checkpoint is 15 s old at most, a graceful save on SIGINT would close that (the crash thread's); (5) not tried in two real browsers. Status: on request.
- [ ] **Solo dungeon chest after closing the game** (added 2026-10-25, unopened-chest thread; built: leaving a cleared dungeon opens the chest first, and the server opens it for an Online player who is cut off): a solo run (Kingdom mode, no server) that is closed by killing the tab or app right after a clear still loses the chest, because only the scene can open it. Fix: pay the chest as soon as the dungeon is cleared (reveal on next entry) or keep a "chest waiting" flag in `user://` and offer it at the Gatekeeper. Status: ready · Size: S · Waiting for: nothing
- [ ] **Release the server for the chest and Armory changes** (added 2026-10-25): the disconnect chest payout and the unlimited Armory take effect online only after Ricardo says "release the server". Status: ask · Size: S · Waiting for: Ricardo's go-ahead
- [ ] **Co-op descents, loose ends**: (built 2026-10-25: a player silent for 4 seconds is dropped from a descent, `WorldLink.DESCENT_TIMEOUT_TICKS`; sounds and messages of frames a rollback plays again are handed on, `PartySession.late_events`.) Left: (1) the delay, prediction limit and save interval (`OnlineDescent.INPUT_DELAY`, `MAX_PREDICT`, `SAVE_EVERY`) were chosen from measurements in the headless build and need a real-browser play test with 3 or 4 players; (2) ~~a player can't join a run in progress or come back to it~~ built 2026-10-25, see [design/online.md](design/online.md#co-op-descents-built-2026-10-25): the play test should also try joining and rejoining with real browsers. (added 2026-10-25, co-op descents thread; design: [design/online.md](design/online.md#co-op-descents-built-2026-10-25))
  **Status:** on request · **Size:** M · **Waiting for:** the user's play test with friends
- [x] **Dungeon door follow-ups** (built 2026-10-25): the minimap, the Gatekeeper's lines, a dungeon track of music for the Crypt and the Graveyard (`crypt`, `graveyard`), the "In the staging area: N of 4" count over the hall, and gold paid per player in a party (every player's game banks the whole pool when the dungeon is cleared, as decided in [design/loot-drops.md](design/loot-drops.md)).
- [ ] **The other themes** (caves, flooded ruins, frozen keep): each needs its own race. (added 2026-10-25)
  **Status:** blocked · **Size:** L · **Waiting for:** More races
- [x] **The goblin bosses** (built 2026-10-25: Warlord, Hexmaster and Bomb King, see [design/bosses.md](design/bosses.md)).
- [x] **The Graveyard's bosses** (built 2026-10-25: the Bone King, the Lich and the Grave Knight, see [design/bosses.md](design/bosses.md)).
- [ ] **The final boss's reward** (the boss now guards every level 4 chest room, 2026-10-25; the end chest already gets the jewel bonus; still open: a boss-only drop such as a Legendary). (added 2026-10-25)
  **Status:** on request · **Size:** M · **Waiting for:** the user asking (decided 2026-10-25: no per-boss loot for now; the end chest is playable, the boss adds a jewel roll; recommended when it returns: an extra Rare piece in the boss room's chest)
- [ ] **Boss follow-ups**: a bomb that can be hit back, a boss-dressing mode in `tools/art_shots.gd`, and tuning the six bosses after play. (added 2026-10-25, goblin bosses thread)
  **Status:** on request · **Size:** M · **Waiting for:** the user's play-test
- [x] **Floor traps' damage and a daily seed** (built 2026-10-25): spikes already hurt 12% of Health (`trap_damage_percent`, built with the dungeon door, so nothing to add); the Gatekeeper has a **Today's seed** toggle (`DungeonRun.daily_seed`, the same dungeon for everyone that UTC day).

## Loot and chests (see [design/loot-drops.md](design/loot-drops.md))
- [x] **Remove the Gemsmith's test chest** (built 2026-10-25): the Chest tab only takes and stores pieces now; the tests roll chests with `ChestRoller` into the account chest.
- [x] **Potions and coins in a playable dungeon** (built 2026-10-25): the sim drops and picks them up, a dungeon fills a mini-boss's `drop_coins`, `coin_value` and `drop_potions` from its map spawn's `drop` (`DungeonRunner.monster_stats`), and in a co-op descent the first player who needs a potion takes it while every player's game banks the whole coin pool. (design: [loot-drops.md](design/loot-drops.md))
- [ ] **Tune the potion and coin numbers**: the chance by unit type, the Health and Mana split and amounts, the despawn time, the floor limit and the coin value, in `data/loot_config.tres`, `UnitData.potion_drop_percent` and the dungeon theme. Try them with the Training Room's **Dummy drops**. (added 2026-10-25, drops thread; design: [loot-drops.md](design/loot-drops.md))
  **Status:** on request · **Size:** S · **Waiting for:** the user asking, after play time
- [x] **The Kingdom Bank** (built 2026-10-25: 200 pieces, east of the Celestial Jeweler's counter; friends taking from it online moved to the entry below): a relatively big chest in the courtyard where players throw most of the things they don't want, shared between characters and friends (decided 2026-10-25, Ricardo: "a relatively big chest that we throw most of the things we don't want"). Still to settle in the building thread: its size (recommended 200 pieces; the account chest holds 60) and whether friends can take from it in the Online courtyard (recommended yes). (added 2026-10-25; design: [loot-drops.md](design/loot-drops.md#storage))
  **Status:** ready · **Size:** M · **Waiting for:** nothing
- [x] **Friends taking from the Kingdom Bank online** (built 2026-10-25, Ricardo: "a kingdom bank that is shared by the kingdom"): in a Kingdom on the game server the bank is the Kingdom's, kept by the server (`ServerState.bank`, ops `bank_get` / `bank_put` / `bank_take`, document `bank_<code>`); pieces only (Ricardo chose no gold). Still open below.
- [ ] **Kingdom Bank leftovers** (added 2026-10-25): (1) built 2026-10-25: a deleted Kingdom hands its bank's pieces to the owner's Armory, even past its limit (Ricardo: "wait if a kingdom is deleted the items are lost"); (2) a member who leaves keeps nothing from it, fine, but admin-only withdraw or a log of who took what is not built (on request); (3) shared gold is not built, Ricardo chose pieces only; (4) Chests in co-op descents need the Online descent's chest on the server (done for the end chest, see the referee). Status: ask / on request.
  **Status:** blocked · **Size:** M · **Waiting for:** Phases 3 to 6
- [ ] **Release the server for the Armory and the bigger courtyard**: the vault migration (`AccountVault.tuck_spares`), the spot id `armory` and the new layout are server-side; web and server must go out together. Done only when Ricardo says "release the server". (added 2026-10-25, Armory thread)
  **Status:** on request · **Size:** S · **Waiting for:** the user saying so
- [ ] **Real-browser check of the bigger Online courtyard**: walk, duel and take the gate hall in two tabs against the server, looking for snap-backs now that the castle is 3140 x 1240 and the camera scrolls vertically (the headless tests pass). (added 2026-10-25, Armory thread)
  **Status:** ready · **Size:** S · **Waiting for:** nothing
- [x] **Equal plain pieces in the Armory** (built 2026-10-25): a plain piece the character wears and an equal one in the Armory are now two copies (`AccountChest.spares` counts worn slots against owned copies, `replace_item` changes one copy).
- [ ] **What gold buys** beyond Prime, Enchant and Salvage: crafting, upgrading gear, a blacksmith that crafts gear already seen. (added 2026-10-25)
  **Status:** ask · **Size:** L · **Waiting for:** the user's answer
  **Ask:** "a deep system, not designed" ([design/loot-drops.md](design/loot-drops.md)): does the blacksmith craft any gear seen (all tiers, which rarity)? What does it cost? Recommended: tier 1 and 2 only, Normal rarity, priced from the Prime and Enchant prices.
- [x] **The Armory has no limit** (built 2026-10-25, Ricardo: "remove the limits of the armory"): `ChestConfig.armory_capacity` 0 = unlimited; the end chest never sells a piece. The Kingdom Bank keeps its 200.
  **Status:** on request · **Size:** S · **Waiting for:** the user asking
- [ ] **Tune the chest numbers**: the tier, rarity and jewel odds per dungeon level, the Chaos jewel pace (about 5 runs a jewel at level 3, 2.5 at level 4, and a +12 try needs 3), the 150-piece Armory and the overflow prices, all in `data/loot/chest_config.tres`; and the gear level steps (extra jewels Power +2%, Chance +5%, Chaos +10%, the 75% cap) in `data/loot/jewel_table.tres`. Needs play time. (added 2026-10-25, gear drops thread; design: [loot-drops.md](design/loot-drops.md))
  **Status:** on request · **Size:** S · **Waiting for:** the user asking, after play time
- [ ] **Unique items** from Champions and Elites (see "Later" in [decisions.md](decisions.md)). (added 2026-10-25)
  **Status:** ask · **Size:** L · **Waiting for:** the user's answer
  **Ask:** what is a unique item: a named piece with a fixed gem set, or a special effect? Recommended: wait until dungeons are played; Legendaries may cover it.

## Itemization (see [design/equipment-and-loot.md](design/equipment-and-loot.md))
- [x] **Gear levels and jewels** (built 2026-10-25, gear levels thread): +1 to +12 with Jewels of Power, Chance and Chaos at the Celestial Jeweler (his own NPC since 2026-10-25), the +5% a level, the +10 lock, the color, shine and glow looks. See [equipment-and-loot.md](design/equipment-and-loot.md#gear-levels-how-theyre-built-2026-10-25).
- [ ] **Legendaries**: their own design and a single gem slot. (added 2026-10-25)
  **Status:** ask · **Size:** L · **Waiting for:** the user's answer
  **Ask:** "their own design" is not written yet: how does a Legendary differ (a fixed effect, a named set, a drop only from bosses)? Recommended: a boss-only drop with one fixed effect that no gem gives.
- [ ] **Enforcing gear and Skill requirements in the sim**: today the gear chest and the level-up offers check them, the sim lets any fighter use anything (open question in [decisions.md](decisions.md)). (added 2026-10-25)
  **Status:** ask · **Size:** M · **Waiting for:** the user's answer
  **Ask:** should Versus and the Training Room refuse a loadout that breaks a requirement? Recommended: no, keep them free for testing; check only when a character is built in Kingdom mode.

## Gems and the Gemsmith (built 2026-10-25, see [design/equipment-and-loot.md](design/equipment-and-loot.md#gems-and-crafting))
- [ ] **The gem numbers and gold prices**: every value and price is a first baseline in `data/gems/gem_table.tres` (`tools/gen_gems.py`). Needs play time, then a tweak pass. (added 2026-10-25)
  **Status:** on request · **Size:** S · **Waiting for:** the user asking, after play time
- [x] **Gem art** (built 2026-10-25, item icons stage 3): a stone and symbol per gem kind in 3 sizes, icons in every Gemsmith menu, sockets on the gear's tiles.
- [x] **Gem sound effects** (built 2026-10-25): `gem_enchant`, `gem_prime`, `gem_salvage` and `gem_combine`, played by the Gemsmith.
- [x] **What the gems add, shown** (built 2026-10-25): the gear chest's info line and the Training Room's Character tab (and a preset's summary) list a total per effect, for the armor and for each weapon set (`GearGems.worn_summary`).
- [x] **The Gemsmith in Online mode** (built 2026-10-25, play-readiness audit, the recommended answer): the Gemsmith, the Celestial Jeweler and the Kingdom Bank open over the Online courtyard without pausing the room, on the player's own account (the vault when signed in); the others see the result.
- [x] **Gemsmith polish** (built 2026-10-25): a worn piece can be stored (it is taken off first), and long piece lists get Sort (default, tier, rarity, gear level, name) and Show (all, weapons, armor, worn) buttons.
- [ ] **More gems** (ideas not taken): Add Super gauge gained when hit, thorns, Add Barrier, Increase Barrier refill, a gem per damage type. (added 2026-10-25; changed 2026-10-25: Bulwark now Increases a piece's Barrier too, so Arcane armor already has a gem that works on it; what is left is a flat Add Barrier and the refill)
  **Status:** ask · **Size:** M · **Waiting for:** the user's answer
  **Ask:** which of these, if any, do you want? Recommended: Increase Barrier refill only (Bulwark already Increases the Barrier itself, so Add Barrier would mostly repeat it).

## Races and enemies (see [design/races.md](design/races.md))
- [ ] **Fighters** of a race (data hook only; the Bosses are built, see design/bosses.md). (added 2026-10-25)
  **Status:** ask · **Size:** L · **Waiting for:** the user's answer
  **Ask:** what is a Fighter (normal gear and Skills, the unit type between an Elite and a player?) in numbers and rules? Recommended: a Fighter is built from a character sheet at a level.
- [x] **The Skeletons** (built 2026-10-25): stat chart, bone body, the Rattling Bones passive (a pile of bones that gets up after 5 seconds unless a hit breaks it), soldier weapons, voice. See [design/races.md](design/races.md#skeletons).
- [ ] **More races**: one for each remaining theme (caves, flooded ruins, frozen keep), each with its look, stat chart (the budget tool checks it), passive, voice and soldier weapons. (added 2026-10-25, Skeleton thread; design: [design/races.md](design/races.md))
  **Status:** ask · **Size:** L · **Waiting for:** the user's answer
  **Ask:** which race for which theme? Recommended: Trolls for the caves (big, slow, regenerate), Drowned for the flooded ruins (fast in water, bleed less), Frost Giants for the frozen keep (huge, slow, Slow on hit), one per thread.
- [x] **The Graveyard** (built 2026-10-25): a dungeon theme patrolled by the skeletons, with its own look. See [design/dungeons.md](design/dungeons.md#the-graveyard-built-2026-10-25).
- [x] **Glossary: races, unit types and passives** (built 2026-10-25): a Races and unit types section read from `data/races/` and `data/units/`.
- [ ] **Skeleton and Graveyard numbers**: the Graveyard reuses the Crypt's level rules and room weights (fewer rest rooms) untouched; and the stat chart, 5 seconds, half Health on rising and a pile that rises again every time are first guesses. (added 2026-10-25, Skeleton thread)
  **Status:** on request · **Size:** S · **Waiting for:** the user asking
- [ ] **Civilians** (blacksmiths, farmers, medics) and **soldier weapons for the humans**. (added 2026-10-25)
  **Status:** blocked · **Size:** M · **Waiting for:** The other themes
- [x] **Enemy arrows and friendly fire** (built 2026-10-25): soldiers' arrows pass through the soldiers on their team. A projectile already skipped teammates through `CombatSim.hostile` (`FighterStats.team`, set by the dungeon runner); `test_dungeon_run` now checks it with a Grunt archer, a Grunt in front and a player behind. See [design/races.md](design/races.md#soldier-gear).
- [ ] **Bring back archers**: Scrap Bow and Bone Bow Grunts are off in dungeons since 2026-10-25 (Ricardo: "archers ended up being a problem"; what went wrong: with many archers, arrows kept coming at him all the time and he was stun locked). Ideas when they return: let enemy arrows hurt their own team (today they pass through teammates, decided 2026-10-25), fewer archers per pack, a shared cooldown between archers, or hitstun immunity after a projectile hit. To return: set `spawns_in_dungeons = true` on both bows (`data/weapons/scrap_bow`, `bone_bow`), then fix the problem first, and keep archers to about 1 in 3 or 4 of a pack (a rule for the spawner's rank and weapon weights). Status: **ask**. **Ask**: how should arrows be fixed? Recommend: let arrows hurt enemy soldiers (undoing the pass-through rule) plus about 1 archer in 4 per pack. (added 2026-10-25; design: [design/races.md](design/races.md#soldier-gear))
  **Status:** ask · **Size:** S · **Waiting for:** the user's answer
- [ ] **Soldier weapons for the other races** and a second goblin look (soldier gear exists for the goblins only; human soldiers keep the dummy's invisible weapon). (added 2026-10-25, soldier gear thread)
  **Status:** blocked · **Size:** M · **Waiting for:** More races
- [ ] **Stun**, the last crowd control status (see the status effects in [design/combat.md](design/combat.md)). (added 2026-10-25)
  **Status:** ask · **Size:** M · **Waiting for:** the user's answer
  **Ask:** how long does a stun last, can it be broken by damage, and which Skills apply it? Recommended: a hard stop for a short fixed time (1 second at most), the poise bar breaking applies it, no Skill gives it at first.

## Soft classes (see [design/soft-classes/README.md](design/soft-classes/README.md))
- [ ] **Damage types** as mechanics (resistances and weaknesses, open question in [design/soft-classes/damage-types.md](design/soft-classes/damage-types.md)), the **hybrid weapon families**, and a **carry capacity penalty** (equip weight is only counted and shown). (added 2026-10-25)
  **Status:** ask · **Size:** L · **Waiting for:** the user's answer
  **Ask:** do enemies resist or fear damage types, or are they only the look of a Skill? Does being near the carry limit slow the dodge (souls-like equip load)? Recommended: types stay a look for now; add the equip load slowdown as a number that starts at 0.

## Item icons (see [design/item-icons.md](design/item-icons.md))
- [x] **Item icons, stage 1** (built 2026-10-25): the icon system, every weapon and armor piece, the gear chest's Equipment tab, icons in the Training Room's Character tab.
- [x] **Item icons, stage 2: Skills** (built 2026-10-25): 69 glyphs recolored by damage type, in the gear chest's Skills tab, the level-up offers and learned-Skills panel and the fight HUD's Skill bar.
- [x] **Skill icons in the Training Room's drop-downs** (built 2026-10-25, item icons stage 4).
- [x] **Icons in the Tutorial's cards and the Characters screen's gear pickers** (built 2026-10-25, item icons leftovers): a row of icons on each card (the weapons in hand, the Skills the step's roles use, the statuses it asks for) and an icon on every picker row.
- [x] **Item icons, stage 3: gems, jewels, potions, gold and statuses** (built 2026-10-25): 51 gem icons, the jewels, potions, gold coin and 9 status glyphs, the Gemsmith as tiles, the gold coin and a status chip on the fight HUD.
- [x] **Icons for the floor drops** (built 2026-10-25, item icons leftovers): potions and coins on the floor are the flask and coin icons.
- [x] **Celestial Jeweler: gauge for the odds and shorter text** (built 2026-10-25, item icons leftovers): an odds gauge (`OddsGauge`) with the failure's outcome as a mark, jewel icons with counts and -/+ buttons, one short line each.
- [x] **Item icons, stage 4: archetypes and the rest** (built 2026-10-25): archetype tiles on the creator's page, badges on the Kingdom slots and in the Gatekeeper's party, the main menu emblems, the Glossary's status icons.
- [x] **Gatekeeper: icons for the dungeon and its monsters** (built 2026-10-25, item icons leftovers): a theme emblem and an icon per monster rank (`art/icons/menu/`, `ItemIcons.dungeon_texture` / `rank_texture`).
- [x] **Celestial Jeweler sounds** (built 2026-10-25): `gem_upgrade`, `gem_upgrade_fail` and `gem_destroyed`, played by the Celestial Jeweler.
- [x] **Celestial Jeweler: a tighter panel from +10** (built 2026-10-25): the extra jewels are one row of three (icon, -, +) and the piece header is smaller, so the Upgrade button shows at +10 to +12.
- [ ] **An icon for every new dungeon theme and monster rank**: the Gatekeeper shows an emblem per theme (`art/icons/menu/dungeon_<theme id>.png`) and an icon per rank (`rank_<rank>.png`); `tests/test_item_icons.gd` fails for a theme or rank without one, so each new theme (caves, flooded ruins, frozen keep) needs its emblem in `tools/lowpoly/menu_glyphs.py`. (added 2026-10-25, item icons thread; the themes are in the Dungeons section)
  **Status:** blocked · **Size:** S · **Waiting for:** The other themes

## Menus and controls (see [design/controls.md](design/controls.md#menu-navigation-built-2026-10-25))
- [x] **Menu grid on the last screens** (checked 2026-10-25): the account pages and the Online start page were walked with `tools/menu_audit.gd accounts` / `online` (single columns, a Disable / Make owner pair on one row: all grids). The Versus select and the Tutorial's cards steer themselves (their own focus code), so they are left as they are.
- [ ] **Menu hints footer, the rest of the screens**: the footer (`MenuHints`, built 2026-10-25) is on the main menu pages, the Start menus (courtyard, dungeon, Training Room, Versus) and the Gatekeeper; also on Characters (creator and level-up pages included) and the Tutorial menu; still to add: the shops (gear chest, Gemsmith, Jeweler, Kingdom Bank; left alone while the chest menus are being reworked), Online and the touch layout. (added 2026-10-25, UI thread)
  **Status:** ready · **Size:** M · **Waiting for:** nothing
- [ ] **B steps back, Start closes, in the Gatekeeper's and Helper's menus**: the Armory, Gemsmith, Kingdom Bank and Celestial Jeweler leave only on Start, Esc or Close (B steps back, built 2026-10-25); `dungeon_gate.gd` and `helper.gd` still close on B. Also not built: a Skills-tab layout check at phone size (the star chart sits beside the description) and category folding if the lists grow long. (added 2026-10-25, Armory skill menu thread; design: [design/controls.md](design/controls.md#menu-navigation-built-2026-10-25))
  **Status:** ready · **Size:** S · **Waiting for:** nothing
- [ ] **Audit every menu against the controller-menus skill**: walk each menu with the pad alone (default focus, B one level, Start / Close leaves, hint footer, picker focus return) using `.claude/skills/controller-menus/`; known gaps are the Gatekeeper and Helper (B closes) and the shops' missing hint footers, listed above. (added 2026-10-26, controller menus skill thread)
  **Status:** ready · **Size:** M · **Waiting for:** nothing
- [ ] **Settings and Character pages in the Tutorial and Online Versus menus**: the Tutorial and Online Versus Start menus have Settings (built 2026-10-25, `SettingsOverlay`) but no Character page; the shops' titles (Gemsmith, gear chest) are still 24 px, not the screen title size, left while the chest menus are reworked. (added 2026-10-25, UI thread)
  **Status:** ready · **Size:** S · **Waiting for:** nothing
- [ ] **Layout pass at phone and desktop sizes**: screenshot every screen at landscape and portrait phone sizes and on desktop for clipping, off-centre panels and cramped spacing (done 2026-10-25 on desktop for the Gatekeeper, the Characters slots, the Training menu, the HUD and the main menu; still unchecked: portrait phone size, the creator, Online pages, the shops). (added 2026-10-25, UI thread)
  **Status:** ready · **Size:** M · **Waiting for:** nothing
- [ ] **Check the release line on screen**: the release line (`BuildInfo`, built 2026-10-25) is in the Start menus and the main menu footer, tested headless only; look at it in a screenshot at phone and desktop sizes once a stamped release is live, and decide whether the Info page should show it too. (added 2026-10-25, release time thread)
  **Status:** blocked · **Size:** S · **Waiting for:** the next release (`live` moved to a main that has `tools/stamp_build.sh`)
- [ ] **Damage readout beyond weapons**: the weapon readout (`WeaponReadout`, built 2026-10-26) is in the Armory, Gemsmith, Jeweler and the creator's weapon pickers; still to add: the Training Room's drop-downs (base damage only today), Skills' damage in the Armory's Skills tab and the level-up offers, and the Kingdom Bank's tiles. (added 2026-10-26, weapon damage thread; design: [design/equipment-and-loot.md](design/equipment-and-loot.md#weapon-damage-in-menus-built-2026-10-26))
  **Status:** ready · **Size:** S · **Waiting for:** nothing

## Tutorial (see [design/tutorial.md](design/tutorial.md#three-levels-built-2026-10-25))
- [x] **Split the tutorial into Beginner, Intermediate and Advanced** (built 2026-10-25): level picker with progress in the menu, a closing card per level, Continue, Reset progress, gamepad focus on the cards.
- [x] **The Helper in the courtyard** (built 2026-10-25): an NPC who starts each tutorial level on its own.
- [x] **New player review fixes** (built 2026-10-26): bars and menu intro, timing cues, jargon, weapon swap, Final test note, closing cards pointing to the courtyard, a Send feedback button.
- [ ] **Tutorial feedback inbox on the server**: Send feedback now saves a note on the player's device (`user://tutorial_feedback.txt`) and copies it; a server endpoint that collects the notes (with the account) so the makers see them without a paste. Needs a server release. (added 2026-10-26, tutorial review thread; status: ask)
- [ ] **Tutorial lessons for the newer systems**: Kingdom, the courtyard and the gear chest, the Trainer and level-up, the Gemsmith, the Dungeon (the end chest) and Online. They are not combat, so they need new kinds of goals (walk to a spot, open a menu) beyond the combat steps. (added 2026-10-25, tutorial levels thread; design: [tutorial.md](design/tutorial.md))
  **Status:** ask · **Size:** L · **Waiting for:** the user's answer
  **Ask:** should the tutorial also teach the Kingdom (a fourth "Kingdom" level played in the courtyard)? Recommended: yes, as a short fourth level in the courtyard, after Advanced.

## Art (see [design/art-style.md](design/art-style.md))
- [ ] Family color swaps, ink splashes, blinking. (environment art: floors, walls and chests built 2026-10-25 by the art review, the rest is below; added 2026-10-25; the other defenses on the HUD built 2026-10-25, archetype gear built with the gear tiers)
  **Status:** ask · **Size:** L · **Waiting for:** the user's answer
  **Ask:** which of these first? Recommended: family color swaps, since they make a family read as a family in Versus.
- [ ] **Model the rest of the world** (art review, 2026-10-25): floors, walls and chests are low poly now; still flat shapes in the painters: the buildings' wood and cloth (Armory roof, counters, lectern, fences, well, signs), the doors and gates, torches and banners, the spikes, the set dressing's floor decals and wall art (`DungeonDressing`), the pen and the dueling ground. Model them in `tools/lowpoly/terrain.py` (or a sibling) and draw them with `TerrainArt`. (added 2026-10-25, art review thread; design: [art-style.md](design/art-style.md#the-world-2026-10-25-built))
  **Status:** ready · **Size:** L · **Waiting for:** nothing
- [ ] **Art for the next themes and races** (art review): a new dungeon theme tints the stone textures (colors only, in `tools/gen_dungeon_looks.py`) but wants its own set dressing, an emblem and a race with a body, head, soldier gear and bosses (caves, flooded ruins, frozen keep; see Races and enemies, "More races"). A theme that wants its own stone (moss, ice, sandstone) needs a texture variant. (added 2026-10-25, art review thread; design: [art-style.md](design/art-style.md#the-world-2026-10-25-built))
  **Status:** ask · **Size:** L · **Waiting for:** the user's answer
  **Ask:** which theme and race next? Recommended: the Frozen Keep with a frost race (ice is the damage type with the fewest enemies), so its colors and stone read apart from the Crypt and the Graveyard.
- [ ] **Skill marks on a phone, and the tile's corners** (art review): the stat mark (top right) and the status mark (bottom right) on a Skill's icon were checked on the desktop grid only; check them at the HUD's and the phone's icon size, and drop or enlarge a mark that is unreadable there. (added 2026-10-25, art review thread; design: [item-icons.md](design/item-icons.md))
  **Status:** ready · **Size:** S · **Waiting for:** nothing
- [ ] **HUD polish from the art review** (low): give the "Weapon set 1: ... (switch: Tab / RT + LT)" line a panel like the menu hints footer, show an empty-slot glyph in the Skill bar instead of dashes, and audit that no face, hair or body facing is missing for either sex (the male folder has 23 more files than the female, probably the beards). (added 2026-10-25, art review thread)
  **Status:** ready · **Size:** S · **Waiting for:** nothing
- [ ] **Tier 1 armor looks drab** (art review, low): the starting tier is the dullest art in the game and the first thing a new character shows in the creator. (added 2026-10-25, art review thread; design: [equipment-and-loot.md](design/equipment-and-loot.md))
  **Status:** ask · **Size:** M · **Waiting for:** the user's answer
  **Ask:** should tier 1 sets get more color and a distinguishing detail each? Recommended: yes, one accent color and one trim per archetype, keeping the tier 4 sets the richest.

- [ ] **Defenses on the fighter**: the Barrier's translucent shell that cracks as it takes damage, and gray sparks where an armored fighter is hit (the HUD part and the Staggered tick numbers are built). (added 2026-10-25, defenses on the HUD thread; design: [art-style.md](design/art-style.md#defenses))
  **Status:** ask · **Size:** M · **Waiting for:** the user's answer
  **Ask:** are the two in-world cues wanted, or is the HUD enough? Recommended: yes, the Barrier shell first, since a Wizard's shield is invisible in the world today.

- [ ] **Hair and wide armor**: hair is kept out of the bare torso plus 2.5 px (`looks.clear_torso`), but it is drawn over the armor, so on the back facings long hair lies on top of capes and pauldrons instead of passing under them, and a Mohawk or topknot shows through a circlet's ring. (added 2026-10-25, hair clipping thread; design: [art-style.md](design/art-style.md#hair-and-the-body))
  **Status:** ask · **Size:** S · **Waiting for:** the user's answer
  **Ask:** is hair lying over a cape or pauldron from behind acceptable, or should cape-wearing sets hide the lower hair? Recommended: acceptable, it reads as hair resting on the cloth.

## Balance (only when the user asks)
- [ ] A check of the **soldiers**: the soldier armor's defense (Grunt 5, Champion 11, Elite 18), the +5% damage per level line, level 30 soldiers against a level 30 preset, and a pack of Scrap Bow archers (none was done). See [design/races.md](design/races.md#soldier-gear). (added 2026-10-25, soldier gear thread)
  **Status:** on request · **Size:** M · **Waiting for:** the user asking
- [ ] A balance pass after the gear tiers, the requirements ladder, the archetype starts and the gems (none was done; the diminishing-returns thresholds are unchanged). See [content/balance.md](content/balance.md). (added 2026-10-25)
  **Status:** on request · **Size:** M · **Waiting for:** the user asking
- [ ] A **play check of the easier soldier packs** (speeds 80 / 75 / 70, attack speed 45 / 50 / 65, longer waits, two attackers at a time, fewer soldiers per room, all Proposed): is a Crypt level 3 or 4 pack fair for one player and for four? Knobs: `data/ai/soldier_*.tres`, `data/units/`, `DungeonTheme.enemies_per_room`. See [design/races.md](design/races.md). (added 2026-10-25, easier soldiers thread)
  **Status:** on request · **Size:** S · **Waiting for:** the user asking
