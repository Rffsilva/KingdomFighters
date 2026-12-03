---
name: sound-review
description: A full sound and music review of Kingdom Fighters with the sound skills - audit every effect and track, make listening files of every family, walk every family (hits, swings, Skills by element, parries and blocks, cries, statuses, UI, jingles, rewards, each music track, volumes, what is silent) against the sound bible, write findings grouped by the lever behind them, report them with listening files, then fix one lever per PR with resound-pass. Use when Ricardo asks for a sound or music review, or at the start of a new sound round.
---

# Sound review

A review hears the whole game at once, so a flaw found in thirty sounds is fixed once, in the building block they share. The other sound skills do the parts: [sound-bible](../sound-bible/SKILL.md) (the rules and the current sound), [sound-audit](../sound-audit/SKILL.md) (numbers and listening files), [sound-frames](../sound-frames/SKILL.md) (trying a direction), [resound-pass](../resound-pass/SKILL.md) (one lever per PR) and [create-sound](../create-sound/SKILL.md) (making one).

## 1. Read
- [sound-bible](../sound-bible/SKILL.md), all of it: the direction, the levers, the rules, the current sound and its known problems.
- [docs/design/audio.md](../../../docs/design/audio.md), the audio lines of [docs/todo.md](../../../docs/todo.md) and the newest sound entries of the decisions log (`grep -i` in `docs/decisions/*.md`). Earlier reviews and listening files are in `/mnt/project-files/sound-review/`.

## 2. Measure everything
```
python3 tools/sound_audit.py sfx --all --json <dir>/sfx_audit.json
python3 tools/sound_audit.py families
python3 tools/sound_audit.py recipes
python3 tools/sound_audit.py music --json <dir>/music_audit.json
python3 tools/sound_audit.py mix --json <dir>/mix_audit.json      # beds under the tune, no cow bells, not muffled, drums on the beat (10 minutes)
python3 tools/audio/music_stats.py
```
`<dir>` is `/mnt/project-files/sound-review/<date>/`. Diff against the last review's JSON.

## 3. Find what plays and what is silent
- Every `SoundPlayer.sfx(...)` and `SoundPlayer.music(...)` call (`grep -rn "SoundPlayer\." scripts/`), every bank sound never played, every name played that the bank lacks.
- Every scene and station in the game (courtyard stops, dungeon, Open World, Survivor, the Duel Pit, Training, menus): does it have music, ambience, and a sound for each thing the player does there? `ls scripts/game/*.gd` against the files that call `SoundPlayer`.
- Combat timing in `SoundDirector`: what the player hears before a hit (wind ups), on contact, after (KO, status). A boss mechanic or a new event without a sound is a finding.

## 4. Listen
Make listening files per family ([sound-audit](../sound-audit/SKILL.md), `audition`): hits (each element, three weights), swings, Skills (cast, shot, strike, area, ground per shape), defense (block, parry, Perfect parry, deflect, armor, Barrier), cries (each race), statuses, UI, jingles and rewards; and a minute of each track. The cloud cannot hear them: judge from the recipe code and the numbers, and give Ricardo the files to hear. When Ricardo has a device linked and asks, play them there.

## 5. Judge
For each family, against the bible: does it sound dangerous and physical, or cartoony? Is its weight in the body band? Does harm fall? Are there chip voices or major sparkles? Is the music low, minor and long enough? Is anything too loud, too often, or silent? Write one line per finding: family, sounds, what is wrong, **the lever behind it** (building block, `flavor` branch, recipe, polish, mix constant, music voice, track, volume). Group by lever: a lever with many findings is one fix.

## 6. Report
Put the findings (ranked, the most heard by a player first) in a Claude Doc, and the full per-sound table (`catalog.md`: every sound with its numbers, flags, lever and verdict: rebuild, darken, keep, remove) plus the listening files in `/mnt/project-files/sound-review/<date>/`. In the reply, name the top 3 to 5 and the recommended order, attach one listening file. Ricardo picks the order and judges by ear (his rule, like the art director role: report, then wait for the green light).

## 7. Fix
For a new direction, start with [sound-frames](../sound-frames/SKILL.md) (a few sounds and a track in 2 or 3 candidate styles). Then one lever per PR with [resound-pass](../resound-pass/SKILL.md). After each, update the bible's "current sound" and the to-do list.
