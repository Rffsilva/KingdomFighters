# Weapon attack design

> **Combat rework (built 2026-10-26):** this document was written for light / medium / heavy attacks, the Gatling and two weapon sets. Normal and Unique attacks, off hands, the poise bar and 2 + 1 + 1 Skills replaced them: where the two differ, [archive/combat-rework.md](archive/combat-rework.md) is right.

The philosophy behind every weapon attack (light, medium and heavy) in Kingdom Fighters, written by the user (2026-10-21): what the attacks are for, how they are balanced and what they try to achieve. The scores of the built weapons are in [weapon-charts.md](../content/weapon-charts.md); the Skills have their own [design guide](skill-design-guide.md).

## What weapon attacks are for

- Weapon attacks are the **bread and butter** of the combat: every character uses them against mobs and players alike, so every weapon has to deal with **1 on 1 fights and with groups of smaller enemies**.
- The game should feel **a bit slower than a fighting game**: fighting game frame data is the reference for speed, adjusted as we go.
- **No light, medium or heavy should be really slow**, since some mobs ask for a specific button.
- **Every attack has a joint (melee) hitbox**; ranged attacks also have a disjointed one (the projectile). **No enemy can be hit twice by the same weapon attack.** That keeps gatlings smooth and lets every weapon's melee hitbox damage a group of mobs. (Already the rule since 2026-10-16, see [combat.md](combat.md).)
- **Reach** (changed 2026-10-28, Ricardo: "Combo buttons should be melee", the first hit about 1.5 body widths): the three Combo hits are all **melee**. Hit 1 reaches about **72 px** past the body (hitbox plus step-in), hits 2 and 3 about **100** and **130** (`tools/gen_combo_reach.py`: small weapons 60 / 85 / 110, long ones 85 / 115 / 150 and a frame slower to recover; a hitbox is also kept within what the weapon is drawn to reach, `tests/test_animation_hitbox.gd`). Anything ranged is a Unique or a Skill. Kept ranged on purpose: the soldiers' Bone Bow and Scrap Bow (enemy archers) and the Shuriken, Chakram and Kunai (no Unique to carry a throw). A race's size scales reach, see [races.md](races.md). It was 90 / 135 / 180 px (1, 1.5 and 2 body lengths) from 2026-10-17 to 2026-10-28.
- **Light, medium and heavy go up in SF and/or RF**: the stronger the attack, the more committal.
- **A gatling cancels the current attack's AF and RF, not the next attack's SF** (the document: "we can make gatling cancel the RF and SF"; skipping the SF was built on 2026-10-21 and taken out the same day, the user did not like it): the chained attack plays its whole SF, so each weapon's hitstun has to cover the next attack's SF (see [combat.md](combat.md#combos-gatlings)).

## The weapon attack star chart

Every attack is charted on an octagon with 8 axes. The sum of its points is the attack's **budget**. **Every button has a bigger budget than the one before** (the document's example: light around 40, medium around 70, heavy around 100; example numbers). Within a weapon type the chart can lean toward some axes, but every weapon should still handle several kinds of situations.

- **Displacement**: pulling enemies in or pushing them out: melee weapons keeping enemies close or grouping them, or pushing enemies away to stay safe.
- **Reach**: how far the attack travels: 1, 1.5 and 2 body lengths for melee attacks, more for ranged, Magic and Holy attacks whose projectiles fly farther. It also counts how far the character moves during the attack.
- **Area**: how much space the attack covers: a big weapon sweep or a blast is high, an arrow low.
- **Hitstun**: how long the enemy is stunned after the hit.
- **SF** (startup): fewer is better; the fewer, the more reactive the attack feels.
- **AF** (active): more is better, up to a point; it makes the attack feel persistent and catches rolls and enemies walking in.
- **RF** (recovery): fewer is better; it tells how long you stay vulnerable after the attack.
- **Damage**: a percent of the weapon's base damage; usually lights deal the least, heavies the most.

## Scoring (Proposed, 2026-10-21)

`tools/weapon_chart.py` scores every built attack from its data, each axis **0 to 20** (so the document's budgets fit on 8 axes), and flags the rules above. The scales and budget targets are at the top of the script and in [weapon-charts.md](../content/weapon-charts.md). On this scale, where faster attacks score more on SF and RF, the built weapons sit around light **62**, medium **78** and heavy **88**: those are the targets, within 10%.

The chart judges **variety and outliers**; the battle tests judge **power** (as for Skills): `tools/weapon_sim.gd` plays every move set against every other with weapon attacks only, at the same base damage, and times how fast each clears a pack of mobs (see [balance.md](../content/balance.md#weapon-attacks-battle-test)).
