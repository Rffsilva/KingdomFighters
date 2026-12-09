# Weapon customization (decided and built 2026-11-03, numbers Proposed)

Ricardo, thread "Review weapon combat" (2026-11-03). Proposal and review in the project files: `weapon-review/review.md` and `weapon-review/engaging-weapon-combat.md`.

## The rule: zero configuration, depth on request
A player can go from level 1 to 30 without opening any of this. The defaults are the weapon's own moves; nothing is required to progress. A player who wants depth visits the **Weapon Master**. The same rule applies to every new system (Skill quests, Super modifiers).

## What a family has
Every main hand family (20) has:
- **3 Combo enders**: the Combo chain's third hit. The first is the family's heavy move (as before), the other two are new. They keep the weapon's one Combo box (reach, width, cone, 2026-11-01) and differ by timing, damage, step-in, push, a status or a shot.
- **3 Uniques** (Y): the family's Unique and two more, each a different shape.
- **Equally strong, different purposes** (Ricardo): none is an upgrade. A test keeps each new move's damage per frame between 55% and 160% of its family default's.
- **No new inputs**: X is still X and Y is still Y. The equipped ender is the third hit, the equipped Unique is Y.

Templates (`tools/gen_weapon_moves.py`): enders are **breaker** (single target, slower and harder), and a type ender: **rush** for Melee (the hit carries you forward), **shot** for Ranged and Magic (the hit looses the family's or its type's projectile), **smite** for Holy (sets the target Burning). Uniques are two of **impale** (single target), **lunge** (mobility), **cleave** (crowd in front), **nova** (crowd all around), **hook** (pull in), **volley** (fast shot), **bolt** (slow heavy shot), **repel** (knock away), picked so each family's three Uniques do different jobs.

| Family | Enders (default, 2nd, 3rd) | Uniques (default, 2nd, 3rd) |
|---|---|---|
| Bloodsand Axe | Axe Throw, Headsman's Chop, Hatchet Toss | Arena Cleave, Gut Hook, Arena Charge |
| Censer Flail | Smite, Censer Crush, Burning Incense | Orbiting Censer, Censer Smite, Chain Hook |
| Codex of Ages | Sacred Glyph, Tome Breaker, Page Bolt | Tome Slam, Page Storm, Codex Pull |
| Colosseum Halberd | Halberd Hurl, Pike Breaker, Spear Cast | Impaling Sweep, Whirling Halberd, Halberd Hook |
| Dawnbreaker | Dawn Smite, Sunfall, Searing Dawn | Dawn Cleave, Sunwheel, Radiant Rush |
| Dawnfist Wraps | Palm of Dawn, Rising Palm, Ki Wave | Fist Flurry, Sun Palm, Dawn Step |
| Elderthorn Spear | Spear Heavy, Heartpiercer, Thorn Charge | Impaling Lunge, Thorn Burst, Javelin |
| Galewing Recurve | Power Shot, Stave Strike, Snap Shot | Piercing Shot, Rapid Shot, Kick Away |
| Gloamfrost Spellblade | Gloam Wave, Gloam Cut, Frost Bolt | Storm Beam, Frost Nova, Blink Slash |
| Greatmaul | Maul Smash, Anvil Drop, Mountain Step | Colossus Crush, Titan Sweep, Ground Breaker |
| Kestrel Throwing Knives | Spinning Hurl, Heartseeker, Parting Knife | Quick Hurl, Knife Dance, Shadow Step |
| Sceptre of the Last Rite | Holy Orb, Last Rite, Sanctify | Rite of Judgment, Judgment Bolt, Consecrate |
| Litany Scroll | Illuminated Ray, Closing Verse, Spoken Ray | Recitation, Verse of Binding, Holy Word |
| Penitent's Lash | Overhead Lash, Penance Crack, Searing Lash | Scourge, Lash Pull, Judgment Crack |
| Rimeblood Kris | Rime Lunge, Rime Breaker, Ice Shard | Rime Stab, Frost Fan, Shadow Lunge |
| Staff | Arcane Bolt, Staff Breaker, Arcane Spark | Arcane Surge, Arcane Lance, Gravity Well |
| Thornroot Cudgel | Club Heavy, Rootbreaker, Bramble Charge | Briar Lash, Bramble Ring, Root Rush |
| Wand | Wand Blast, Hex Strike, Spark Flick | Spark Burst, Arc Nova, Hex Bolt |
| War Hammer | Hammer Crush, Skull Crack, Hammer Drive | Earthshaker, Skull Splitter, Hammer Rush |
| Windreaper | Leaping Reap, Reaper's Toll, Wind Blade | Reaping Gale, Gale Blade, Reaper's Hook |

