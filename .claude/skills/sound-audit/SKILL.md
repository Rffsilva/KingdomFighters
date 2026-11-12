---
name: sound-audit
description: Runs tools/sound_audit.py on Kingdom Fighters' sound - per effect the brightness, body (the low end small speakers play), sub, pitch, rising contour, attack and crest; per music track the key, dark and bright scale degrees, the lead's register and voices; per recipe how much is chip voices - and reads the flags against the sound bible. Also makes audition files (A then B) to listen to on a phone. Use before calling any sound or music change done, to compare two banks, and at the start of a sound review.
---

# Sound audit

Nobody in the cloud can listen, and Ricardo listens on his own time. The audit puts the sound bible's rules ([sound-bible](../sound-bible/SKILL.md)) in numbers, so a change can be checked before he hears it and a before and after can be compared. Numbers are guides, never the verdict: a sound can pass every flag and still sound like a toy.

## Effects
```
python3 tools/sound_audit.py sfx [--all] [--json out.json]   # flagged sounds (every sound with --all)
python3 tools/sound_audit.py families                         # each family's medians, brightest first
python3 tools/sound_audit.py recipes                          # chip share of each recipe in sfx_lib.py
python3 tools/sound_audit.py check                            # exit 1 if an impact sound is flagged or the ladder is out of order
python3 tools/sound_audit.py ladder                           # each kind of hit's five rungs, blow and body
python3 tools/sound_audit.py diff before.json after.json
```
Columns: `cent` (spectral centroid, Hz), `sub` (energy under 100 Hz), `body` (120 to 600 Hz: the punch a laptop or phone can play), `high` (over 2.5 kHz), `pitch` (median of the tonal part, 0 for noise), `rise` (semitones from the first third to the last), `atk` (ms to 90% of the peak), `crest` (peak over RMS, dB).

Flags (thresholds at the top of the script):
- **NOBODY**: an impact (hits, blocks, parries, KO, strikes, areas, cries, heavy swings) with body under 0.25. The main "low impact" complaint. Heavy tiers should have more body than light ones.
- **HIGH**: an impact with its centroid over 1.8 kHz.
- **SOFT**: a hit, block, parry, strike or KO slower than 12 ms to its peak.
- **SQUEAK**: a tonal sound pitched over 700 Hz.
- **CHEERY**: a sound whose pitch rises more than 3 semitones (menus and rewards excepted).
- **DULL** (2026-11-11, the impact pass): a hit, block, parry, blast, KO or kill with under 15% (`DULL_MIN`) of the energy of its first 20 ms over 2.5 kHz: all thud, no crack. Column `early` in `--json`. Before the pass the hits measured 1 to 12%, after it 18 to 36%. Fix with `dark.bite` and the shares in `sfx_lib.py`, never by brightening the tail; for the recorded combat sounds (2026-11-12) with `sfx_sampled.crack` and the profile's `crack` share.
- **NOAIR** (2026-11-12): a swing whose centroid is under `SWING_CENTROID_MIN` (900 Hz): a woomp with no air. Swings are no longer judged as impacts (HIGH, NOBODY): a recorded swing is air by nature, its weight comes from the hit. Fix in `sfx_sampled.air` / `SWING_AIR`.
- **LADDER** (`python3 tools/sound_audit.py ladder`, also failed by `check`): a kind of hit whose rungs `hit_<kind>_l < _m < _h < blast_<kind> < hit_super` are not each louder in the blow (RMS of its first 250 ms) and heavier in the body band (its whole energy in 120 to 600 Hz). The layered ladder as the game plays it: `python3 tools/audio/impact_ladder.py out.mp3`.

`recipes` counts calls to chip voices (`pulse`, `blip`, `arp_up`, `bitcrush`, `_melody`) against the others in each function of `tools/audio/sfx_lib.py`. The direction's target is 0 in anything physical.

Baseline 2026-11-07: 64 of 211 sounds flagged (NOBODY 52, SQUEAK 17, HIGH 12, SOFT 3, CHEERY 3); impact medians body 0.26, sub 0.28; chip voices 38% of all voice calls. JSON in `/mnt/project-files/sound-review/2026-11-07/`.

