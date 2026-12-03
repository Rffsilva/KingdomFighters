# Combat for online play (the lag-tolerant shift)

> **Approved by Ricardo 2026-12-02 (go with the recommended answers), step 2 built (no flinch, view-only hitstop, poise bar by rank, the Skill queue), step 3 built 2026-12-02 (cast times, cast bars, Interrupt), step 4 built 2026-12-02 (painted enemy attacks, AI interrupts). Step 5 and Half B are not built.** Numbers of step 2 are in `data/sim_config.tres` (`rank_stun_frames`, `player_stun_frames`, `rank_poise_max`, `skill_queue_frames`, `sim_hitstop`); test `tests/test_no_flinch.gd`. Built choices: a hit on an already stunned fighter still pushes (so finishers keep their knockback); the stun's immunity starts when the stun ends; hyperarmor also blocks the stun.
>
> **Asked 2026-12-02** (Ricardo, thread "Reimagine combat to tolerate online lag"): hitstun on every move "doesn't fit" many players on screen, because lag is an issue there; move to "more like wow combat where stuns are more intentional. Cast times is how we create things to be risky", working "even on slower internets". **The direction is his; every rule and number below is Proposed and nothing is built.** The discussion: https://claude.ai/artifact/KqvAwk3ipsu47W3qqwjjtr. It builds on [roles-and-stats.md](roles-and-stats.md) and, once approved, wins over [combat.md](combat.md) where they differ. The pitch it serves is in [overview.md](overview.md#the-pitch-decided-2026-12-02).

## In short
1. **Hits deal damage, they do not interrupt.** No player flinches from an ordinary hit. A player is stopped only by a named control Skill or a broken poise bar, always with a warning.
2. **Risk is time, not frame timing.** Strong Skills have cast times with a cast bar, strong enemy attacks paint the ground before they land, and interrupting a cast is a party job.
3. **What you see is what counts for you.** Your dodge, your Block and the hits you take are judged on your own screen, your hits on monsters too. Nothing rewinds and nobody waits for the slowest player.

## Why today's combat fights the network
| Today | Why lag hurts it |
|---|---|
| Every hit puts the victim in hitstun | A late hit changes what the victim could do, so the fight is replayed; with many players some guess is wrong almost every moment |
| Cancels and combos open "on hit" | The attacker must know now whether the hit landed |
| Defense in a few frames (Block `2 / 14 / 6`) | Online, the attack you time against is decided on another machine |
| The whole party replays one identical game (`PartySession`) | It waits at 10 frames ahead of the slowest player, replays cost more with every fighter, the party tops out at 4 |

## The rules (Proposed)
**Hits**
- A hit deals damage and poise damage. It never flinches, freezes or pushes a player. Hitstop becomes view-only; the impact ladder (flash, shake, sound, a drawn recoil) carries the feel.
- The Combo keeps `SF / AF / RF`: that commitment is the melee cast time. The chain continues on a press whether or not the last hit landed.
- "On hit" cancels go. Dodge cancels any recovery for a charge. A Skill pressed during a Combo is queued and fires when the swing ends (a 0.4 s queue).

**Control is deliberate**
- A fighter is stopped two ways only: its poise bar breaks, or a named control Skill lands. Five kinds, each with an icon: Stun, Root, Slow, Knockback, Interrupt. Taunt stays the tank's.
- Control is long enough to survive lag: stuns 2 to 3 s on monsters, 1.5 s on players, then immunity.
- Monsters react through the same bar, sized by rank: a Grunt's breaks on nearly every solid hit, a Champion's every few, an Elite's takes a party. Bosses are never stunned or moved.
- Poise levels and hyperarmor retire (nothing flinches). The Barbarian's "soaks" flavor becomes damage reduction while swinging.