## Weapon mastery (removed 2026-12-03)
Ricardo, 2026-12-03: "Keep the choice, drop mastery: all 3 enders and 3 Uniques are open from the start; mastery points and ranks are removed. The stop stays as a picker." The game is meant to be simple to learn, and mastery was one more currency to grind beside Skill levels. So: no mastery points, ranks, unlock tables, mastery bar, rank-up lines or Recommended button; the Great Tree's Drill master passive is gone too. Every character holding a weapon of the family can equip any ender and Unique from level 1. An old save's `weapon_mastery` is ignored on load (the picks it holds stay valid), and the class is now `WeaponChoice` (`weapon_choice.gd`).

## The Weapon Master
A new courtyard stop in the training yard, south of the pen's gate (west of the Helper until the organic layout of 2026-11-04; `CourtyardLayout.weapon_master`, `weapon_master.gd`), a figure by a weapon stand; not solid, works in Online courtyards too. Closed to a new character until the first loot (the exit gate) or level 3 (`StopReveal`). His page shows the main hand's family, the 3 enders and 3 Uniques (name, purpose, frames, damage %), all open. Picks are free and change any time (`CharacterSheet.weapon_picks`).

## How it is built
- `WeaponMoveSet` per family in `data/weapon_moves/<family>.tres` (and `index.tres`), written by `tools/gen_weapon_moves.py`, which also writes the 80 new moves next to the family's move files and hooks them into `art/human/rig.tres` (an ender plays its heavy's motion, a Unique its family Unique's) and `art/style/effects.tres` (element, melee and projectile shapes, the nova's area).
- `WeaponChoice.bake` puts the picks into a **copy of the main hand** when the fighter is built (`CharacterSheet.to_preset`): its heavy and Unique are swapped. The sim is unchanged, as with Skill upgrades and Survivor's Empower cards. Picks travel in the character code, so Online builds the same fighter.
- Tests: `tests/test_weapon_moves.gd`.

## Not built yet
- A balance sim run (ask first).
- **Built 2026-11-04 (Proposed):** the 80 new moves have arm motions of their own (`move_<id>` in `art/human/rig.tres`, `tools/gen_weapon_move_motions.py`, run after `gen_weapon_moves.py`: the borrowed motion changed by the template's kind, the final strike pose kept) and a pitch of their kind (`SoundMap.MOVE_KIND_PITCH`); an ender swings like its weapon (`SoundMap._weapon_of`). A move whose template does not fit its weapon has a hand-made motion instead (`OWN_MOTIONS` in the same generator: the Censer Flail's Impale drives the head straight at the target, 2026-11-04). The rest are not yet all seen or heard on a real GPU or speakers.
- Off hand weapons (dual wield) keep their own moves; only the main hand has picks.
- The Fists have no move set.

## Race Fighters and presets pick too (built 2026-11-12, Proposed)

Each of the 24 Race Fighters and each level 30 preset plays a fixed ender and Unique of its family (`RaceFighterData.ender_pick` / `unique_pick`, `FighterStats.ender_pick` / `unique_pick`, tables `PICKS` in `tools/gen_race_fighters.py` and `tools/gen_presets.py`), baked into a copy of the weapon by `WeaponPicks.baked` (the same bake `WeaponChoice.bake` uses): a Fighter when it is built, a preset where it becomes a fighter (`Versus.dress`, `TrainingRoom.load_preset`). The picks follow the Fighter's role (a sniper's slow hard arrow, a brawler's pull). A character borrowing a preset's gear gets the family's own moves, never the preset's picks. `tests/test_race_fighters.gd`.

## Signature Uniques (decided 2026-12-09, built on branch claude/project-thread-jkw6lw, numbers Proposed)

