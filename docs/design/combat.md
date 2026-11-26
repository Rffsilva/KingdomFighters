# Combat

> **Combat rework (built 2026-10-26):** this document was written for light / medium / heavy attacks, the Gatling and two weapon sets. Normal and Unique attacks, off hands, the poise bar and 2 + 1 + 1 Skills replaced them: where the two differ, [combat-rework.md](combat-rework.md) is right.

- **Souls-like**: real-time, built around stamina, commitment and dodging.
- **Frame-based like fighting games.** Timing and reading frames are core skills.
- **No lock-on.** Actions go in the direction the character is moving or facing.
- **Proximity lock on every attack and Skill**: when an attack (light, medium, heavy) or a Skill (Special, Super, Ultimate) starts and an opponent is close, the character turns to face them. The range is the light attack's (set per weapon: Fists 45 px, Club 50 px, body edge to body edge), used by every attack and Skill of the current weapon set. With several opponents in range, it picks the one closest to the direction held when pressing the button; with no direction held, the nearest one. Parry, block, dodge and weapon swap go where the stick points. It works the same for every fighter.
- **Aim assist for Uniques and Skills** (built 2026-10-28): after the lock turns the character, a Unique or Skill that moves it forward or fires a projectile steers toward the opponent closest to the facing, within `aim_assist_range` (420 px, body edge) and the cone `aim_assist_cone_cos` (800, about 37 degrees), nearest on a tie. A projectile flies straight at that target (`ProjectileState.dir`, so it can leave the 8 directions), and a dash or leap turns toward it (the move's own distance, unchanged). Nobody in the cone, or a wall between: the fixed line as before. Combo hits, dodges, backward moves and `telegraphed` moves never use it (their zone is drawn in advance); a move can opt out with `ActionData.aim_assist = false`. Hitboxes and reach are unchanged. It is in the sim, so it works the same for every fighter, Online included. Not tuned: it makes off-axis Skills and Uniques easier to land.
- **8 directions** for movement, facing and attacks (N, NE, E, SE, S, SW, W, NW), not free 360°.

## The Action Model (core rule)
**Everything except movement is an Action.** Every Action has three phases:
1. **SF**: frames before the action takes effect.
2. **AF**: frames where the action does its thing (hits, parries, blocks, grants i-frames, etc.).
3. **RF**: frames after the effect ends, before the character can act again.

This covers attacks, parries, blocks, dodges, Specials, Supers, Ultimates and weapon swaps. Any new mechanic must follow this structure.

## Movement in Actions
- **Actions can move the character** along its facing: a distance in pixels, starting on a set frame of the action and spread over a set number of frames. Negative distances move backward. All three are variables per action.
- Examples: the **dodge** dashes 93 px over its first 10 frames. The **Fists medium is a hook** that steps 85 px forward during its 8 SF.
- **Attack range** (2026-10-17): melee weapon attacks reach **1 body length (light), 1.5 (medium) and 2 (heavy)** in front of the body: 90, 135 and 180 px. Where the weapon is shorter than that, the attack **steps in** during its SF, and the step stops as soon as the target is inside the hitbox (`stop_in_range`), so it closes the gap but never shoves a target that's already in reach (2026-10-31: a target still sliding from a hit's pushback counts where the slide ends, so a Combo's hit 3 does not stop short of a target about to be pushed out of reach: Dawnfist Wraps' Palm of Dawn whiffed; `tests/test_combo_chain.gd`). Every weapon attack follows it: one that fires a projectile has a melee hitbox reaching the full range (no step), and an area attack's circle reaches 1 body length past the body all around, whatever the button (since 2026-10-24: hitting every side pays for the range). **Size scales the range** (2026-10-24, races): the 90 / 135 / 180 px are a human's; a body of another size (a goblin's 80%, an Elite's 130%) reaches that much more or less, area circles and hitbox widths included (see [races.md](races.md)). Numbers in [balance.md](../content/balance.md#attack-range-2026-10-17).

## Projectiles
- An action can fire a **projectile** on its first AF. It flies along the shooter's facing at its own speed until it hits a fighter, its lifetime ends, or it leaves the arena.
- It hits like an attack, with its action's damage, hitstun, poise and push (along its flight direction). It can be **parried**, and it **passes through** invulnerable fighters (dodge, invulnerable frames, parry immunity).
- **Only the defender freezes** on a projectile hit; the shooter is somewhere else.
- **Every attack has a melee hitbox** (decided 2026-10-16), the kind the gatling uses, during its AF: light, medium, heavy and guard counters, with every weapon. An attack that fires a projectile keeps it (a bow bash, a staff or wand strike) and the projectile gets **its own hitbox** (its radius). The melee hit **starts or continues a gatling**; the projectile itself never does. This is for **attacks only**: a Skill (Special, Super, Ultimate) that fires a projectile **may** also have a melee hitbox, but doesn't have to (the built ones don't). The goal is consistent attacks for an ARPG full of mobs and hordes.
- **An enemy can't be hit twice by the same attack** (decided 2026-10-16): the melee hitbox and the projectile hit a target once between them, whichever connects first; the other passes through. Up close the melee hit lands (and the projectile still flies to the target and ends there, or rests for a few frames if it began on top of it, since 2026-10-24, instead of flying on through the target and replaying the hit); from range only the projectile can. Attacks built to hit several times stay that way: a barrage (`rehit_interval`) re-hits, and a multi-hit projectile (the Scrolls' Illuminated Ray) counts the melee hit as its first and deals the rest, so its hit count and damage don't change up close.