**Cast times**
| Shape | How it plays | Risk |
|---|---|---|
| Instant | Fires on release | Weak, or a long cooldown |
| Cast (0.5 to 2.5 s) | Hold shows the aim, release starts a cast bar | Half walking speed; an Interrupt wastes it |
| Channel | Ticks while held | Standing still |

- **A cast hits harder the longer it takes** (decided by Ricardo 2026-12-02, built): a CAST Skill's damage and healing grow by `SimConfig.cast_power_percent_per_second` (25) for each second of its cast time, so a 1.6 s cast is worth 140%. Measured after: Survivors kills in 60 s, Ranger 57 to 67 (78 before cast times), Wizard 111 unchanged (144 before; it already kills Grunts in one cast, so its pace is the cast time), Barbarian 99.
- Damage never interrupts or delays a cast; only Interrupt and Stun do, and the Skill is then locked for 3 s. Dodging cancels your own cast for free.
- Enemy casters get cast bars; one Skill per class carries Interrupt (no new button).

**Built (step 3, 2026-12-02, numbers Proposed):** a cast time IS the action's startup. `ActionData.cast_shape` is INSTANT, CAST or CHANNEL, set by `tools/gen_cast_shapes.py` (table: `specs/cast-shapes-table.md`). Magic and Holy Specials (spells, incantations, heals) and Ranged Specials with a projectile or an area are CAST, SF = clamp(cooldown seconds x 6, 30, 150) frames, never shorter than before (135 Skills); Melee and Neutral Skills, Supers and anything that moves or makes the caster invulnerable stay INSTANT. CHANNEL (3 or more hits standing still; the caster stands through SF and AF, a dodge ends it and the cooldown stays spent) is built and tested, but no Skill in the data has the shape yet. In a CAST the caster walks at `cast_walk_percent` (50) and a dodge cancels it and gives the cooldown back. `interrupts` on a Special: a hit of it on a fighter in a CAST's SF or in a CHANNEL ends the cast, locks that Skill `interrupt_lock_frames` (180) and fires an `interrupted` event; a Stun does the same; damage alone never does. `interruptible = false` on every boss action. The ten Interrupt Skills (all instant): Assassin Viper Knife, Barbarian Skull Cracker, Cleric Pillar of Dawn, Crusader Judgment Smite, Druid Bramble Snare, Gladiator Sand Kick, Monk Chain Sash, Ranger Hamstring Bolt, Scholar Ink Bolt, Wizard Frost Circle. View: a cast bar over the head (colors from ArtStyle) and an "INTERRUPTED" popup; the locked Skill shows as cooling down. Not built: status icons for Stun, Root, Slow, Knockback, Interrupt (bundle D), enemy cast bars (step 4). Tests: `tests/test_casts.gd`.

**Enemy attacks**
- Anything that hurts paints its shape on the ground while it winds up: at least 0.6 s for a heavy, 1 to 2 s for a boss.
- Quick Grunt swings are small damage that armor and the healer absorb.
- Dodge (2 charges) and Block on Y stay, judged on the player's own screen.

**Built (step 4, 2026-12-02, numbers Proposed):** `UnitData.telegraphs` (true for the Grunt, Champion and Elite; never bosses, fighters or sworn fighters) makes a fighter's heavy, Unique and every Skill wind up for at least `SimConfig.telegraph_min_frames` (36 = 0.6 s): the sim plays a copy of the action (`CombatSim.telegraphed_form`, marked `painted`) with its startup stretched, the data is not edited; light and medium swings and boss moves stay. The view paints the hit shape in `ArtStyle.telegraph`, filling as the wind-up runs out (`ArenaView._draw_painted_attacks`, lanes capped at 360 px, nothing far off screen). AI profile numbers: `interrupt_chance_percent` (Grunt 0, Champion 25, Elite 50, sworn fighter 60, rolled once per cast) and `avoid_telegraph_percent` (sworn fighter 70, monsters 0; steps straight out of a painted hit box it stands in). Test `tests/test_telegraphs.gd`; shot `tools/telegraph_shot.gd`.

