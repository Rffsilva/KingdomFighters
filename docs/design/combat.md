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

## Defense: Block (Y with a shield)
**Changed 2026-11-26 (trinity step 4a, [roles-and-stats.md](roles-and-stats.md) wins over everything below it in the old text):** nobody parries, and there is no held block. Only a **Shield** defends: with one in hand the **Unique button (Y) is Block** instead of the Unique, and it is today's parry window, `2 / 14 / 6`. During its AF it catches a hit from any direction (a Block event, the old "parry" internally). A missed Block's recovery is its only cost: there is no Stamina. A Block that catches the hit in its first `perfect_parry_frames` (5) active frames is a **Perfect Block**: the attacker is stunned (not a Boss), the attacker's poise bar takes the hit's poise damage, the next hit deals more (riposte), the Super gauge fills, a projectile flies back, and a streak of Perfect Blocks grows an aura. After a Block the Combo, a Special, the Super or a dodge cancel the blockstun (immune through the cancelled move's SF and AF). Seals, Catalysts and Bucklers give no block, and LT does nothing until the third Skill (step 4b). The long text below is the history of the parry and the held block; the numbers of the rewards (`SimConfig.parry_*`) are the Perfect Block's.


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

- **Threat (built 2026-11-26, Proposed numbers, SimConfig)**: every monster keeps threat per fighter. Poise damage dealt adds 100%, plain damage 25%, a heal on an ally 50% on every monster already fighting; a shield in hand makes x2; it fades 10% a second. A monster in a fight goes for the highest threat (the first pull keeps the aggro range rule); a new target must beat the current by 110%. A taunt (`ActionData.taunt_ticks`: War Stomp, Primal Roar, Vow of the Martyr, Arena Champion) puts the taunter at the top plus 10% and holds the monster on them. Bosses follow threat too. It only picks whom the AI targets, so the sim stays symmetric. Bosses made for a party of 3+ hit 10% harder per player past 2.
- **The AI only presses buttons.** It decides a controller input each tick, and the sim applies every rule to it the same way it does to a player: Stamina costs, the input buffer, cancels, poise, hitstop. No AI-only shortcuts, so any fighter can be AI-controlled (this also keeps PvP and co-op symmetric).
- **Behavior is data.** Each enemy has an AI profile with its tunables: spacing, attack weights, cooldown between attacks, combo, parry, dodge and punish chances, reaction time, and Stamina thresholds.
- **Proposed** first behavior (the Brigand):
  - **Approach**: picks an attack by weight, then walks in until the target is within that attack's reach (for an area attack, its circle; for a projectile, how far it flies).
  - **Spacing**: after attacking, waits a random cooldown at a set distance, just outside the player's heavy.
  - **Combos**: on contact, may gatling into the next attack. A heavy that hits may cancel into a Special that reaches (`special_combo_percent`, 0 for the Brigand); with no cancel, it links the hardest weapon attack that still starts within the target's hitstun.
  - **Reactions**: it needs to see an attack's SF for a number of frames (its reaction time) before it can parry or dodge it. Fast attacks can't be reacted to; slow ones (heavies) can. It can also punish a whiffed attack's RF with its fastest attack in range.
  - **Projectiles** (the Versus profile): it may parry or dodge a projectile that will reach it within `projectile_warning_ticks`, and it lines up on one of the 8 lines before firing one.
  - **Dash attacks** (**Proposed**): when picking its next attack, it may **dash in** instead (`dash_in_percent`, 25): it walks in until a dodge toward the target ends with it inside the medium's reach, dodges, then dash attacks. After a sidestep, it may dash attack too (`dash_attack_percent`, 50); planning one, it sidesteps diagonally forward instead of straight aside so the target stays in reach.
  - **Retreat**: after an attack string (`retreat_after_string_ticks` of attacking, default 60; 0 = never) it backs off for `retreat_ticks`. It blocks where its profile parries only with a shield, otherwise it dodges.
  - **Supers and Ultimate** (when its gauge allows): it may end a heavy that lands with a melee Super, answer an attack it sees coming with a Super (invulnerable during SF) as a reversal, fire a projectile Super from range, use the Ultimate when the target is within its dash, and follow up when its own Super or Ultimate leaves the target in hitstun (the hardest attack that still combos). It picks Supers by what they do (melee or projectile), not by slot.
- Random choices use a seeded random number generator inside the sim, so the AI stays deterministic (rollback-ready).