## Lands and spaces (2026-11-10)
```
python3 tools/sound_audit.py lands                 # each track's land, signature voice, its notes; exit 1 on NOSIGN or BORROWED
python3 tools/audio/theme_check.py                 # the tune's stings, camp tunes, lullaby and score.json exist; --demo DIR writes listening files
python3 tools/audio/signature_check.py             # each signature voice's level and tone against the marcato
python3 tools/audio/signature_check.py --demo out.mp3    # each instrument alone, to listen to
python3 tools/sound_audit.py space out.mp3 --names hit_blunt_h,parry_ok   # a sound dry, then in every space as the game mixes it
```
NOSIGN: an area track without its land's instrument. BORROWED: a track playing another land's. KINGDOMLEAD (a note, not an error): a land's track still has a marcato part.

## The mix of a track (2026-11-11)
```
python3 tools/sound_audit.py mix                       # every track, about 10 minutes (4 jobs); exit 1 on any flag
python3 tools/sound_audit.py mix crypt boss_gruk       # only these
```
First it lists every struck or plucked voice the music plays (one that reaches its peak within 25 ms) and whether its partials are whole multiples of the note. Then, per track, the loudest bed and the loudest other part (each voice laid alone, after `music_lib.BED`), their ratio, and the rendered file's share of energy over 2 kHz. Flags, each one a rule of Ricardo's in the sound bible (music rules 8 to 12):
- **COWBELL**: the track plays `bell` or `anvil`, or a struck voice with a partial out of tune. Fix the voice (in tune partials) or use `handpan`.
- **BEDLOUD**: a held bed is louder than the loudest part that is not a bed. Fix at `music_lib.BED` (all tracks) or the bed channel's gain (one track); never by making the lead brighter.
- **MUFFLED**: under 0.3% of the file's energy is over 2 kHz. Look for a low passed lead or a bed in the 150 to 600 Hz band; the master's `PRESENCE_LIFT` is the last resort.
- **NOPERC**: the track is not in `TRACKS` through `_percussed` (a stem or a sting built by hand). **OFFBEAT**: a frame drum hit off `beat_steps`.
- **BRASS**: a brass voice plays.
Render the tracks first (MUFFLED reads the .ogg). Run all tracks after changing `BED`, a voice in `synth32.py`, `percuss` or the master; 2026-11-11: 74 of 74 clean.

## Small speakers
```
python3 tools/sound_audit.py speaker [--all]    # exit 1 when an impact or a track loses over 9 dB
```
Filters each sound and track like a phone or laptop speaker (nothing under 180 Hz, a roll-off over 10 kHz) and prints how many dB of loudness it loses. A flagged impact has its weight in the sub only: give it body (`dark.body`, `thud`) as the NOBODY flag asks. Medians 2026-11-07: effects 2.3 dB, music 2.6 dB, none flagged.

## Music
```
python3 tools/sound_audit.py music [--json out.json]
python3 tools/audio/music_stats.py            # loudness, loudness range, peak, stereo, loop seam
```
Per track: bpm, key (from `music_lib.py`'s docstring table: keep it true when a track changes key), the lead's share of dark degrees (minor 2nd, minor 3rd, tritone, minor 6th) and bright ones (major 3rd, 6th, 7th), the lead's median and top note, the share of melody notes at C6 or over, the lead voices, the centroid and sub share of the rendered .ogg. Flags: **BRIGHTKEY** (major, mixolydian or lydian, or more bright degrees than dark), **SHRILL** (lead median over E5), **BRIGHTLEAD** (led by flute, bell, steel, electric piano, supersaw, plucks, square). Loop seams over 0.1 in `music_stats.py` may click.

## Listening files
```
python3 tools/sound_audit.py audition out.mp3 --names "hit_blunt_*,ko,parry_perfect"
python3 tools/sound_audit.py audition out.mp3 --names "hit_*" --bank before.bank --bank audio/sfx.bank
```
Plays each sound (a trailing `*` takes every sound with that prefix) from each bank in turn, A then B, with a gap, and writes the order next to it (`out.txt`). Put it in `/mnt/project-files/sound-review/...` and attach it to the reply: Ricardo plays it on his phone. Keep a copy of the old bank before regenerating (`cp audio/sfx.bank /tmp/.../before.bank`). For music, attach the .ogg itself or a 60 second excerpt (`ffmpeg -t 60`).

## Reading the results
Write the numbers next to the listening file, never instead of it. Say which flags went away and which family's medians moved toward the bible's rules (body up, centroid and pitch down, no rises on harm, chip share down). A new flag is a bug unless the reply explains why the rule doesn't fit that sound.
