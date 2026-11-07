---
name: docs-sync
description: One pass that keeps Kingdom Fighters docs and wording consistent after a decision or build: decisions log, design doc, CLAUDE.md status, dependency map, and a terminology lint of the diff's player-facing strings and docs. Use when Ricardo decides something, when a system is built or changed, and before todo-on-close.
---

# Docs sync

CLAUDE.md, `docs/decisions.md`, the design doc, the dependency map and the to-do list all change after a decision, and CLAUDE.md now carries old lines fixed by "this wins" notes. Run this once per thread, in the thread's last PR. Run `skill-scout` before it. It sits before `todo-on-close` (which does the to-do list, skills page and map link steps).

## 1. Write the decision down
- The system's design doc under `docs/design/` (what is decided, what is built, `Proposed` for numbers Ricardo has not confirmed).
- A dated entry in `docs/decisions.md` (Decisions Log), newest where the file says.
- CLAUDE.md: update the **Project Status** line for the system (one bullet, built date, doc link, test name) and the Core Rules / Commands if they changed. When a new line contradicts an older one, say "this wins" in the new line and **fix the old line if it is short** instead of stacking notes.
- [docs/dependency-map.md](../../../docs/dependency-map.md): the system's section, the quick lookup and the generator table if a link or tool changed.

## 2. Terminology lint
Grep the diff (`git diff origin/main -- '*.gd' '*.md' '*.json'`) and the strings players read (cards, tips, Glossary, quests, tutorial text) for the retired or wrong words:
- **Ultimates are retired** into big Supers: no "Ultimate" in player text, no E / RT Ultimate button.
- Controls: pad A Interact, B Dodge, X Combo, Y Unique, LB / RB Specials, LT Defend, RT Super; keyboard P / Enter interact (Q / E Specials, I Super since 2026-11-06). Soulslike preset is retired (Default and Custom).
- **Combo** (not Normal, not light / medium / heavy in player text; the code names stay).
- **Add** is flat, **Increase** is a percentage, **Reduce** flat, **Decrease** percentage.
- Stats: Strength (Combo and Unique damage), Dexterity (max Stamina), Speed (attack, Special and move speed), Spirit (Super gauge size); "Precision" and "Endurance" are gone.
- Levels give stats only; Skills come from quests and the Skill book (no offers, rerolls, tiers or trees outside Survivor cards and Race Fighters).
- Arena (wave) is gone: Survive door / Survivor mode.
- Players are "the player" or "you"; pronouns for people: they / them unless known.
- Docs style: no em-dashes in new prose, plain sentences.
Fix hits in the diff. Do not mass-edit old docs for words that are correct history, but flag stale lines you walked past.

## 3. Check the rewrites
Docs that tools rewrite (`skill-pools.md`, `skill-charts.md`, `weapon-charts.md`, `race-charts.md`, `presets.md`, `skills-list.html`, ...) are changed only by running their tool; hand edits are overwritten. Then run `todo-on-close`.
