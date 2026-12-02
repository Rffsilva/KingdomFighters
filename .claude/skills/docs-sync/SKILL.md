---
name: docs-sync
description: One pass that keeps Kingdom Fighters docs and wording consistent after a decision or build: decisions log, design doc, docs/status.md, dependency map, and a terminology lint of the diff's player-facing strings and docs. Use when Ricardo decides something, when a system is built or changed, and before todo-on-close.
---

# Docs sync

`docs/status.md`, the decisions log (`docs/decisions/<month>.md`), the design doc, the dependency map and the to-do list all change after a decision. These files are large: grep and edit by section, never read them whole ([token budget](../../../docs/content/token-budget.md)). Run this once per thread, in the thread's last PR. Run `skill-scout` before it. It sits before `todo-on-close` (which does the to-do list, skills page and map link steps).

## 1. Write the decision down
- The system's design doc under `docs/design/` (what is decided, what is built, `Proposed` for numbers Ricardo has not confirmed).
- A dated entry appended to this month's decisions log **without reading it**: `cat >> docs/decisions/$(date +%Y-%m).md <<'EOF'` (one line, `- **<date> (<who>): <title>.** ...`, links relative to `docs/decisions/`). To look a decision up, grep `docs/decisions/*.md`.
- `docs/status.md`: update the system's entry (grep for it, edit that one bullet: built date, doc link, test name; never read the file whole). When a new entry contradicts an older one, fix the old one if it is short, else say "this wins". CLAUDE.md changes only when the short summary, the Core Rules or the conventions change, and stays under 30 KB.
- [docs/dependency-map.md](../../../docs/dependency-map.md): the system's section, the quick lookup and the generator table if a link or tool changed.

## 2. Terminology lint
Grep the diff (`git diff origin/main -- '*.gd' '*.md' '*.json'`) and the strings players read (cards, tips, Glossary, quests, tutorial text) for the retired or wrong words:
- **Ultimates are retired** into big Supers: no "Ultimate" in player text, no E / RT Ultimate button.
- Controls: pad A Interact, B Dodge (two charges), X Combo, Y Unique (Block on a shield weapon), LB / RB / LT Specials, RT Super; keyboard P / Enter interact (Q / E Specials, I Super since 2026-11-06). Soulslike preset is retired (Default and Custom).
- **Combo** (not Normal, not light / medium / heavy in player text; the code names stay).
- **Add** is flat, **Increase** is a percentage, **Reduce** flat, **Decrease** percentage.
- Retired words: Mana, Stamina, parry, off hand, dual wield, Ultimate, Shield / Seal / Catalyst / Buckler families. Stats follow [roles-and-stats.md](../../../docs/design/roles-and-stats.md): Strength (Melee, poise and threat), Precision (Ranged, flat amplifier), Intelligence (Spells, shorter Special cooldowns), Spirit (Incantations, Super gauge size), Carry Weight; "Endurance" is gone.
- Levels give stats only; Skills come from Skill quests and the Skill book, and each Skill levels by use through its own tree (`skill_trees.json`); no offers, rerolls or tier upgrades outside Survivor cards and Race Fighters.
- Arena (wave) is gone: Survive door / Survivor mode.
- Players are "the player" or "you"; pronouns for people: they / them unless known.
- Docs style: no em-dashes in new prose, plain sentences.
Fix hits in the diff. Do not mass-edit old docs for words that are correct history, but flag stale lines you walked past.

## 3. Check the rewrites
Docs that tools rewrite (`skill-pools.md`, `skill-charts.md`, `weapon-charts.md`, `race-charts.md`, `presets.md`, `skills-list.html`, ...) are changed only by running their tool; hand edits are overwritten. Then run `todo-on-close`.