## Multi-Hit Moves, Follow-Ups and Buffs
- **Multi-hit projectiles**: a projectile can hit several times, a set number of frames apart (e.g. a beam), before it's gone.
- **Re-hitting attacks**: during its AF, an attack can hit the same target again every few frames (e.g. a barrage).
- **Follow-up actions**: an action can chain into another one by itself when it ends, at no cost (e.g. a barrage's finishing blow).
- **Movement that stops on contact**: a dash-in move stops where it connects (e.g. a grab).
- **Status effects**: an action can put a status effect on whoever it hits (see Status Effects below).
- **Buffs**: an action can give the attacker a temporary state on contact, with a duration, extra poise defense, cheaper Stamina, and Stamina refills when it starts (e.g. Enraged from the Rage Grab, see [skills.md](skills.md)). Buff timers pause during hitstop like every timer.

## Invulnerable Frames
- Any action can have a window of **invulnerable frames** (a start frame and a count), e.g. a reversal invulnerable during its SF. The dodge's AF and the parry immunity work the same way.

## Push Back and Push In
- **Each attack has its own push**: a distance in pixels along the attacker's facing, spread over a few frames after the hit freeze. **Positive pushes the target back, negative pulls it in.**
- **Push is always relative to the attacker**: along the attacker's facing, whatever the target's position or facing.
- **Push applies on hit and on block, never on parry.** In both cases only when the attack's poise is high enough for the target's rank (it would make the target flinch on hit): if a hit wouldn't push, a block doesn't either. A parry leaves the attacker right in front of the parrier, which makes parries more punishing.
- **No push back on the attacker at walls.** A target pinned against a wall stays in range, so the wall is where big punishes happen.
- **Proposed** Fists values: light pushes back 8 px, the hook (medium) 12 px, and the heavy **pulls in** 10 px. This keeps light → light → light (light, hook, heavy) connecting, and leaves the target at point blank after the heavy for the heavy → light link.

## Defense: Parry and Block (LT)
- **Parry rewards and dual wield (decided and built 2026-10-30)**: a Perfect parry, Stamina back, a stunned attacker, a built-in riposte, Mana and SG, deflected projectiles, a streak of up to 10 with a red aura, and immunity for whatever is cancelled out of a parry replace the older lines below where they differ (in particular, the parrier is immune from the parry until its recovery ends, not for 10 frames after the blockstun). See [parry-and-dual-wield.md](parry-and-dual-wield.md).
- **Parry is the defense of every weapon. Shields and Seals block instead.**
- Defending successfully negates the damage and puts the defender in **blockstun instead of hitstun**, as in fighting games.
- **Parry**: SF, then a **fixed AF window that depends on the weapon**, then RF. During its AF, a parry counts as a block. Costs a fixed amount of Stamina.
  - Example: `2 / 10 / 4`, costing 10 Stamina.
- **A successful parry makes the parrier immune for 10 frames after its blockstun** (a variable), so they can **counter out of the parry**: attacks landing in those frames pass through, and the counter can't be traded. There is **no immunity during the blockstun itself**, so attacks that are safe on parry stay safe. The immunity stays on if the parrier starts an attack, and shows as the same white tint as dodge i-frames.
- **The parry counter** (decided 2026-10-18): for **12 frames after a parry** (5 until 2026-10-28) (counted after the hit freeze; `SimConfig.parry_counter_frames`), the medium attack cancels the parry's blockstun, like the shield's guard counter. It is the weapon's own medium, gatlings like it, and is **invulnerable through its SF** (the parry immunity is cut to its SF), like the guard counter. Any counter out of a parry or a block is invulnerable during its startup.
- **One parry for everyone** (decided 2026-10-30, replaces the Improved and Magic parries of 2026-10-21): every weapon and fighter has the same parry, `2 / 14 / 6`, 10 Stamina, with the same Perfect window; every move can be parried.
- Both are parries like any other: the parry immunity and the parry counter work the same.
- **Block (shields and Seals)**: shields **block instead of parrying** (no parry window). A block is **SF, then AF, then RF**:
  - **AF** is the block's **minimum** length. **Holding the button keeps the block up past it**; letting go starts the RF. Shields have a **heavier RF than a parry**, so dropping a block carelessly is punishable.
  - The block is **directional**: it only stops attacks from the front (the facing and one direction to each side, 3 of the 8 directions; a variable per shield). Hits from the sides or behind land.
  - **The defender can turn while blocking, but not move.**
  - Costs Stamina to start, plus a **flat drain per second** while held past the AF. **Running out of Stamina just drops the shield** into its RF (no guard break).
  - **Blocked hits**: no damage, the attack's blockstun, push only if the hit would have made the defender flinch, no parry immunity. The attacker made contact, so it can still gatling. Later hits during the blockstun are blocked too.
  - **After the blockstun**: still holding goes straight back to blocking; letting go goes into the RF.
  - **Getting out safely: the guard cancel window.** For **5 frames after a blocked hit** (counted after the hit freeze; a variable per shield), the blockstun can be canceled into:
    - **the guard counter** (press the medium attack, LB): the shield's medium attack, **invulnerable through its SF** (10 frames for the Round Shield; data per shield), or
    - **a guard dash** (the dodge).
    Each shield is self-contained: its block carries its counter and its window. Outside the window, LB is the normal shield bash.
  - **The guard counter is the medium attack out of the blockstun**: it gatlings like the medium (LB again → the heavy) and its invulnerability only covers its SF, so the attacker can still **parry the counter** and punish it: blocking doesn't make the defender untouchable.
  - Example (Round Shield): `3 / 10+ / 16`, costing 8 Stamina + 12 per second held past the AF; guard cancel window 5 frames; Shield Counter `10 / 4 / 14`, reaching as far as the Shield Bash (135 px).
- **Holy block (Seals)** (decided 2026-10-21): a Seal blocks instead of parrying, with the Round Shield's block exactly (`3 / 10+ / 16`, 8 Stamina + 12 per second, arc 1, guard cancel 5 frames). Only the look differs: a golden ward of light rises from the block's arc. Its guard counter, the **Holy Counter**, is the Shield Counter's numbers as a holy palm strike (holy scaling).
- **Some shields allow attacking while blocking.** This is why the Ultimate is on RB + LB, which never overlaps with holding block (LT).
- SF, AF and RF of parries and blocks depend on the weapon or shield, and are **not** affected by Speed.
- **Shield trade-off**: a shield gives the safer, sustained block but takes the off-hand slot.

## Hitstop (Hit Freeze)
When an attack makes contact (hit or parry), the fighters freeze for a few frames, like in Street Fighter. It gives hits impact and makes cancels easy to input.
- **The attacker always freezes**, so cancels are always easy to input.
- **The defender freezes only if the attack's poise makes it flinch.** Players always do. A Champion, Elite or Boss ignores the freeze from attacks below its rank, so several players can't freeze-lock a tough enemy in co-op.
- **The hit freeze ladder** (2026-11-11, impact pass, Proposed): the freeze climbs with the size of the blow, in frames: a Combo's first and second hit 6, the third hit (heavy, enders) and the weapon's Unique 10, a Special 12, a Super of 1 bar 16, a Super of 2 or 3 bars 20. A hit that is not the last of a multi-hit Skill keeps at most 4, and an action with no freeze (casts, buffs, heals) stays at 0. The numbers are `tools/hitstop_ladder.json`, read by the generators and `tools/apply_hitstop_ladder.py` (`ActionData.hitstop`, variables). Bosses' own kits, counters, parries and blocks are not on the ladder.
- During the freeze, action timers, hitstun/blockstun and buffer countdowns pause. The fighter who got hit shakes.
- **Button presses during the freeze are kept**, and a cancel (gatling or dodge) comes out on the first frame after it. Because the defender's hitstun is frozen too, a cancel pressed anywhere in the freeze gives the same combo.

## Input Buffer
Like SF6, a button pressed while the character can't act yet is remembered and comes out on the first frame it's allowed. This includes cancels: pressing light again a few frames before a light connects makes the gatling come out as soon as possible.
- **Actions can be pressed up to 4 frames early** (a 5-frame window).
- **The dodge can be pressed up to 7 frames early** (an 8-frame window), like dashes and wakeup reversals in SF6.
- The newest press replaces an older one. Movement is never buffered.
- The direction of a buffered action is read when it starts, not when the button was pressed.
- Both windows are variables.

## Hitstun, Poise and Hyperarmor
- Getting hit causes **hitstun**. Defending causes **blockstun**.
- **Players have no poise.** Hitstun is tuned so poise isn't needed. **Against attacks, a player counts as a Normal-rank enemy**: they flinch and freeze from every hit. This keeps the rules the same in PvP.
- **Poise levels**, from lowest to highest: **light, medium, heavy, super, ultimate**.
  - Attacks: **light = RB**, **medium = LB** (off-hand attack), **heavy = RT**.
  - **Specials**: light, medium or heavy, set per Special.
  - **Supers**: their own level, **super**.
  - **Ultimates**: their own level, **ultimate**.
- **Monsters have 4 poise ranks**. They don't flinch from anything below their rank:

| Monster rank | Flinches from |
|---|---|
| **Normal** | Everything |
| **Champion** | Medium and above |
| **Elite** | Heavy and above |
| **Boss** | Ultimates only |

- **Hyperarmor** is a property of certain attacks, Supers and Ultimates.
- **Invulnerability**: Supers and Ultimates are invulnerable during their **SF**. Ultimates are also invulnerable during their **AF**.

## Cancels
- **On hit**, all attacks, Specials, Supers and Ultimates can be canceled into a **dodge**.
- **Some Specials** can be canceled into **Supers and Ultimates**.
- **Anything can be canceled into the Ultimate**, at any time, **including on whiff**.
- Apart from the Ultimate, **nothing can be canceled on whiff**.
- **Any dodge can be canceled into a Super** (either one), at any point of the dodge. This also makes A + X reliable (see [controls.md](controls.md)).
- **Heavy attacks cancel into Supers** on contact, like into Specials.
- **Dash attacks**: the **medium attack** cancels the **last 10 frames of a dodge** (see [Dodge](#dodge-a)). Even on whiff: the dodge hits nothing.
- **Projectile heavies** (Wand, Staff, Catalyst, bow): their AF is over before the projectile lands, so the projectile's contact (hit or block) opens the cancel into Specials and Supers for the rest of the heavy.
- **A Super or the Ultimate replaces any action still in its SF**: this is the two-button input rule (see [controls.md](controls.md)). The replaced action's Stamina and Special cooldown are given back, since it never came out.

## Combos: Gatlings
Attacks chain into stronger ones by canceling during **any of their AF**, **only on contact** (hit or block, never on whiff):

| From | Can cancel into |
|---|---|
| **Light** (RB) | Medium |
| **Medium** (LB) | Heavy |
| **Heavy** (RT) | Specials, Supers |
| **Anything** | Ultimate |

- **Gatlings are done by repeating the button that started the chain.** During the cancel window, **light, light, light** gives light → medium → heavy, and **medium, medium** gives medium → heavy. These universal chains are the **only animation cancels from one weapon attack into another**. The other cancels are unchanged: heavy → Specials and Supers on contact, anything → Ultimate (even on whiff), and attacks → dodge on hit.
- **Every weapon must gatling on its own**: used alone, its light → medium → heavy chain has to combo. **Dual-wield pairings don't have to**: with a one-handed weapon in each hand, the medium comes from the off hand, and if it's too slow to follow the main hand's light (e.g. a slow off hand next to a fast main hand), that pairing simply doesn't gatling.
- **Any other attack press doesn't cancel.** It's buffered and comes out when the current attack ends, so players can build **manual combos (links)** wherever the frame data allows. On whiff there's no cancel either, so a repeated light is just a new light.
- **Heavy links into light.** A heavy that hits leaves the attacker with enough frame advantage (Fists: +7) for a light (4 SF) to combo, if it's close enough for the light to reach (point blank). From there a new light gatling can start. Lights and mediums don't link (Fists: +2 and +1).
- **Combo counter**: hits that land while the target is still in hitstun count as one combo, shown on screen as "N HITS" on the attacker's side.
- **A gatling keeps the poise of its first attack that hits.** Start with a light and every attack in the chain counts as light. This makes players choose between long combos and staggering tougher enemies.
- **Supers and Ultimates keep their own poise** (super, ultimate) even inside a chain.
- **Every attack after the first in a chain costs 20% more Stamina**, flat (it doesn't stack). The 20% is a variable.

## Dodge (A)
- Dash in one of the 8 directions. The AF are **i-frames**, shown by a **white tint** on the character.
- **The dodge has 0 SF: i-frames start on its very first frame.**
- The dodge's **total length is fixed**. **Dexterity adds AF (i-frames) up to a cap**, and RF is whatever frames remain.
  - Example: 20 frames total. If Dexterity gives 10 AF, RF is 10 (`0 / 10 / 10`).

### Dash attack
Built 2026-10-15 (the user: "the game is a bit slow").
- **The medium attack can be pressed during the last 10 frames of a dodge** (`SimConfig.dash_attack_window_frames`, a variable). It **cancels what is left of the dodge** (its RF, and any of Dexterity's extra i-frames that fall in the window) and **skips its own SF**: it starts on its first AF frame, so its hitbox is out on the frame it comes out. With the default dodge (`0 / 10 / 10`) the window is exactly the dodge's RF.
- The medium's SF movement is skipped with its SF (e.g. the Fists hook's 20 px step): the dodge already carried the fighter in.
- Every weapon's medium works, and dual wielding uses the off hand's medium, as usual. Only the medium: the other buttons still wait for the dodge to end (pressed early, they're buffered like any input; so is the medium, which then comes out as the window opens).
- **It can start a gatling**: it's a medium like any other, so pressing medium again during its AF on contact gives the heavy. It costs the medium's normal Stamina.
- **Proposed**: the 10-frame window (the user's number) applies to every weapon class; the AI uses it (see [Enemy AI](#enemy-ai)).

## Resources

| Resource | Spent by | Recovered by |
|---|---|---|
| **Health** | Taking damage | Regeneration: refills from empty in 60 seconds (`StatRules.health_regen_seconds`, decided 2026-10-27; Stamina 10 s) for a fighter that regenerates |
| **Stamina** | Attacks, dodges, Specials, parries, blocks | Flat regeneration (a variable) |
| **Special cooldowns** (no Mana since 2026-11-26) | Starting a Special sets its slot's cooldown (`ActionData.cooldown_ticks`) | Time; Combo and Unique hits take `cooldown_shave_ticks_per_hit` (6 = 0.1 s) off every running cooldown; Intelligence shortens it when it is set |
| **Super gauge** | Supers (1 bar), Ultimates (3 bars) | Attack damage and Special damage, dealt and (less) taken |

- **Stamina rule**: an action can only start if the character has **enough Stamina for its full cost**, and the **whole cost is paid when the action starts**. The only ongoing cost is the block's per-frame drain.
- **Stamina doesn't regenerate during any frame (SF, AF, RF) of an action that costs Stamina.** Movement, Supers and Ultimates don't stop regeneration.
- **Movement, Supers and Ultimates cost no Stamina**, so a combo can always end with a Super or Ultimate.
- **Special cooldowns** (trinity step 3, 2026-11-26): there is no Mana. Each Special slot has a counter; a Special starts only when its slot's counter is 0 and sets the full cooldown (Mana 20 became 4 s, 40 became 20 s, linear between, rounded to 0.5 s: `tools/gen_cooldowns.py`). A Combo or Unique hit shaves every running cooldown; Special damage does not. Intelligence: cooldown x (1000 - eff(Intelligence) x 3 / 1000) / 1000, when it is set. A Super that replaces a Special in its SF gives its cooldown back. The slot shows a dark sweep while cooling and a flash when ready.

## Status Effects (crowd control)
Built 2026-10-15. **Cut to six on 2026-10-27** (streamlining round 2): Bound became Rooted (75 frames now, not 150), Chilled became Slowed, and Winded and Dazed became Staggered; the **Proposed** mapping, numbers unchanged on the survivors. Every number is **Proposed**. An attack, Skill or projectile can carry a **status effect** that it puts on whoever it **hits** (not on a block or a parry). It's data: a `BuffData` on the action's `hit_status`. A fighter has one status effect at a time; a new one replaces the old one. Status timers pause during hitstop like every timer, and a KO clears the effect.
- **Slow** (Slowed, Staggered): moves and acts slower. Walking speed drops (Slowed: 60%), and attacks and Specials play their SF and RF slower (Slowed: 80% speed: one frame in five is held). Staggered is the heavy hits' version: shorter on speed, longer on walking. AF frames are never stretched, like Speed and speed buffs.
- **Root** (Rooted): can't walk (turning still works). Attacks, Skills and the dodge still work, with their own movement, so a rooted fighter can still escape or fight back. After a root ends, the fighter is **immune to roots** for 90 frames (`SimConfig.root_immunity_frames`), so no one can be kept rooted (PvP).
- **Damage over time** (Burning, Poisoned, Bleeding): a little damage every few frames, after armor. No hitstun, no Super gauge, no Mana. It can KO.
- **Higher ranks shake it off faster**: each rank above Normal cuts the duration by 30% (`SimConfig.status_rank_cut_percent`): Champion 70%, Elite 40%, Boss 10%. Players are Normal rank.
- **Stun** (Stunned, built 2026-11-12, decided by Ricardo, numbers **Proposed**): a hard stop, the fighter can't move or act. It is applied when the poise bar breaks on a fighter not already flinched (the full-bar flinch becomes a stun): it lasts the hit's own hitstun, at least 45 frames (`stun_frames`) and at most 60 (`stun_max_frames`); damage never breaks it; later hits never shorten it but can carry it on with their own hitstun (so a combo goes on). After it the fighter can't be stunned again for 120 frames (`stun_immunity_frames`; the poise break then flinches as before). A boss is never stunned. No Skill gives it. Not a `status_effect`: it is `FighterState.stunned` held in hitstun, so it doesn't replace Burning or Slowed; `stun_frames` 0 switches it off. Chip, stars over the head, popup and Glossary line; the `status_stun` sound is reused.

| Status | Duration | Effect | Archetypes using it (2026-10-16) |
|---|---|---|---|
| Slowed (Slow) | 150 frames | Move 60%, attacks and Specials 80% | Wizard, Assassin, Scholar |
| Staggered (Slow) | 120 frames | Move 50%, attacks and Specials 85% | Barbarian, Ranger, Gladiator, Monk, and the Neutral body Skills |
| Rooted | 75 frames | Can't walk | Wizard, Ranger, Cleric, Crusader, Gladiator, Druid, Assassin, Scholar, Monk |
| Burning | 120 frames | 2 damage every 20 frames (12) | Wizard, Cleric, Crusader, Assassin, Scholar, Monk |
| Poisoned | 300 frames | 1 damage every 15 frames (20) | Druid, Assassin |
| Bleeding | 180 frames | 2 damage every 30 frames (12) | Barbarian, Ranger, Gladiator, Crusader, Druid, Assassin |

Which Skill carries which status is in the Skills' data (`hit_status`); [skill-charts.md](../content/skill-charts.md) scores each one's CC.

The data is in `data/statuses/`. The arena tints a fighter toward the status's color with rising motes, draws a ring at a rooted fighter's feet, and pops up the status name and each tick of damage.

## Damage
The game has **one element**; Skills have an element only as flavor (look and sound, see [damage-types.md](soft-classes/damage-types.md)).

- **Attack damage** comes from weapon attacks (RB, RT, LB). It shaves the Special cooldowns and builds the Super gauge.
- **Special damage** comes from Specials. It scales with the held weapons of the Special's type (a Neutral Special: its own scaling; see Scaling). It shaves no cooldown but does build the Super gauge.
- **Damage taken** from weapon attacks and Specials also builds the target's Super gauge, at half the rate of dealing it (see [skills.md](skills.md#super-gauge-supers-and-ultimates)).
- This creates the loop: **weapon attacks → shorter cooldowns → Specials**.
- **Armor defense** reduces all damage taken (see [equipment-and-loot.md](equipment-and-loot.md)).

## Scaling
- Every weapon, Special, Super and Ultimate scales with stats through **formulas** (not letter grades).
- **Damage scaling is in the game** (reworked 2026-10-14, see [weapons.md](soft-classes/weapons.md#damage-and-scaling-decided-and-built-2026-10-14)). Every weapon has a **base damage** and stat weights for each of its types: `attack = (weapon damage + Strength's flat bonus on Melee weapons' melee hits) × attack percent × (1 + scaling)`, `spell = spell damage × (1 + scaling)`, then armor. Scaling = `Σ effective stat × weight / 10000`: a weight of 100 is +1% damage per effective stat point (after diminishing returns, see [stats.md](soft-classes/stats.md)). Two-handed weapons get +20% scaling.
  - A **weapon attack** deals its percent of its own weapon's damage (when dual wielding, the hand it comes from), with the scaling of the attack's type (by default the weapon's first type).
  - A **Melee or Ranged Skill** is an attack: its percent of the held weapon's damage. A **Magic or Holy Skill** is a spell: its own damage, with the held weapon's scaling of its type. When both hands hold a weapon of the Skill's type, they combine as a **stat-weighted average**. A **Neutral** one has its own damage and scaling (or none).
  - **Projectiles** keep the scaling they were fired with. **Heals** scale like damage.
- The other stat effects are in the game too (2026-10-14, see [stats.md](soft-classes/stats.md)): Strength's flat melee bonus, Intelligence → Mana, Strength → Stamina, Spirit → Super gauge, Carry Weight → carry capacity.
- **Speed** speeds up **attacks and Skills (Specials, Supers, Ultimates)**. It does **not** affect defense (parry, block) or the dash, which stay fixed (Supers and Ultimates joined 2026-11-01). Built like the speed buffs: it skips SF and RF frames only, never AF frames.
- **Dexterity** extends dodge i-frames, up to a cap (see Dodge), and cuts Stamina costs.

## Enemy AI
- **The AI only presses buttons.** It decides a controller input each tick, and the sim applies every rule to it the same way it does to a player: Stamina costs, the input buffer, cancels, poise, hitstop. No AI-only shortcuts, so any fighter can be AI-controlled (this also keeps PvP and co-op symmetric).
- **Behavior is data.** Each enemy has an AI profile with its tunables: spacing, attack weights, cooldown between attacks, combo, parry, dodge and punish chances, reaction time, and Stamina thresholds.
- **Proposed** first behavior (the Brigand):
  - **Approach**: picks an attack by weight, then walks in until the target is within that attack's reach (for an area attack, its circle; for a projectile, how far it flies).
  - **Spacing**: after attacking, waits a random cooldown at a set distance, just outside the player's heavy.
  - **Combos**: on contact, may gatling into the next attack. A heavy that hits may cancel into a Special that reaches (`special_combo_percent`, 0 for the Brigand); with no cancel, it links the hardest weapon attack that still starts within the target's hitstun.
  - **Reactions**: it needs to see an attack's SF for a number of frames (its reaction time) before it can parry or dodge it. Fast attacks can't be reacted to; slow ones (heavies) can. It can also punish a whiffed attack's RF with its fastest attack in range.
  - **Projectiles** (the Versus profile): it may parry or dodge a projectile that will reach it within `projectile_warning_ticks`, and it lines up on one of the 8 lines before firing one.
  - **Dash attacks** (**Proposed**): when picking its next attack, it may **dash in** instead (`dash_in_percent`, 25): it walks in until a dodge toward the target ends with it inside the medium's reach, dodges, then dash attacks. After a sidestep, it may dash attack too (`dash_attack_percent`, 50); planning one, it sidesteps diagonally forward instead of straight aside so the target stays in reach.
  - **Retreat**: below a Stamina threshold, it backs off until it has recovered.
  - **Supers and Ultimate** (when its gauge allows): it may end a heavy that lands with a melee Super, answer an attack it sees coming with a Super (invulnerable during SF) as a reversal, fire a projectile Super from range, use the Ultimate when the target is within its dash, and follow up when its own Super or Ultimate leaves the target in hitstun (the hardest attack that still combos). It picks Supers by what they do (melee or projectile), not by slot.
- Random choices use a seeded random number generator inside the sim, so the AI stays deterministic (rollback-ready).
