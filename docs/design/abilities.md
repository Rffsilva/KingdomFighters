# Skills, Supers and Ultimates

## Loadout
- Each character equips **3 Skills** (X, B, Y), **2 Supers** (A + X, B + Y) and **1 Ultimate** (RB + LB).

## Acquisition (roguelike offers)
- At each unlock, the player is **offered 3 random choices and picks 1** (3 is a variable). Offers are drawn from a pool, and each option's chance to appear comes from a **formula based on the character's stats**.

| Unlock | Every | Total by level 60 | Rerolls (whole character life) |
|---|---|---|---|
| **Skill** | 3 levels | 20 | 5 |
| **Super** | 5 levels | 12 | 2 |
| **Ultimate** | 10 levels | 6 | 1 |

## Mentoring
- Each character can **be mentored once** (a variable). Mentoring makes a **specific Skill, Super or Ultimate appear** in the student's next offer of that type.
- Mentors can only pass on **Skills, Supers and Ultimates they unlocked themselves**.
- Kept flexible on purpose. Idea: a **family trait** that grants one extra mentorship.

## Skills (X / B / Y)
- Cost Mana and Stamina. Deal Skill damage.
- Poise level: light, medium or heavy, set per Skill.
- Scope: action-RPG abilities plus fighting-game special moves. Examples: Fireball, Firestorm, Freeze Target, Decimation Strike, Whirlwind Strike, Teleport, Summon Demon.
- Skills are Actions like everything else (SF / AF / RF) and follow the same rules: Stamina, buffer, cancels, poise, push. **A heavy attack cancels into a Skill on contact**, and the Skill continues the chain (its poise and the +20% Stamina).
- Skills can **move the character**, **pass through enemies**, fire **projectiles**, and have **invulnerable frames**.

### First Skills (prototype)
In the prototype the player has these on X, B and Y (keys 1, 2, 3). Numbers are a first pass.

| Skill | Button | SF / AF / RF | Mana | Stamina | Damage | Poise | What it does |
|---|---|---|---|---|---|---|---|
| **Fireball** | X | 14 / 2 / 16 | 25 | 10 | 10 | Light | Fires a projectile on its first AF (330 px/s, 100 frames). Parried like any attack, passes through dodges. |
| **Lightning Dash** | B | 6 / 12 / 14 | 30 | 15 | 12 | Medium | Dashes a fixed 132 px **through** enemies, hitting on the way. Long hitstun (34): turn around and link a light if the dash ends close enough. |
| **Dragon Punch** | Y | 3 / 8 / 40 | 35 | 18 | 26 | Heavy | Fast reversal, **invulnerable during its SF**. Big knockback (90 px). Huge RF: punishable even on hit. |

## Special Gauge, Supers and Ultimates
- The gauge has **3 bars**, like Street Fighter's super meter. Filled by attack and Skill damage.
- **Supers** (A + X, B + Y) cost **1 bar**. **Ultimates** (RB + LB) cost **3 bars**. Neither costs Stamina.
- Supers have **super** poise and are invulnerable during SF. Ultimates have **ultimate** poise and are invulnerable during SF and AF. Only Ultimates make Bosses flinch.
- Extravagant, game-changing moves. Examples:
  - **Demon Install**: a temporary transformation or power-up state.
  - **Time Warp**: rewind to 5 seconds ago, recovering all health and mana spent since then.