## Party netcode: the owner decides (Proposed)
| Thing | Who decides | What the others see |
|---|---|---|
| Your character: movement, casts, dodge, Block | Your machine, at once | You about 0.1 s in the past, smoothed |
| A hit on you | Your machine (were you in the painted area on your screen) | Your Health dropping |
| Your hit on a monster | Your machine | The monster's Health dropping when the message arrives |
| Monsters: Health, target, attacks, poise, stuns | The host of the run | The same monster a moment later |
| Heals and buffs on an ally | The caster picks the ally, the ally's machine applies it | The Health bar filling |

- No rewinds, no waiting; lag stays with its owner; 8 in one fight is realistic, 10 to be tested.
- Trade-offs: two screens can disagree for a moment, the out-of-step check leaves party play, cheating gets easier (Ricardo: "I don't care about cheating").
- Duels and Online Versus keep rollback (`RollbackSession`) with the new rules. Player against player in a crowd stays parked with wars.
- The sim stays deterministic and integer for solo, tests and duels. The server stays a shared cloud save: no fight runs on it.

**Probe (2026-12-02)** (step 6, [report](netcode-probe.md), built `scripts/net/owner_session.gd`, `tools/owner_net_probe.gd`, `tests/test_owner_session.gd`; not wired into any mode): one Crypt room, 4 and 8 bots, 60 s, a bad link of 300 ms round trip with 10% loss. Owner decides: 1.3 to 1.9 ms a tick, no waiting, 1.7 to 3.8 KB/s per guest (host 15 to 34), no divergence; rollback today: 14 ms a tick in the fight at 4 players and 47 at 8 (worst 76 and 158), 90 to 236 KB/s per player, 5 to 10 stalled ticks. The price: a monster's attack shows 9 to 13 ticks late on a guest, kills 10 to 13 ticks late, monster bars off by 63 to 115 HP on average, and 16 to 27% of a guest's reported hits land on a monster the host already killed. Verdict: go on CPU, bandwidth and 8 players; feel is still to be hand-checked on a real link.

