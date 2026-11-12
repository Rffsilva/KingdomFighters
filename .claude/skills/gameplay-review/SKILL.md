---
name: gameplay-review
description: A full review of Kingdom Fighters' game loop and progression - map how the courtyard, dungeons, the Open World, Survivor mode, gear, Skills, quests and gold feed each other, measure what each outing pays with tools/pacing_sim.gd, and find where the game is boring, confusing, grindy, dead-ended or unrewarding, then report ranked findings and recommendations as a doc and wait for Ricardo's green light. Use when Ricardo asks for a gameplay, game loop, progression, pacing, economy or endgame review, or asks why leveling, loot or gold feels off.
---

# Gameplay review

The art and sound reviews look at how the game looks and sounds; this one looks at what a player does from level 1 to 30 and after, and whether each step leads to the next. It is read and measure first: **report, then wait for the green light** (Ricardo's art-director rule). Fix only bugs (a rule the code breaks against its own doc or test); never tune a number here, that is [balance-pass](../balance-pass/SKILL.md) and only when he asks. The first review is https://claude.ai/artifact/LEe3bV56Bdnud9nocXqvmD (2026-11-11); its pacing numbers are in project files `gameplay-review/2026-11-11/`.

## 1. Read
- `docs/status.md` (grep the system, never read it whole), then `docs/design/`: `overview.md` (the pillars and the loop; check they still match the game), `experience.md`, `loot-drops.md`, `quests.md`, `skill-quests.md`, `first-hour.md`, `guidance.md`, `open-world.md`, `survivors.md`, `dungeons.md`. The docs lag the code in both directions: confirm every claim in the code or data before you repeat it.
- `docs/todo.md` and the Open Questions of `docs/decisions.md`; project memory for Ricardo's standing rules (zero configuration from level 1 to 30, visual language over text, Legendaries and uniques only from bosses, balance only on request).
- Earlier reviews in project files `gameplay-review/`, `progression/`, `streamlining/`, `feedback/`.

## 2. Measure (no fight is played, it reads the data)
```
godot --headless --path . --import          # once per checkout, a few minutes
godot --headless --path . --script res://tools/pacing_sim.gd -- seeds=5 > /mnt/project-files/gameplay-review/<date>/pacing.txt
```
It prints the level a character reaches clearing every dungeon floor once, the level after each dungeon and its land played once (the target since 2026-11-11: the dungeon's band end, 5, 10, ... 30), what one floor, one land and a Survivor chest pay as a share of a level, and each place's gear tiers and gold. Compare with the last review's `pacing.txt` and with the design's target (experience.md). Add a section to the script when a new mode pays XP.

Then follow each currency from where it is earned to where it is spent, in the code, not the docs:
- **XP**: `XpRules`, `data/xp_config.tres`, `DungeonRunner._count_kills`, `WorldRunner._count_kills`, `SurvivorRun`, the chest XP calls in `dungeon.gd`, `survivors.gd`.
- **Gear and jewels**: every caller of `ChestRoller.roll` and what it passes as `level` and `difficulty` (they differed per mode in the first review), `ChestConfig` rows, `WorldLoot`, `UniqueTable`, `JewelTable` (work out how many boss runs the +12 quests take).
- **Gold**: grep `gold -=` and `gold +=`; list every source and every sink.
- **Quests and guidance**: `data/quests.json` (print the chain: which modes it never sends you to, retired words), `QuestBook.refresh` / `accept`, `QuestGuide`, `StopReveal`.
- **Reach**: for every place and boss, how a level 1, a level 15 and a level 30 character gets there (`WorldRun.go` / `zone_for`, the gate's land picker `WorldGate` / `WorldRun.open_zones`, `DungeonGate`, floor gating). Something built that a player cannot reach is a dead end, not done.

## 3. Judge
Five questions, each answered with evidence (a file, a number, a pacing line):
1. **Does the loop close?** Does every reward have somewhere to be spent, and does spending send you back out?
2. **Is anything a dead end?** Places you cannot return to, rewards with no use, "soon" buttons, a cap with nothing after it.
3. **Is the pace right?** Levels per run against the content each level band holds; when each stop opens; how long the last quests take against the first ones.
4. **Is it confusing?** Count the progress tracks and where each is shown; walk the quest chain as a player who never opens a menu twice.
5. **What is the long hook?** What a player at the cap still wants, and whether it can get harder.
Say plainly what you did not check (anything about feel needs play: offer Ricardo a short hand-check list or a Remote Control session, see [mac-testing](../mac-testing/SKILL.md)).

## 4. Report
A Claude Doc: verdict (three things that matter most), the loop as a diagram, levels 1 to 30 with the pacing chart, after level 30, findings ranked (kind and evidence in a table), any open design question as three options with a recommendation, recommendations ranked with size and what each needs from Ricardo, and the small fixes made. Reply with the doc and one decision card for the green light. Recommendations that change numbers are `on request` entries in `docs/todo.md`; design changes are `ask` entries.

## 5. After the green light
One recommendation per PR. A numbers change runs `balance-pass` with `pacing_sim.gd` before and after in the PR body. Update experience.md's stated pace when it moves.

## Gotchas
- A spawn with a `drop` is a mini-boss for XP only when it is not the boss (`DungeonRunner.is_mini_boss`); the first review found the boss paid three times.
- Dungeon floors play dungeon levels 2, 3 and 4 (`DungeonTheme.floor_levels`), so "dungeon level" in a formula is never 1 in play.
- Monsters in a dungeon take the party's level, not the dungeon's band; a land clamps to its band.
