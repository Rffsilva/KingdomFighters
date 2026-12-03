---
name: art-review
description: A full art review of Kingdom Fighters with the art skills - shoot every look-book scene and record every look-video clip, run the art audit, walk every family (fighters, animation, each dungeon theme, the Scrapmoor, the courtyard, the Versus arena, effects, icons, UI) against the art bible's rules, write the findings grouped by the shared lever behind them, then fix them one family per PR with restyle-pass. Use when Ricardo asks for an art review of the whole game, or at the start of a new revamp round.
---

# Art review

A review looks at the whole game at once, so the same flaw found in three places is fixed once, in the lever they share. The other art skills do the parts: [art-bible](../art-bible/SKILL.md) (the rules and the current look), [look-book](../look-book/SKILL.md) (stills and videos), [art-audit](../art-audit/SKILL.md) (numbers), [style-frames](../style-frames/SKILL.md) (trying a new look) and [restyle-pass](../restyle-pass/SKILL.md) (one family per PR).

## 1. Read
- [art-bible](../art-bible/SKILL.md), all of it: "never changes", the levers, the current look per family with its **still open** items, and the checklist (rules 7 and 8 are Ricardo's).
- The art revamp entry in [docs/todo.md](../../../docs/todo.md) (section Art) and the newest art lines of the decisions log (`grep -i` in `docs/decisions/*.md`). Earlier passes and their pictures are in `/mnt/project-files/art-revamp/`.

## 2. Shoot everything
```
godot --headless --path . --import
python3 tools/look_book.py shoot /mnt/project-files/art-revamp/look-book/review-<short sha>/
python3 tools/art_audit.py scenes <that dir> --json <that dir>/audit.json
python3 tools/art_audit.py diff /mnt/project-files/art-revamp/look-book/baseline-dbc0a096/audit.json <that dir>/audit.json
python3 tools/art_audit.py sprites --check
python3 tools/look_video.py record /mnt/project-files/art-revamp/videos/review-<short sha>/
```
Then fill the gaps the fixed scenes don't cover, with the shot scripts (new scenes go in `SCENES`, never by editing an old one):
- every dungeon theme in a fight, not only the Crypt (`look_book.py --only`);
- the Scrapmoor's camps, pond and landmarks (`tools/world_shots.gd`), the courtyard's quarters (`tools/courtyard_shots.gd`), the Duel Pit arena (the old Versus arena);
- each weapon class's Combo and Unique in all 5 facings (`tools/art_shots.gd moves` / `poses`, `facing=`), and the KO pose;
- each element's area, projectile and impact (`art_shots.gd arena special=<id> super=<id>`), at least one Skill per shape in `art/style/effects.tres` (only top-level files in `data/specials|supers/` load; pick the preset by the Skill's `required_class`: 0 Neutral or 1 Melee Barbarian, 2 Magic Wizard, 3 Holy Cleric, 4 Ranged Ranger; `press=special_1` or `press=super_move`; shoot at its startup + 3 and + 18 ticks with `gap=160`);
- races, bosses and familiars at their own size (monsters: [monster-art](../monster-art/SKILL.md), `look_book.py shoot --group monsters`); icons and menus at phone size ([ui-shots](../ui-shots/SKILL.md), `tools/icon_shots.gd`).

## 3. Judge
Look at every picture at full size. For each family, against the art bible:
- **Readable first**: do fighters, telegraphs, hits and projectiles stand off the ground? Is the world calmer than what fights on it?
- **One look**: does it match the chosen direction (3D feel in the ground, whole-body motion, glowing effects, floor things drawn as the floor)? Or does it still look like the baseline?
- **Depth**: does everything that stands cast a shadow along the one light, have a lit and a shaded side, and stand on ground with relief? Is any person drawn as flat shapes? (checklist: [depth-pass](../depth-pass/SKILL.md))
- **Rules 7 and 8**: cracks are wedges, zones faint, seeds stable, floor light under fighters; nothing hard-coded in draw code.
- **Motion** (from the videos, not strips): does the body coil, step and dip, or is it arm only? Does anything float, pop or wiggle?

Write one line per finding: family, scene or clip, what is wrong, and **the lever behind it** (renderer, palette, painter function, rig motion, effect shape). Then group the findings by lever: a lever with several findings is one fix (Ricardo's rule: fix the shared thing, then check every other user of it).

## 4. Report
Put the findings, ranked (most visible to a player first), in `/mnt/project-files/art-revamp/review-<date>/findings.md`, with the stills and a contact sheet beside it. In the reply, attach the sheet and name the top 3 to 5 with the fix you recommend. Ricardo picks the order; start on the top one while he reads.

## 5. Fix
One family or lever per PR with [restyle-pass](../restyle-pass/SKILL.md): before and after stills and videos, `art_audit`, the tests the family touches (`test_animation_hitbox` for any motion: a bigger wind-up can make a hit SHORT), merge on green. After each, update the art bible's current look (move the item out of "still open") and the todo entry.
