# Combat

> **Combat rework (built 2026-10-26):** this document was written for light / medium / heavy attacks, the Gatling and two weapon sets. Normal and Unique attacks, off hands, the poise bar and 2 + 1 + 1 Skills replaced them: where the two differ, [archive/combat-rework.md](archive/combat-rework.md) is right.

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
- It hits like an attack, with its action's damage, poise and push (along its flight direction). It can be **blocked**, and it **passes through** invulnerable fighters (dodge, invulnerable frames, parry immunity).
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
- Any action can have a window of **invulnerable frames** (a start frame and a count), e.g. a reversal invulnerable during its SF. The dodge's AF and the Block's immunity work the same way.

## Push Back and Push In
- **Each attack has its own push**: a distance in pixels along the attacker's facing. **Positive pushes the target back, negative pulls it in.** Push is always relative to the attacker.
- **A hit pushes only when it stuns** (the poise bar fills) and on a target that is already stunned, so finishers keep their knockback. Otherwise nobody is moved. Bosses are never moved.
- **No push back on the attacker at walls.** A target pinned against a wall stays in range.
## Defense: Block (Y with a shield)
**Held again 2026-12-09 (Ricardo: "Tap Y strikes, hold Y blocks"; numbers Proposed).** With a shield weapon Y is two things. The guard goes up the tick Y goes down (the Block action, `2 / 14 / 6`, its last active frame held for as long as Y is held). Y let go within `block_tap_ticks` (10) is a **tap**: the guard ends and the weapon's Unique starts (if its Stamina is there; a press let go the same tick is a tap at once, so is auto combat's and the enemy AI's). Held longer it is a **Block only**; letting go ends it after the recovery. While guarding the fighter **walks at `block_walk_percent` (50)** of walking speed, **Stamina does not refill**, each blocked hit takes Stamina (10 / 20 / 30 as below) and the guard stays up (no blockstun), and a hit the bar cannot pay lands and drops the guard. Starting needs `block_min_stamina`. Block is never automated (auto combat only taps the Unique); the enemy AI holds a guard for `ai_guard_ticks` (16). Tests: `tests/test_held_block.gd`. The older text below, written for the timed window, still holds for the rules it does not name (arc, poise, Super gauge, no Perfect Block).
**Changed 2026-11-26 (trinity step 4a, [roles-and-stats.md](roles-and-stats.md) wins over everything below it in the old text):** nobody parries, and there is no held block. Only a **Shield** defends: with one in hand the **Unique button (Y) is Block** instead of the Unique, and it is today's parry window, `2 / 14 / 6`. During its AF it catches a hit from any direction (a "parry" event internally, the sound and impact code listen for that name). A missed Block's recovery is its only cost: there is no Stamina. A Block negates the hit; the attacker's poise bar takes the hit's poise damage (`block_poise_percent`, 100; a full bar stuns by the ordinary poise rule, never a Boss) and the Super gauge fills by `block_gauge_percent` (50) of the hit's damage; a blocked projectile just disappears. **There is no Perfect Block** (removed 2026-12-03, Ricardo: it doesn't fit the new slow play style), no riposte, no deflect, no streak, no counter cancel. Seals, Catalysts and Bucklers give no block, and LT does nothing until the third Skill (step 4b). The long text below is the history of the parry and the held block; the numbers are `SimConfig.block_*` (3).