**What the host owns, announce ahead, the host leaving (step 7a, 2026-12-03, [report](netcode-probe.md#step-7a-a-whole-crypt-floor-with-its-boss-ownersession), built headless in `scripts/net/owner_session.gd`, `owner_floor.gd` and `DungeonGame`'s `owner_*` calls, `tests/test_owner_descent.gd`; not wired into any mode).** A whole dungeon floor, boss included, runs on OwnerSession. The host's `DungeonRunner` decides everything shared and a guest applies it: `DungeonGame.owner_world_state()` (rooms entered and cleared, the fighters an ambush, a boss or its soldiers add and where they stood, kills and XP, the run's end, who sits in a seat) goes to every guest as a reliable event when `owner_world_signature()` changes and as a heartbeat every 1.5 s; `owner_apply_world_state()` takes it in (a guest only replays the spikes under its own player, `DungeonRunner.step_victim`). This dungeon has no gates or levers (a doorway never shuts): a room entered or cleared is all a gate would be. A boss on a guest follows the host for its moves, its barrier and its phase, but keeps what can hurt a player (ring, burning floor, beam, plague, pools: `BossRules.step_follower`, the ring's and floor's centre and clock come in the boss's snapshot), so the victim's own machine decides the hit; a hazard never hurts a replica (`CombatSim.owner_net`). **Announce ahead**: a monster's painted attack, cast Skill or slow boss move holds `owner_lead_ticks` (12) longer on the host (`CombatSim.owner_lead_ticks`); the start is sent at once and a guest joins the same wind-up where it is, from a guess of the host's clock (the quickest news plus half the round trip). A hit on a monster the host has already killed is dropped there. **Joining**: HELLO to the host, the game as text (`DungeonGame.pack`) on the transport's reliable channel, then the seat in the next world state; **a leaver** frees its seat (BYE, or 4 s of silence); **the host leaving no longer ends the run**: the lowest seat still heard becomes host, its own picture of the monsters is the truth, and a datagram of a later `epoch` makes every machine follow. Not covered: loot (pickups and chests stay each machine's own), bosses that raise the fallen, the Deep's clock on guests, heals and buffs on an ally, Survivors, Open World, sieges; a false takeover is possible if a guest loses the host for 4 s while the others still hear it (the host then steps down when it hears the higher epoch).

**Dungeons and the Deep play on it (step 7b, 2026-12-03, Bundle G, built: `scripts/net/owner_room_transport.gd`, `party_net.gd`, `OnlineDescent`, `WorldLink.send_owner_packet`, `tests/test_owner_online.gd`, `tests/test_online_descent.gd` on both netcodes).** `OnlineDescent` builds an `OwnerSession` by default; `?kf_net=rollback` on the page (or `--net=rollback`, `PartyNet.use_owner()`) builds today's `PartySession` instead, and everybody in a party must use the same one (a packet of the other kind is not read). Survivors, Open World and sieges are still on PartySession; duels on RollbackSession. What is true now for a co-op descent: the party's datagrams travel as base64 text through the room's link, straight to the other player when their WebRTC link is healthy, else through the room's host (`o|to|text`, `WorldLink._relay_owner`, inside one run only); the game as text for a newcomer and a goodbye go on the room's reliable channel in pieces of about 5.5 KB, everything else on the unordered one or the direct link (one kind only, never resent: OwnerSession resends its own events); a newcomer asks every seat for the game (the host answers) and sends through the room until it is in; a kept dungeon the room hands its first player is played by that player as the host (`start_from`). A fallen player is raised by a teammate: the hitter's machine reports each hit on the tombstone of a replica (`CombatSim` event `tombstone_poke`, `KIND_REVIVE`) and the fallen player's own machine breaks it; the replica stands up on the others' screens from the owner's next snapshot. A boss's raised dead get up on guests from the host's snapshot (`raised` flag). A Skill with its tree baked in (a copy made at run time) travels as its file and effects. The Deep's sand clock runs on a guest's screen between the host's reports (`DungeonRunner.step_victim`), the Depth, curses and clock limit come from the run's seed on every machine, and a guest's chest request carries the host's clear time for the weekly board. Pay: see [server.md](server.md) (the server already trusted each player's report; it now also gets the clear time). Every theme's boss floor ends the same on three machines on the bad link (the Graveyard is the exception: the bots cannot clear it, alone or in a party).

## Build steps
Each step is its own PR, hand-checked before the next.
- **Half A, the rules** (playable solo, on today's netcode): 1 docs; 2 no flinch on players, view-only hitstop, poise bar by rank, longer stuns, the Skill queue; 3 cast shapes, cast bars, Interrupt; 4 enemy telegraphs, enemy cast bars, AI; 5 tutorial, Glossary, sounds, looks, balance by sim.
- **Half B, the netcode**: 6 a probe (one dungeon room, owner decides, a fake link of 300 ms and 10% loss, 4 then 8 players) as the go or no-go; 7 dungeons and the Deep, late joining, host leaving (7a headless, 7b wired into the game, built 2026-12-03); 8 Survivors, Open World, sieges, realm attacks, a higher party cap.

## Open questions (decided 2026-12-02 by Ricardo's go: the recommended answers)
1. How far: rules only, or rules and netcode? *Both, rules first, the probe as the checkpoint.* **Decided.**
2. Do monsters still stagger? *Grunts keep it through a tiny poise bar.* **Decided.**
3. Casting and moving? *Half speed; standing still only for Channels and a few big casts.* **Decided.**
4. Small damage that cannot be avoided, as in WoW? *Yes for quick Grunt swings; anything painted on the ground stays avoidable.* **Decided.**
5. Party sizes? *5 in a dungeon, 8 in the Open World, 10 tested for later.*