Ricardo: "each weapon family gets one signature Unique with a rule nobody else has". Sixteen families (not the four shield families: their Y is Block) have a default Unique with one rule, readable from the picture, that rewards a choice of place or moment and never a fast reaction. The Unique costs Stamina (`ActionData.stamina_cost`); the two alternative Uniques of each family are as they were (35 Stamina). Every number is data (`tools/signature_uniques.py` is the one table, `tools/gen_signature_uniques.py` writes the files; `gen_weapon_moves.py` leaves these families alone and `gen_stamina_costs.py` takes their cost from the table). The rules are the same for a monster that holds the weapon: `SignatureRules` plus the older blocks (zones, `chain_jump`, `pierce`, `line_zone`, the carry, the drag). A boss is never dragged, rooted or pulled.

| Family | Unique | Rule as built | Stamina |
|---|---|---|---|
| Greatmaul | Colossus Crush | The hit cracks the ground: a zone for 4 s (`after_zone`, `pulse_status` Slowed, `pulse_who` 2 = enemies) that Slows every enemy on it | 45 |
| Staff | Arcane Surge | A beam held as long as Y is held: a pulse every 20 ticks, 25 Stamina a second, ends on release, empty or 5 s (`sig_hold_*`); a tap is one pulse; auto and the AI hold 1 s | 15 |
| Wand | Spark Burst | The spark jumps to up to 4 more enemies, 15% weaker each (`chain_jump`) | 35 |
| Galewing Recurve | Piercing Shot | A long arrow (825 px) flies through every enemy in its line (`pierce`, `once_each`) | 40 |
| Kestrel Knives | Quick Hurl | Each hit leaves a knife in the target (up to 3, 8 s after the last); every stuck knife adds 25% to the next Hurl on it (`sig_knife_*`; knives are the target's, so friends share them) | 30 |
| Last Rite Sceptre | Rite of Judgment | A pillar of light (3 s) hurts enemies and heals allies standing in it (a zone with damage and `heal_pulse`) | 45 |
| Penitent Lash | Scourge | 50% of the damage dealt heals the most hurt ally within 260 px (the user when nobody is hurt more; `sig_scourge_*`) | 35 |
| Colosseum Halberd | Impaling Sweep | The first enemy hit is carried along the sweep to its end (`carry_count` 1; never a boss) | 40 |
| Dawnbreaker | Dawn Cleave | A cleave that lays a line of holy fire for 4 s (`line_zone`, 4 zones, 64 px apart) | 45 |
| Elderthorn Spear | Impaling Lunge | A charge through the enemies that Roots the last one it hit for 2 s when it ends (`sig_root_last`; never a boss) | 40 |
| Gloamfrost Spellblade | Blink Slash | Appears behind the nearest enemy within 220 px and cuts (`sig_blink_range`). It replaces Storm Beam as the default (Storm Beam is gone from the set); the old alternative "Blink Slash" (a dash) is now called Gloam Dash | 40 |
| Rimeblood Kris | Rime Stab | Double damage when the target faces away from the user (`sig_back_percent`, by facing) | 35 |
| Codex of Ages | Tome Slam | A circle of pages on the ground (4 s): allies inside take 30% less damage (`ProjectileData.guard_percent`) | 45 |
| Litany Scroll | Recitation | Held: a verse a second (up to 3, 15 Stamina each), then one ray, 60% stronger per verse; a tap is one verse; auto and the AI hold for all three | 15 |
| Dawnfist Wraps | Fist Flurry | Keeps punching (every 9 ticks) as long as Y is held, 25 Stamina a second | 10 |
| Windreaper | Reaping Gale | Pulls every enemy in a wide ring around the Monk in to it (`drag_px`, 160 px; never a boss) | 40 |

Choices made while building: the damage of each Unique is about 1.3 times what the free Unique dealt (per Stamina point, the held ones and the Rime Stab keep the rule as the payoff); the Windreaper's "wide arc" is a ring of 130 px around the Monk (a long box could not be drawn by a scythe, and the old Unique was a ring too); the Halberd's "first enemy hit" is the lowest-numbered one in the sweep; the Spear's and the Halberd's movement runs through their active frames (a charge that hits as it goes). A held Unique needs the Y hold: the new client passes it for every weapon (`toSimInput`), the Godot game's players are treated as a tap (auto hold time). New sim fields: `ActionData.sig_*` (hold, verses, knives, scourge, back, root last, blink), `ProjectileData.guard_percent`, `pulse_who` 2, `SimConfig.blink_gap_px`, `FighterState.sig_*` and `knife_*`.

### The second and third Uniques (2026-12-09, "Three signatures per weapon", built on branch claude/project-thread-jkw6lw, numbers Proposed)
Bundle S3: the two alternative Uniques of each family (picked at the Weapon Master) get one rule of their own too. Table in `tools/signature_picks.py`, written by `tools/gen_signature_picks.py` (safe to rerun; `gen_weapon_moves.py` leaves the 16 families alone), rules in `scripts/sim/signature_rules.gd` and `ProjectileData.sibling_hits`, tests in `tests/test_signature_uniques_2.gd`, Hal `classes.signature_picks` (the play page's `?unique=N` bakes the N-th Unique like a pick does). The damage of each is about 1.3 times its old template number, except where the rule is the payoff.

| Family | Unique | Rule as built | Stamina |
|---|---|---|---|
| Staff | Arcane Lance | Damage 70% point blank to 160% at 300 px or more (`sig_dist_*`) | 35 |
| Wand | Arc Nova | A ring that knocks every enemy back 110 px (`shoves`, never a boss) | 35 |
| Wand | Hex Bolt | A hit gives 15 Mana back (`sig_mana_back`) | 30 |
| Galewing Recurve | Rapid Shot | Three arrows at the three nearest enemies, 70% each (`shots`; one enemy: the shots go at it) | 40 |
| Galewing Recurve | Kick Away | Knocks the enemy back and the Ranger hops 120 px the other way (`sig_hop_px`) | 30 |
| Kestrel Knives | Knife Dance | A ring of knives (100 px); each hit gives 4 Stamina back, up to 6 (`sig_hit_refund`) | 35 |
| Last Rite Sceptre | Judgment Bolt | Up to double damage as the target's Health drops (`sig_low_percent`) | 40 |
| Penitent Lash | Judgment Crack | Costs 10% of max Health and no Stamina, cannot start at or below that Health, 420% (`health_cost_percent`, `sig_health_gate`) | 0 |
| Dawnbreaker | Sunwheel | A spin; each enemy hit heals 3% of max Health, up to 5 (`sig_heal_*`) | 40 |
| Dawnbreaker | Radiant Rush | A charge through enemies; each one passed is taunted for 4 s (`sig_taunt_ticks`, the existing taunt rule) | 35 |
| Greatmaul | Titan Sweep | A full circle; +15% per other enemy in it, up to +60%, to all of them (`sig_crowd_*`) | 40 |
| Rimeblood Kris | Frost Fan | Five blades in a fan, each may hit a target a sibling hit, so a close target takes more (`shots`, `shot_fan`, `ProjectileData.sibling_hits`) | 35 |
| Rimeblood Kris | Shadow Lunge | A kill gives the Stamina back (`sig_kill_refund`) | 35 |
| Codex of Ages | Page Storm | Three pages orbit the Scholar for 5 s and cut what comes near (the orbit rule) | 45 |
| Codex of Ages | Codex Pull | Stops the target's cast (`interrupts`); a stopped cast gives the Stamina back (`sig_interrupt_refund`) | 30 |
| Windreaper | Gale Blade | A wind blade flies out and back, hitting each enemy once each way (`returns`, `pierce`) | 35 |
| Windreaper | Reaper's Hook | An enemy it hit that dies within 4 s drops a Health orb (`sig_reap_ticks`) | 35 |

Choices made: Judgment Crack's gate and Health cost sit on the action (the Stamina cost is 0, the Weapon Master line shows `Health 10%`); Titan Sweep counts the enemies in the circle when each hit lands, so every enemy gets the same bonus; Codex Pull has no cooldown of its own (Stamina is the limiter; the target's existing interrupt lock stays) and no longer pulls; Reaper's Hook no longer pulls (one rule each); Sunwheel's heal passes through the healer's healing bonuses.

### The last fifteen (2026-12-09, Bundle S3b, built on branch claude/project-thread-jkw6lw, numbers Proposed)
Nothing is left of the Signature Uniques: every Unique of the 16 families has a rule and costs Stamina. Table in `tools/signature_picks.py` (same generator and tests as the second and third Uniques), rules in `scripts/sim/signature_rules.gd` (`SignatureRules`), tests in `tests/test_signature_uniques_3.gd` (one function a move, a boss is never moved), Hal `classes.signature_picks` (five of them: Ground Breaker's hold, Shadow Step's swap, Consecrate's ward, Javelin's leap, Verse of Binding's bond). The damage is about 1.3 times the old template number except where the rule is the payoff.

| Family | Unique | Rule as built | Stamina |
|---|---|---|---|
| Greatmaul | Ground Breaker | Held Y winds the swing up (up to 2 s): the quake's radius (70 to 160 px) and damage (+120%) grow with the hold in a straight line; a tap is the small one; auto and the AI hold 1 s (`sig_charge`, `sig_hold_*`) | 40 |
| Staff | Gravity Well | An orb zone on the nearest enemy for 3 s: every 20 ticks it drags the enemies in it 22 px toward its centre and hurts them lightly (`ProjectileData.pull_px`; never a boss) | 45 |
| Kestrel Knives | Shadow Step | A thrown knife: where it hits, the Ranger and the target swap places (`sig_swap`; never a boss) | 35 |
| Last Rite Sceptre | Consecrate | Wards the nearest ally within 200 px, the Cleric if none: the next hit on them within 6 s deals nothing (`sig_ward_*`; the move has no damage) | 45 |
| Penitent Lash | Lash Pull | Pulls the most hurt ally in range in front to the Cleric's side; with no hurt ally the nearest enemy there is pulled instead (`sig_pull_range`; never a boss) | 30 |
| Colosseum Halberd | Whirling Halberd | A spin held while Y is held, 25 Stamina a second, walking at half speed (`walk_percent`, `sig_hold_*` as Fist Flurry) | 15 |
| Colosseum Halberd | Halberd Hook | Hooks the first enemy hit and throws it 140 px behind the Gladiator; when it lands it and every enemy within 70 px take 140% (`sig_hook_*`; never a boss) | 40 |
| Elderthorn Spear | Thorn Burst | For 4 s every enemy that hits the Druid takes 70% of the burst's damage back (`sig_thorn_*`, event `thorns`) | 40 |
| Elderthorn Spear | Javelin | The thrown spear stays where it ends for 5 s (a marker projectile); the Unique pressed again leaps the Druid to it for free (`sig_marker`, `sig_follow`, `sig_leap`) | 35 |
| Gloamfrost Spellblade | Frost Nova | Chills all around; the Assassin's next Combo hit on each Chilled enemy deals +60% and ends its Chill (`sig_shatter_percent`; the Nova now puts Chilled, not Slowed) | 40 |
| Gloamfrost Spellblade | Gloam Dash | A dash through enemies; each one passed is cut again 60 ticks later for the same damage (`sig_cut_*`) | 35 |
| Litany Scroll | Verse of Binding | The ray binds its target and the nearest other enemy within 260 px for 6 s: 40% of every hit's damage to one also hurts the other, never looping back (`sig_bind_*`) | 40 |
| Litany Scroll | Holy Word | Removes Slowed, Rooted and Burning from the allies within 130 px (the user too) and heals each 4% of max Health per effect removed; it also hurts the enemies around (`sig_cleanse_percent`) | 35 |
| Dawnfist Wraps | Sun Palm | Knocks the enemy back 160 px (`shoves`); if it meets a wall or another enemy, it takes +100% of the palm's damage, and so does the enemy it meets (`sig_crash_percent`) | 35 |
| Dawnfist Wraps | Dawn Step | A striking step; Y again within 90 ticks cancels what is left of it and steps again, up to three in a row (`sig_chain_*`) | 12 |

Choices made: a fighter has one status slot, so Holy Word removes at most one effect per ally (4% each); Frost Nova's mark is per enemy it Chilled and ends with the Chill; Sun Palm's wall crash hurts the target alone (there is no second body), and a bump into another enemy hurts both; Consecrate and Javelin's leap have no damage of their own (Consecrate counts as `no_hitbox`, the Weapon Master test skips it); Gravity Well keeps a `reach` and `no_hitbox` only so its picture has a size; the thrown enemy of the Halberd Hook is not pushed apart from bodies while it flies; Dawn Step's cancel works from the first active frame on; auto combat's and the AI's Unique press also leaps to a stuck Javelin when one stands.


### The shield Uniques (2026-12-09, Bundle S4, "Tap Y strikes, hold Y blocks", built on branch claude/project-thread-jkw6lw, numbers Proposed)
The four shield families (War Hammer, Bloodsand Axe, Censer Flail, Thornroot Cudgel) keep Block on Y as a **held** guard ([combat.md](combat.md#defense-block-y-with-a-shield)), so a tap of Y is their Unique and their three Uniques get a rule each. Table in `tools/signature_picks.py` (slots 0 to 2; `gen_signature_picks.py` writes them, `gen_weapon_moves.py` and `gen_uniques.py` leave the four families alone), rules in `scripts/sim/shield_rules.gd` (`ShieldRules`), tests in `tests/test_signature_uniques_4.gd` and `tests/test_held_block.gd`, Hal `classes.shield_block` and five picks in `classes.signature_picks`. Each family's body motion, effect look and sound were already there; the zones are new looks (`censer_incense`, `bramble_ring`), the new events (`weaken`, `bless`, `link`, `link_share`, `briar`, `ring_root`, `barrier_gift`) reuse existing sound cues.

| Family | Unique | Rule as built | Stamina |
|---|---|---|---|
| War Hammer | Earthshaker | A quake ring (110 px) that deals little damage (70%) and three times the poise damage (`sig_poise_percent`) | 40 |
| War Hammer | Skull Splitter | +35% damage for each hit the shield blocked in the last 6 s, up to three (`sig_block_*`, `FighterState.block_log`) | 35 |
| War Hammer | Hammer Rush | A charge; in its startup and active frames hits from the front (the facing and a step each side) are blocked at no Stamina (`sig_guard_charge`) | 40 |
| Bloodsand Axe | Arena Cleave | Enemies it hits deal 25% less damage to everyone but the Gladiator for 5 s (`sig_weak_*`) | 40 |
| Bloodsand Axe | Gut Hook | The hooked enemy's poise bar fills twice as fast for 5 s (`sig_poise_fill*`; a boss is not pulled, and only one with a poise bar has the rule) | 35 |
| Bloodsand Axe | Arena Charge | Spends all the Stamina left (needs 20, shown "20+"): damage grows 2% and knockback 2 px for each point spent (`sig_spend_*`; never a boss) | 20+ |
| Censer Flail | Orbiting Censer | An incense cloud (112 px) for 5 s on the Crusader's spot: allies inside, the Crusader too, refill Stamina twice as fast (`ProjectileData.refill_percent`) | 40 |
| Censer Flail | Censer Smite | A hit blesses the shield: the next three blocked hits within 8 s cost no Stamina (`sig_bless_*`) | 35 |
| Censer Flail | Chain Hook | Chains the Crusader to the nearest ally within 300 px for 6 s: 30% of that ally's damage goes to the Crusader; with no ally, a plain hook hit (`sig_link_*`) | 35 |
| Thornroot Cudgel | Briar Lash | The enemy hit takes thorns (40% of the hit's damage, set when it is hit) every time it starts an attack for 5 s (`sig_briar_*`) | 35 |
| Thornroot Cudgel | Bramble Ring | A ring zone (150 px) for 4 s: an enemy that crosses its edge is Rooted 1 s, once each (`ProjectileData.edge_root`; never a boss) | 40 |
| Thornroot Cudgel | Root Rush | A charge through enemies; each one hit gives the Druid a Barrier of 5% of max Health, up to four (`sig_barrier_*`) | 35 |

Choices made while building: Arena Charge's cost is its 20 Stamina minimum, paid at the start, and the rest of the bar goes with it (what it cost counts in what was spent); the Hammer Rush's guard lasts as long as the charge's startup and active frames (28 ticks), not its recovery; the Skull Splitter remembers the last six blocked hits and counts those inside 6 s; Chain Hook's share is taken from the ally's damage after every defense and goes to the Crusader as plain damage (no loop if two Crusaders chain each other); Briar Lash's thorns come from the enemy's own Health and give the Druid the threat; the Bramble Ring spawns round the Druid and counts enemies as inside while their body touches the ring, so those already inside at the start only trigger when they leave; the poise fill multiplies the poise damage of the hits the enemy takes (not the poise bar of blocks); Orbiting Censer's refill multiplies the Stamina refill rate while inside.