## Hitstop (Hit Freeze)
**View only since 2026-12-02 (online combat, step 2).** The sim never freezes anyone on a hit or a block (`sim_hitstop` false). The hit event still carries the frames of the old ladder (a Combo's first two hits 6, the third hit and a Unique 10, a Special 12, a Super 16 to 20, at most 4 on a non-final hit of a multi-hit Skill), and the view (the impact ladder) holds the drawn pose for them, so hits still feel heavy. It never touches the sim. See [online-combat.md](online-combat.md).

## Input Buffer
Like SF6, a button pressed while the character can't act yet is remembered and comes out on the first frame it's allowed. This includes cancels: pressing light again a few frames before a light connects makes the gatling come out as soon as possible.
- **Actions can be pressed up to 4 frames early** (a 5-frame window).
- **The dodge can be pressed up to 7 frames early** (an 8-frame window), like dashes and wakeup reversals in SF6.
- The newest press replaces an older one. Movement is never buffered.
- The direction of a buffered action is read when it starts, not when the button was pressed.
- Both windows are variables.

## Stun, Poise and Hyperarmor
**Changed 2026-12-02 (online combat, step 2).** A hit never flinches anyone by itself. It deals damage and **poise damage**. The only stop from hits is the **poise bar**: when it fills, the fighter is **Stunned** and the bar empties. Players and monsters follow the same rule, only the numbers differ (all in `data/sim_config.tres`):

| Fighter | Poise bar | Stun | Immune afterwards |
|---|---|---|---|
| Player | 300 | 90 frames | 360 frames |
| Grunt (Normal) | 70 | 30 frames (the "stagger") | none |
| Champion | 200 | 120 frames | 240 frames |
| Elite | 400 | 150 frames | 360 frames |
| Boss | 300 | never stunned or moved | |

- A Grunt breaks on one medium or two lights, so Grunts stay fodder. While immune the bar does not fill.
- **Poise damage** comes from the attack's poise level (light, medium, heavy, super; the levels are now only the numbers of poise damage, nothing flinches below a rank). A Perfect Block stuns through the same function and immunity.
- **Hyperarmor** keeps only its damage reduction (and still blocks the stun).
- **Control Skills** (Stun, Root, Slow, Knockback, Interrupt) stop a fighter on purpose; see [Status Effects](#status-effects-crowd-control).
- **Invulnerability**: Supers are invulnerable during their **SF**.
- **No per-action hitstun or blockstun** (removed 2026-12-03, Ricardo: "Remove it"). A hit never stops anyone; a fighter is **Stunned** only by a full poise bar or a control Skill. The one other stop is the blocker's short pause after a Block, a single number for every attack, `SimConfig.block_stun_frames` (14, **Proposed**). The `ActionData.hitstun` and `blockstun` fields, the "Hitstun" stat line, the Stagger Survivor card, the Concussion gear attribute (kept as a retired kind) and the tree effect "hitstun" (its nodes now give damage) are gone. The star chart's Hitstun axis and the weapon chart's gatling check still show old stored values; see the Coherence review in [todo.md](../todo.md).

## Casting on release
Skills start on the tick their button is let go (`SimInput.*_held`, `CombatSim._cast_releases`); a press from the AI or auto combat still casts at once. Held past `cast_tap_ticks` the held direction aims the cast, and a single-target heal lands on the ally nearest that direction (`heal_target_of`, the attack lock's cosine rule), on the caster with no direction.

## Cast times
Strong spells, heals and shots have a cast time: the Skill's startup, shown as a bar over the head. The caster walks at half speed, a dodge cancels the cast for free, a hit does not stop it, only an Interrupt Skill (one per class) or a Stun does, and the Skill is then locked for 3 s. See [online-combat.md](online-combat.md#cast-times).

## Painted enemy attacks
A monster's heavy, Unique and Skills wind up for at least 36 frames (0.6 s) and paint their hit shape on the ground, filling as the wind-up runs out; light and medium swings stay quick and small. Bosses keep their own telegraphs. See [online-combat.md](online-combat.md#enemy-attacks).

## Cancels
**Changed 2026-12-02 (online combat, step 2):** no cancel waits for a hit.
- **Dodge cancels any recovery** and costs its Stamina. A dodge also cancels a CAST (its Mana and cooldown come back) or ends a CHANNEL.
- **A Skill (Special or Super) pressed during any action is queued** for `skill_queue_frames` (24, 0.4 s) and starts when the action ends. The queue never waits for a hit.
- **A Super replaces any action still in its SF**: this is the two-button input rule (see [controls.md](controls.md)). The replaced action's Mana and cooldown are given back, since it never came out.
- **Dash attacks**: the **medium attack** cancels the **last 10 frames of a dodge** (see [Dodge](#dodge-b)), even on whiff.

## Combos: Gatlings
Attacks chain into stronger ones by canceling during **any of their AF**, **whether or not the last hit landed** (since 2026-12-02):

| From | Can cancel into |
|---|---|
| **Light** (RB) | Medium |
| **Medium** (LB) | Heavy |
| **Heavy** (RT) | Specials, Supers |
| **Anything** | Ultimate |

- **Gatlings are done by repeating the button that started the chain.** During the cancel window, **light, light, light** gives light → medium → heavy, and **medium, medium** gives medium → heavy. These universal chains are the **only animation cancels from one weapon attack into another**. The other cancels are unchanged: heavy → Specials and Supers on contact, anything → Ultimate (even on whiff), and attacks → dodge on hit.
- **Every weapon must gatling on its own**: used alone, its light → medium → heavy chain has to combo. **Dual-wield pairings don't have to**: with a one-handed weapon in each hand, the medium comes from the off hand, and if it's too slow to follow the main hand's light (e.g. a slow off hand next to a fast main hand), that pairing simply doesn't gatling.
- **Any other attack press doesn't cancel.** It's buffered and comes out when the current attack ends.
- **Heavy links into light.** A heavy that hits leaves the attacker with enough frame advantage (Fists: +7) for a light (4 SF) to combo, if it's close enough for the light to reach (point blank). From there a new light gatling can start. Lights and mediums don't link (Fists: +2 and +1).
- **Combo counter**: hits that land within a short time of each other count as one combo, shown on screen as "N HITS" on the attacker's side.
- **A gatling keeps the poise of its first attack that hits.** Start with a light and every attack in the chain counts as light. This makes players choose between long combos and staggering tougher enemies.
- **Supers and Ultimates keep their own poise** (super, ultimate) even inside a chain.
- **Attacks cost nothing** (no Stamina since 2026-11-26): only their frames limit a chain.

## Dodge (B)
**Stamina (2026-12-09, numbers Proposed):** the dodge costs **25 Stamina**, paid when it starts (`ActionData.stamina_cost` on `data/actions/dodge.tres`; a race or buff with a dodge percent cuts the cost by it). The bar must hold the whole cost. The dodge charges (2026-11-26) are gone; every effect that gave a charge back now gives a dodge's Stamina back (Gladiator Skirmisher 4-piece, Drumbeat), a share of the bar (`refill_dodge_percent` buffs) or fills the bar (Training Room, restock, rise).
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
| **Stamina** (back 2026-12-09, numbers Proposed) | A dodge (25), a weapon Unique (10 to 45: each family's signature Unique has its own cost, see [weapon-customization.md](weapon-customization.md#signature-uniques); the alternative Uniques cost 35) and Block (see below); `ActionData.stamina_cost`, paid at the start | Time only: a share of the bar, empty to full in 8 s (`StatRules.stamina_regen_seconds`), and not while the fighter is in an action that cost Stamina; hits give none. Base 100 (`StatRules.stamina_base`) and 2 more per point of Agility (`stamina_per_point`). |
| **Mana** (back 2026-12-03, numbers Proposed) | Every Special costs it (`ActionData.mana_cost`, 20 to 40; the old cooldown line run backwards: 4 s = 20, 20 s = 40, `tools/gen_mana_costs.py`) | Combo and Unique damage dealt (`SimConfig.mana_gain_percent` 100% of the damage; Special and Super damage restores none) and time: a share of the bar, empty to full in 30 s (`StatRules.mana_regen_seconds`). Max Mana: 100 + 1 a level + 4 per effective Intelligence point; Intelligence does nothing else for Mana (no faster refill, no more from hits). A control Special (Stun, Root, Knockback, Interrupt) also keeps a flat cooldown (`cooldown_ticks`: Stun 8 s, the rest 6 s) |
| **Super gauge** | Supers (1 to 3 bars) | Attack damage and Special damage, dealt and (less) taken |

> The old Stamina rule (every attack cost it) is in [archive/combat-retired.md](archive/combat-retired.md); the 2026-12-09 Stamina is a new, small rule: only the dodge, the Unique and Block pay it.

- **Signature Uniques** (2026-12-09, Proposed; [weapon-customization.md](weapon-customization.md#signature-uniques)): 16 weapon families have one default Unique with a rule of its own (a Slowing crack, a held beam, a chain, a pierce, stuck knives, a pillar that hurts and heals, a heal from damage, a skewer that drags, holy fire on the ground, a Rooting charge, a blink behind the target, a back stab, a guard of pages, verses, a held flurry, a pull). A **held** Unique (Staff, Wraps, Litany) stays on its active frames while Y is held, takes Stamina a second, and a tap, auto combat or the enemy AI hold it a fixed time (`sig_hold_min`); the rules are `SignatureRules`, every number is `ActionData` data, and a boss is never dragged, rooted or pulled by them.
- **Stamina** (2026-12-09, Proposed): `CombatSim.stamina_cost_milli` mirrors the Mana rule. An action starts only when the bar holds its whole cost (`can_start`), the cost is paid at the start, and it is given back when a Super replaces the action in its startup or a dodge cancels a cast. **Bosses and gods are tireless** (`FighterStats.is_tireless`, true for every boss, or the `tireless` flag): they pay nothing, so their kits never stall. Grunts, Champions, Elites and Race Fighters pay like players, and the enemy AI checks the bar before it picks a dodge, a Block or a Unique. Auto combat presses the Unique by itself only above half the bar (`StatRules.auto_unique_min_stamina_percent`), so a manual dodge always has room. The Precision amplifier on damage and heals is deleted: Agility (the stat once named Precision, key `dexterity`) now grows Ranged damage and the Stamina bar.
- **Block costs Stamina**: starting it needs `block_min_stamina` (10); each blocked hit takes Stamina by the attacker's action: 10 for a Combo hit, 20 for a Unique or heavy hit, 30 for a Special, a Super or any boss move (`block_stamina_combo`, `block_stamina_unique`, `block_stamina_skill`). If the bar cannot pay, the hit is not blocked and lands.

- **Mana** (back 2026-12-03, numbers Proposed; trinity step 3's cooldowns are reversed): a Special starts only when the bar holds its cost and, for a control Special, its slot's cooldown counter is 0. The cost is paid when it starts (cut by Focus attributes and the Hex Siphon unique, then by a cost buff). The bar refills from Combo and Unique damage, from time (a percent of the bar a second, so a bigger bar refills more points; nothing speeds it but a Survivor run's recovery boon and a buff with a cooldown cut), from Mana potions (40% of the bar) and from the Venom Hex unique. Intelligence only makes the bar bigger: the refill, the gain from hits (measured with Intelligence taken out of the damage) and the costs ignore it. Control Specials (a Special that puts Stun or Root on a hit, Interrupts, or pushes 80 px or more) cost Mana and also wait on a flat cooldown that nothing shortens. A Super that replaces a Special in its SF, or a dodge out of its CAST, gives back the Mana and the cooldown. Supers never cost Mana. Race: `mana_percent` scales the bar. Tests `tests/test_mana.gd`, `tests/test_cooldowns.gd`.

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

- **Attack damage** comes from weapon attacks (RB, RT, LB). It refills Mana and builds the Super gauge.
- **Special damage** comes from Specials. It scales with the held weapons of the Special's type (a Neutral Special: its own scaling; see Scaling). It refills no Mana but does build the Super gauge.
- **Damage taken** from weapon attacks and Specials also builds the target's Super gauge, at half the rate of dealing it (see [skills.md](skills.md#super-gauge-supers-and-ultimates)).
- This creates the loop: **weapon attacks → Mana → Specials** (hit, hit, Special, hit, Special).
- **Armor defense** reduces all damage taken (see [equipment-and-loot.md](equipment-and-loot.md)).

## Scaling
- Every weapon, Special, Super and Ultimate scales with stats through **formulas** (not letter grades).
- **Damage scaling is in the game** (reworked 2026-10-14, see [weapons.md](soft-classes/weapons.md#damage-and-scaling-decided-and-built-2026-10-14)). Every weapon has a **base damage** and stat weights for each of its types: `attack = (weapon damage + Strength's flat bonus on Melee weapons' melee hits) × attack percent × (1 + scaling)`, `spell = spell damage × (1 + scaling)`, then armor. Scaling = `Σ effective stat × weight / 10000`: a weight of 100 is +1% damage per effective stat point (after diminishing returns, see [stats.md](soft-classes/stats.md)). Two-handed weapons get +20% scaling.
  - A **weapon attack** deals its percent of its own weapon's damage (when dual wielding, the hand it comes from), with the scaling of the attack's type (by default the weapon's first type).
  - A **Melee or Ranged Skill** is an attack: its percent of the held weapon's damage. A **Magic or Holy Skill** is a spell: its own damage, with the held weapon's scaling of its type. When both hands hold a weapon of the Skill's type, they combine as a **stat-weighted average**. A **Neutral** one has its own damage and scaling (or none).
  - **Projectiles** keep the scaling they were fired with. **Heals** scale like damage.
- The other stat effects are in the game too (2026-10-14, see [stats.md](soft-classes/stats.md)): Strength's flat melee bonus, Intelligence → max Mana, Spirit → Super gauge, Carry Weight → carry capacity.
- **Speed** speeds up **attacks and Skills (Specials, Supers)**. It does **not** affect defense (block) or the dash, which stay fixed (Supers and Ultimates joined 2026-11-01). Built like the speed buffs: it skips SF and RF frames only, never AF frames.
- **Agility** (key `dexterity`) extends dodge i-frames, up to a cap (see Dodge), and makes the Stamina bar bigger (+2 a point).

## Enemy AI
- **Threat (built 2026-11-26, Proposed numbers, SimConfig)**: every monster keeps threat per fighter. Each hit adds its damage times its poise damage (over `threat_poise_unit` 100: a heavy hit makes its own damage; Ricardo, 2026-11-27), a heal on an ally 50% on every monster already fighting; a shield in hand makes x2; it fades 10% a second. A monster in a fight goes for the highest threat (the first pull keeps the aggro range rule); a new target must beat the current by 110%. A taunt (`ActionData.taunt_ticks`: War Stomp, Primal Roar, Vow of the Martyr, Arena Champion) puts the taunter at the top plus 10% and holds the monster on them. Bosses follow threat too. It only picks whom the AI targets, so the sim stays symmetric. Bosses made for a party of 3+ hit 10% harder per player past 2.
- **The AI only presses buttons.** It decides a controller input each tick, and the sim applies every rule to it the same way it does to a player: Stamina costs, the input buffer, cancels, poise, hitstop. No AI-only shortcuts, so any fighter can be AI-controlled (this also keeps PvP and co-op symmetric).
- **Behavior is data.** Each enemy has an AI profile with its tunables: spacing, attack weights, cooldown between attacks, combo, block, dodge and punish chances, reaction time, and Stamina thresholds.
- **Proposed** first behavior (the Brigand):
  - **Approach**: picks an attack by weight, then walks in until the target is within that attack's reach (for an area attack, its circle; for a projectile, how far it flies).
  - **Spacing**: after attacking, waits a random cooldown at a set distance, just outside the player's heavy.
  - **Combos**: on contact, may gatling into the next attack. A heavy that hits may cancel into a Special that reaches (`special_combo_percent`, 0 for the Brigand); with no cancel, it links the hardest weapon attack that still starts within the target's hitstun.
  - **Reactions**: it needs to see an attack's SF for a number of frames (its reaction time) before it can Block or dodge it. Fast attacks can't be reacted to; slow ones (heavies) can. It can also punish a whiffed attack's RF with its fastest attack in range.
  - **Projectiles** (the Versus profile): it may Block or dodge a projectile that will reach it within `projectile_warning_ticks`, and it lines up on one of the 8 lines before firing one.
  - **Dash attacks** (**Proposed**): when picking its next attack, it may **dash in** instead (`dash_in_percent`, 25): it walks in until a dodge toward the target ends with it inside the medium's reach, dodges, then dash attacks. After a sidestep, it may dash attack too (`dash_attack_percent`, 50); planning one, it sidesteps diagonally forward instead of straight aside so the target stays in reach.
  - **Retreat**: after an attack string (`retreat_after_string_ticks` of attacking, default 60; 0 = never) it backs off for `retreat_ticks`. It blocks where its profile parries only with a shield, otherwise it dodges.
  - **Supers and Ultimate** (when its gauge allows): it may end a heavy that lands with a melee Super, answer an attack it sees coming with a Super (invulnerable during SF) as a reversal, fire a projectile Super from range, use the Ultimate when the target is within its dash, and follow up when its own Super or Ultimate leaves the target in hitstun (the hardest attack that still combos). It picks Supers by what they do (melee or projectile), not by slot.
- Random choices use a seeded random number generator inside the sim, so the AI stays deterministic (rollback-ready).
