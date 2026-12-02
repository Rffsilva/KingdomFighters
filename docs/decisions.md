# Decisions, Open Questions and Later

## Open Questions
- **Which built ladders does the horizontal pitch change?** (2026-12-02, [overview.md](design/overview.md#the-pitch-decided-2026-12-02)) "Some depth but not infinite progression" sits against the Deep's rising Depths, the weekly Depth board and gear +1 to +12. Not asked yet; nothing changes until Ricardo says.
- **What is the long-term hook after level 30?** (2026-11-11, gameplay review) [overview.md](design/overview.md)'s pillars (drafted builds, a mentoring family, loss on death) are no longer in the game.
- **Soft class system**: each file in [design/soft-classes/](design/soft-classes/README.md) ends with its open questions, including a list of questions for every weapon in [weapons.md](design/soft-classes/weapons.md).
- **Weapon types**: should arrows and magic bolts start a gatling on hit (today only melee contact does)? Should a weapon have a stat requirement to wield? (The other stat effects are in the sim since 2026-10-14.)
- **After the balancing pass** (2026-10-14): Health went up about 4× but move damage didn't, so flat heals (Heal: 20) and Health regeneration (1 per second) now matter much less. Scale them up too? The Brigand (level 1, 120 Health) and the training dummy kept their Health. In the AI sim, the Wizard deals about half the Barbarian's damage, so the Wizard mirror runs long (73 s) and the Barbarian wins about 3 in 4: buff the Wizard's damage, or wait for human play (the AI doesn't kite or zone)?
- **Enforcing Skill requirements**: the requirements are set and shown, but the sim lets any fighter use any Skill. Should the sim refuse a Skill whose requirements aren't met (symmetric for every fighter), or should only the menus and the roguelike offers check them?
- **Skill design guide**: the budget targets per category (and see the 2026-10-16 Skill review for what to do about the gaps), see [skill-design-guide.md](design/skill-design-guide.md#open-questions).

- **Races** (2026-10-24, built first pass): should Skills' projectiles scale with Size (flight, radius, where they start)? Today only melee reach, areas and hitbox widths do. Should soldiers (no Mana, no Spirit) be able to use any Skill, or none (built: none)? Should Elites keep Grunt-style flinching from lights (built: heavies and up)? Which race is next, and what are the Fighters' archetypes per race?
- **Itemization** (2026-10-25): the Proposed tier ladder numbers (weapon base and scaling, armor values and weights), the Chaos odds per extra jewel, and whether Salvage is locked from +10 too (answered 2026-10-25: it isn't, with a warning). Gear drops in the chests and gems each have their own thread.

## Later

- **Difficulty modes in a dungeon** (parked 2026-11-13, Ricardo: "For now lets keep the game at a single difficulty. No medium or hardcore"): Medium (x150%, a fall leaves the worn gear in the dungeon until it is won) and Hardcore (x200%, permadeath), designed in [design/overview.md](design/overview.md#death-and-difficulty), [design/experience.md](design/experience.md) and [design/loot-drops.md](design/loot-drops.md#difficulty). `DungeonRun.mode` and the chest roller's difficulty argument stay in code, always Easy.
- **Unique items** (later development; decided 2026-11-06: they drop only from bosses, see the boss uniques): dropped by **Champion and Elite monsters** instead of being an equipped item with its own button. Questions for when we build it: what they do (special powers, temporary buffs), how they're used without a button (on pickup, or another input), and whether they last only for the mission.
- **Dual wielding bonus**: an advantage for dual wielding, e.g. +20% damage when a weapon is dual wielded.
- **Potions**: designed as baselines on 2026-10-25, see [design/loot-drops.md](design/loot-drops.md#potions-first-to-build); to build.
- **Perfect parry / block**: a bonus for defending within the first few AF.
- **Family skill tree**, leveled across all family members.
- **PvP**, and **large multiplayer modes** (battlefields, wars): 8 players, then 16.
- **Story**, **training**, **tournaments**, **reputation**.
- Map details (Select button).
- Seeing other players' castles in a multiplayer lobby.
- Content lists: weapon types, Specials, Supers, Ultimates, enemies, bosses, enchants.
- **Our own TURN relay for Online Versus** (parked 2026-10-15: the Cloudflare free plan has no TURN). Only if players report they can't connect. A login Worker and the game hook are ready in closed PR #68; they need a TURN provider (e.g. Metered's free tier, or a paid Cloudflare plan).

## Decisions Log
The dated log is split by month in [decisions/](decisions/) (`2026-10.md`, `2026-11.md`, ...) since 2026-11-12, because the single file had grown to 337 KB.
- **To add an entry**: append one line to this month's file without reading it: `cat >> docs/decisions/$(date +%Y-%m).md <<'EOF'` ... `EOF`. Format: `- **<date> (<who>): <title>.** <what was decided and why>`. Links are relative to `docs/decisions/` (`../design/x.md`).
- **To find a decision**: `grep -n -i "<words>" docs/decisions/*.md | cut -c1-240`, then read that line.
