"""Numbers for judging Kingdom Fighters' sound without ears: how high, how
bright, how heavy and how punchy every sound effect is, and how high, how
bright and how major every music track is. The sound direction
(.claude/skills/sound-bible) is dark and dangerous: low, heavy, hard hitting
effects and minor, low-registered music; these numbers find what isn't.

  python3 tools/sound_audit.py sfx [--json out.json] [--all] [--bank other.bank]   (also check, ladder, families)
  python3 tools/sound_audit.py music [--json out.json]
  python3 tools/sound_audit.py families            every family of sounds, averaged
  python3 tools/sound_audit.py recipes             how much of each recipe is chip voices
  python3 tools/sound_audit.py diff before.json after.json
  python3 tools/sound_audit.py check               exits 1 when an impact sound is flagged or the ladder is out of order
  python3 tools/sound_audit.py ladder              each kind of hit's five rungs, blow and body; exits 1 on LADDER
  python3 tools/sound_audit.py speaker [--all]     what a small speaker (nothing under 180 Hz) loses of each sound and track
  python3 tools/sound_audit.py lands                which instrument leads each land's tracks; exits 1 when a land's
                                                    area track lacks its signature or another land plays it
  python3 tools/sound_audit.py mix [track ...] [--jobs 4]
                                                    the music rules of 2026-11-11 (see "Mix flags" below) on every track,
                                                    or on the named ones; exits 1 when a track or a voice is flagged
                                                    (about 10 minutes for all of them: it lays every part of every track)
  python3 tools/sound_audit.py space out.mp3 [--names hit_blunt_h,parry_ok,ko]
                                                    a file to listen to: each sound dry, then in every space
  python3 tools/sound_audit.py audition out.mp3 --names hit_blunt_*,ko [--bank a.bank --bank b.bank]
                                                    a file to listen to (A then B per sound)

Per sound: length, loudness (RMS dBFS), the spectral centroid (Hz: where its
energy sits; brighter is higher), the low share (energy under 250 Hz) and
sub share (under 100 Hz), the body share (120 to 600 Hz: the punch small
speakers can play), the high share (over 2.5 kHz), the median pitch of its tonal part (Hz, 0 when it
is noise), the pitch contour (semitones from its first third to its last:
rising sounds read as cheerful), the attack (ms to 90% of its peak) and the
crest (peak over RMS, dB: higher is punchier).

Per track: bpm, key, the lead's share of dark and bright scale degrees, the
lead's median and highest note (the loudest melodic part), the share of
melody notes at C6 or above,
the lead instruments, and from the rendered .ogg the centroid and the sub
share.

Flags (thresholds at the top; guides, not targets to game):
  HIGH    an impact sound whose centroid is above IMPACT_CENTROID_MAX
  NOBODY  an impact sound with less than IMPACT_BODY_MIN of its energy in the
          body band (120 to 600 Hz): the low end a laptop or phone speaker
          can play. Weight only under 100 Hz (sub) is lost on those speakers
  SOFT    a hit, block, parry, strike or KO whose attack is slower than
          IMPACT_ATTACK_MAX_MS
  SQUEAK  a tonal sound pitched above SQUEAK_HZ
  CHEERY  a sound whose pitch rises more than RISE_SEMITONES (not a menu or reward)
  BRIGHTKEY a track in a major mode, or whose lead uses more bright scale
          degrees (major 3rd, 6th, 7th) than dark ones (minor 2nd, 3rd, 6th, tritone)
  SHRILL  a track whose lead sits above LEAD_MIDI_MAX
  BRIGHTLEAD a track led by a bright, playful voice (BRIGHT_VOICES)
  NOAIR   a swing whose centroid is under SWING_CENTROID_MIN: a low woomp, not a rush of air (the sampled
          rollout, 2026-11-12; swings are no longer judged as impacts)
  DULL    a hit, block, parry, blast, KO or kill with less than DULL_MIN of the energy of its first
          DULL_MS over DULL_HZ: all thud, no crack (the impact pass, 2026-11-11; `early` in --json)
  LADDER  (`ladder`, and `check`) a kind of hit whose rungs (LADDER_RUNGS: hit l, m, h, its blast,
          hit_super) are not each louder in the blow and heavier in the body band than the one under it

Mix flags (`mix`; Ricardo's rules of 2026-11-11, in the sound bible's rules for every music track):
  COWBELL a track that plays a banned voice (BANNED_VOICES: the anvil, the bell), or a struck or
          plucked voice whose partials are out of tune (see `struck_rows`: the clank he hears as a cow bell)
  BEDLOUD a held bed (a music_lib.BED voice playing chords or notes a bar long: drone, choir chords,
          organ, tremolo, pad) that is louder than the loudest tune part (not a bed, not the fight
          layer), each part laid alone and measured while it sounds, after the bed's share. A bed
          voice singing one line (a chanting choir) counts as a tune
  MUFFLED a rendered track with less than MIX_HIGH_MIN of its energy over 2 kHz
  NOPERC  a track without the shared hand percussion (the frame drum and the shaker)
  OFFBEAT a frame drum hit that is not on the track's own beat (music_lib.beat_steps)
  BRASS   a track that plays a brass voice (BRASS_VOICES)
"""
import argparse
import json
import os
import struct
import subprocess
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
BANK = os.path.join(ROOT, "audio", "sfx.bank")
MUSIC_DIR = os.path.join(ROOT, "audio", "music")
sys.path.insert(0, os.path.join(HERE, "audio"))

IMPACT_CENTROID_MAX = 1800.0
IMPACT_BODY_MIN = 0.25
IMPACT_ATTACK_MAX_MS = 12.0
SQUEAK_HZ = 700.0
RISE_SEMITONES = 3.0
LEAD_MIDI_MAX = 76  # E5
BRIGHT_VOICES = ("flute", "bell", "steel", "ep", "supersaw", "glock", "whistle", "pluck", "square")

## The mix check (2026-11-11).
BANNED_VOICES = ("anvil", "bell")
BRASS_VOICES = ("brass", "horn", "trumpet", "trombone", "tuba")
## A voice is struck (or plucked) when it reaches its peak within this time.
STRUCK_ATTACK_MS = 25.0
## A partial this strong against the loudest one must be in tune...
PARTIAL_FLOOR_DB = -24.0
## ...which is this close to a whole multiple of the note (or to its octave below).
PARTIAL_TOLERANCE = 0.025
MIX_HIGH_MIN = 0.003
## A bed may be this much louder than the loudest other part before it is flagged (measuring slack).
BED_SLACK = 1.0
## A part sounds in the 100 ms frames that are at least this share of its loudest frame.
SOUNDING = 0.1
## A part whose notes start this many at a time plays chords.
BED_CHORD = 1.5
## Parts that are neither a bed nor the tune (the fight layer, swells): not what a bed is measured against.
UNDER_VOICES = ("riser", "war_bass", "spiccato", "pizz", "<lambda>")

## Sound families that must land heavy: hits, blows, deaths, blocks, parries,
## big Skills. Menu, reward and pickup sounds are judged by pitch only.
IMPACT_PREFIXES = ("hit_", "ko", "death_", "pain_", "block_", "parry_", "deflect", "armor_clang",
                   "barrier_break", "stagger", "area_", "strike_", "ground_", "super_start",
                   "ultimate_start", "bones_", "chest_open", "gem_destroyed", "blast_", "kill_", "siege_gate_",
                   "siege_order_hold")
## Impacts that must hit at once (swings, areas and cries swell by design).
SOFT_PREFIXES = ("hit_", "block_", "parry_", "deflect", "armor_clang", "barrier_break", "strike_", "ko",
                 "bones_broken", "stagger", "blast_", "kill_", "siege_gate_hit")
## The crack (the impact pass, 2026-11-11): a hit, block, parry, blast, KO or kill must carry at least
## DULL_MIN of its first DULL_MS (from its onset) over DULL_HZ, or it is all thud and no bite (DULL).
## Picked from the rebuilt hits: the lightest (hit_*_l, a 0.5 crack) measure about 0.2, the steel ones 0.4
## and more; the hits before the pass measured 0.01 to 0.08.
DULL_PREFIXES = ("hit_", "block_", "parry_", "blast_", "ko", "kill_")
## Layers under a blow that carries the crack itself (the low boom under a Super; the chest thud the hit
## you take adds under the hit itself), and the Perfect parry's tuned ring (a tone over the clang).
DULL_EXEMPT = ("blast_boom", "hit_taken", "parry_tone", "parry_tone_hi")
DULL_HZ = 2500.0
DULL_MS = 20.0
DULL_MIN = 0.15
## The ladder (the impact pass, 2026-11-11): each kind of hit's rungs, each louder in its blow (the first
## LADDER_BLOW_MS) and heavier (energy in the body band) than the one under it: rung 1's l and m, rung 2's
## h, rung 3's blast, rung 4's hit_super.
LADDER_RUNGS = ("hit_{kind}_l", "hit_{kind}_m", "hit_{kind}_h", "blast_{kind}", "hit_super")
LADDER_LABELS = ("l", "m", "h", "blast", "super")
LADDER_BLOW_MS = 250.0
## A swing is a rush of air (the sampled rollout, 2026-11-12): its centroid is at least this (NOAIR).
SWING_CENTROID_MIN = 900.0
## Sounds allowed to rise (rewards and menus may lift; dread is still wanted).
RISE_OK_PREFIXES = ("ui_", "jingle_", "gold_", "potion_", "gem_upgrade", "heal", "buff_", "chest_open")


def read_bank(path=None):
    with open(path or BANK, "rb") as f:
        data = f.read()
    assert data[:4] == b"KFSB", "not a sound bank"
    version, rate, count = struct.unpack("<HIH", data[4:12])
    at, entries = 12, []
    for _ in range(count):
        size = data[at]
        name = data[at + 1:at + 1 + size].decode()
        at += 1 + size
        offset, nbytes = struct.unpack("<II", data[at:at + 8])
        at += 8
        entries.append((name, offset, nbytes))
    base = at
    sounds = {}
    for name, offset, nbytes in entries:
        raw = data[base + offset:base + offset + nbytes]
        if version >= 2:
            x = np.frombuffer(raw, dtype="<i2").astype(np.float64) / 32768.0
        else:
            x = (np.frombuffer(raw, dtype=np.uint8).astype(np.float64) - 128.0) / 128.0
        sounds[name] = x
    return sounds, rate


def _frame_pitch(frame, rate):
    """The pitch of one frame by autocorrelation, or 0 when it is not tonal."""
    frame = frame - frame.mean()
    if np.abs(frame).max() < 1e-3:
        return 0.0
    ac = np.fft.irfft(np.abs(np.fft.rfft(frame * np.hanning(len(frame)), 2 * len(frame))) ** 2)[:len(frame)]
    if ac[0] <= 0:
        return 0.0
    ac /= ac[0]
    lo, hi = int(rate / 2000), min(len(ac) - 1, int(rate / 50))
    # Skip the lobe round lag 0 (low sounds stay correlated there), then take
    # the strongest peak.
    below = np.nonzero(ac[lo:hi] < 0.2)[0]
    if len(below) == 0:
        return 0.0
    start = lo + int(below[0])
    lag = start + int(np.argmax(ac[start:hi]))
    return rate / lag if ac[lag] > 0.6 else 0.0


def sfx_row(name, x, rate):
    n = len(x)
    rms = float(np.sqrt((x ** 2).mean())) or 1e-9
    peak = float(np.abs(x).max()) or 1e-9
    spec = np.abs(np.fft.rfft(x)) ** 2
    freqs = np.fft.rfftfreq(n, 1.0 / rate)
    total = spec.sum() or 1.0
    centroid = float((spec * freqs).sum() / total)
    low = float(spec[freqs < 250].sum() / total)
    sub = float(spec[freqs < 100].sum() / total)
    body = float(spec[(freqs >= 120) & (freqs < 600)].sum() / total)
    high = float(spec[freqs >= 2500].sum() / total)
    # Envelope in 6 ms windows for the attack: long enough to hold a whole
    # cycle of a low body (a 2 ms window rode the waveform's own crests).
    w = max(1, int(rate * 0.006))
    env = np.sqrt(np.convolve(x ** 2, np.ones(w) / w, mode="same"))
    attack_ms = float(np.argmax(env >= 0.9 * env.max()) / rate * 1000.0)
    # Pitch in 40 ms frames, kept where loud and tonal.
    size = int(rate * 0.04)
    pitches = []
    for i in range(0, max(1, n - size), size // 2):
        fr = x[i:i + size]
        if len(fr) < size or np.sqrt((fr ** 2).mean()) < 0.25 * rms:
            continue
        pitches.append((i / n, _frame_pitch(fr, rate)))
    tonal = [p for _, p in pitches if p > 0]
    median_pitch = float(np.median(tonal)) if len(tonal) >= 2 and len(tonal) >= 0.3 * len(pitches) else 0.0
    first = [p for t, p in pitches if t < 0.34 and p > 0]
    last = [p for t, p in pitches if t > 0.66 and p > 0]
    contour = float(12 * np.log2(np.median(last) / np.median(first))) if first and last and median_pitch else 0.0
    row = dict(name=name, seconds=round(n / rate, 3), rms_db=round(20 * np.log10(rms), 1),
               centroid=round(centroid), low=round(low, 3), sub=round(sub, 3),
               body=round(body, 3), high=round(high, 3), pitch=round(median_pitch),
               contour=round(contour, 1), attack_ms=round(attack_ms, 1), crest_db=round(20 * np.log10(peak / rms), 1),
               early=round(early_high(x, rate), 3))
    row["flags"] = sfx_flags(row)
    return row


def early_high(x, rate):
    """The share of a sound's energy over DULL_HZ in its first DULL_MS from its onset (the first sample
    at a tenth of its peak, less a millisecond): the crack on the front of a blow. The window's end is
    tapered (not its start, where the crack is) so the cut does not spill energy into the highs."""
    x = np.asarray(x, float)
    if not len(x) or np.abs(x).max() <= 0:
        return 0.0
    on = int(np.argmax(np.abs(x) > 0.1 * np.abs(x).max()))
    seg = x[max(0, on - int(0.001 * rate)):on + int(DULL_MS / 1000.0 * rate)].copy()
    k = max(1, len(seg) * 3 // 10)
    seg[-k:] *= 0.5 + 0.5 * np.cos(np.linspace(0, np.pi, k))
    size = 1 << int(np.ceil(np.log2(max(len(seg), 64) * 4)))
    spec = np.abs(np.fft.rfft(seg, size)) ** 2
    freqs = np.fft.rfftfreq(size, 1.0 / rate)
    return float(spec[freqs >= DULL_HZ].sum() / (spec.sum() or 1.0))


def blow_db(x, rate):
    """How loud the blow is: the RMS (dB) of its first LADDER_BLOW_MS from its onset."""
    x = np.asarray(x, float)
    on = int(np.argmax(np.abs(x) > 0.1 * np.abs(x).max()))
    seg = x[on:on + int(LADDER_BLOW_MS / 1000.0 * rate)]
    return float(20 * np.log10(max(float(np.sqrt(np.mean(seg ** 2))), 1e-9)))


def body_energy_db(x, rate):
    """How much weight a sound carries: its whole energy in the body band (120 to 600 Hz), in dB
    (longer and heavier both count)."""
    x = np.asarray(x, float)
    spec = np.abs(np.fft.rfft(x)) ** 2
    freqs = np.fft.rfftfreq(len(x), 1.0 / rate)
    e = spec[(freqs >= 120) & (freqs < 600)].sum() * 2.0 / len(x) / rate
    return float(10 * np.log10(max(e, 1e-12)))


def ladder_rows(sounds, rate):
    """Each kind of hit's rungs in order (LADDER_RUNGS: its tiers l, m, h, its blast, the Super's
    layer) with how loud the blow is and how much weight it carries. LADDER when a rung is not
    over the one under it in both."""
    rows = []
    kinds = sorted({n.split("_")[1] for n in sounds if n.startswith("blast_") and n != "blast_boom"})
    for kind in kinds:
        names = [r.format(kind=kind) for r in LADDER_RUNGS]
        if not all(n in sounds for n in names):
            continue
        steps = [(n, round(blow_db(sounds[n], rate), 1), round(body_energy_db(sounds[n], rate), 1)) for n in names]
        bad = [b[0] for a, b in zip(steps, steps[1:]) if not (b[1] > a[1] and b[2] > a[2])]
        rows.append(dict(kind=kind, steps=steps, flag=bool(bad), bad=bad))
    return rows


def print_ladder(rows):
    print("%-10s %s" % ("kind", "   ".join("%-24s" % label for label in LADDER_LABELS)))
    for r in rows:
        print("%-10s %s  %s" % (r["kind"], "   ".join("%-24s" % ("blow %5.1f body %5.1f" % (b, e)) for _, b, e in r["steps"]),
                                "LADDER " + ",".join(r["bad"]) if r["flag"] else ""))


def is_impact(name):
    # Swings are air since the sampled rollout (2026-11-12, Ricardo disliked the dull low "woomps"): a heavy
    # swing is no longer judged as an impact (HIGH, NOBODY) but by NOAIR below. The rule that it sits under
    # its hit is test_sound.gd's test_combat_levels.
    return name.startswith(IMPACT_PREFIXES)


def is_dull_checked(name):
    return name.startswith(DULL_PREFIXES) and not name.startswith(DULL_EXEMPT)


def sfx_flags(r):
    flags = []
    if is_impact(r["name"]):
        if r["centroid"] > IMPACT_CENTROID_MAX:
            flags.append("HIGH")
        if r["body"] < IMPACT_BODY_MIN:
            flags.append("NOBODY")
        if r["attack_ms"] > IMPACT_ATTACK_MAX_MS and r["name"].startswith(SOFT_PREFIXES):
            flags.append("SOFT")
    if is_dull_checked(r["name"]) and r.get("early", 1.0) < DULL_MIN:
        flags.append("DULL")
    if r["name"].startswith("swing_") and r["centroid"] < SWING_CENTROID_MIN:
        flags.append("NOAIR")
    if r["pitch"] > SQUEAK_HZ:
        flags.append("SQUEAK")
    if r["contour"] > RISE_SEMITONES and not r["name"].startswith(RISE_OK_PREFIXES):
        flags.append("CHEERY")
    return flags


def family(name):
    if name.startswith(("swing_", "hit_")):
        parts = name.split("_")
        return parts[0] + "_*_" + parts[-1]
    for p in ("shot_", "cast_", "strike_", "ground_", "area_", "buff_", "status_", "pain_", "death_",
              "parry_ok_", "jingle_", "ui_", "gem_", "gold_"):
        if name.startswith(p):
            return p + "*"
    return name


def all_sfx():
    sounds, rate = read_bank()
    return [sfx_row(n, x, rate) for n, x in sounds.items()]


def _decode(path, rate=32000):
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", path, "-f", "f32le", "-ac", "1", "-ar", str(rate), "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype="<f4").astype(np.float64), rate


def _midi(freq):
    return 69 + 12 * np.log2(freq / 440.0)


def _note_name(m):
    names = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]
    m = int(round(m))
    return "%s%d" % (names[m % 12], m // 12 - 1)


## Scale degrees (semitones over the tonic) that darken or brighten a melody.
DARK_DEGREES = (1, 3, 6, 8)    # minor second, minor third, tritone, minor sixth
BRIGHT_DEGREES = (4, 9, 11)    # major third, major sixth, major seventh
_PITCH = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def _keys(music_lib):
    """Each track's tonic and mode from music_lib's docstring table."""
    import re
    keys = {}
    for m in re.finditer(r"^\s+(\w+)\s+([A-G][#b]?) (major|minor|mixolydian|dorian|phrygian_dom|phrygian|lydian|aeolian|harmonic|locrian)\b",
                         music_lib.__doc__, re.M):
        name, tonic, mode = m.groups()
        pc = _PITCH[tonic[0]] + (1 if tonic[1:] == "#" else -1 if tonic[1:] == "b" else 0)
        keys[name] = (tonic, mode, pc % 12)
    return keys


BED_VOICES = ("drone", "bowed_metal", "choir", "pad", "sub_bass", "bass", "toll", "timpani", "taiko", "trem", "organ", "spiccato", "riser")


def music_rows():
    import music_lib
    keys = _keys(music_lib)
    rows = []
    for name, track in music_lib.TRACKS.items():
        chans = []
        for ch in track.channels:
            notes = [_midi(f) for _, _, f, _ in ch.events if f and f > 0]
            held = sum(st for _, st, f, _ in ch.events if f and f > 0)
            if notes:
                chans.append((float(np.median(notes)), notes, getattr(ch.inst, "__name__", "voice"), ch.gain * held))
        # The melody parts: not a pad, drone, bell toll or bass (the dark
        # leads sit low, E3 to E4, so pitch alone can't tell them apart).
        melodic = [c for c in chans if c[0] >= 64 or (c[0] >= 45 and not any(b in c[2] for b in BED_VOICES))]
        # The lead: the melodic part with the most sound (gain times time held;
        # doublings an octave up are quieter, arpeggios are short notes).
        lead = max(melodic, key=lambda c: c[3]) if melodic else (0.0, [], "", 0)
        lead_med, lead_notes = lead[0], lead[1]
        lead_voices = sorted({c[2] for c in melodic if abs(c[0] - lead_med) < 3})
        all_mel = [m for c in melodic for m in c[1]]
        high_share = float(np.mean([m >= 84 for m in all_mel])) if all_mel else 0.0
        tonic, mode, pc = keys.get(name, ("?", "?", 0))
        degrees = [int(round(m)) - pc for m in lead_notes]
        dark = float(np.mean([d % 12 in DARK_DEGREES for d in degrees])) if degrees else 0.0
        bright = float(np.mean([d % 12 in BRIGHT_DEGREES for d in degrees])) if degrees else 0.0
        path = os.path.join(MUSIC_DIR, name + ".ogg")
        centroid = sub = 0.0
        if os.path.exists(path):
            x, rate = _decode(path)
            spec = np.abs(np.fft.rfft(x)) ** 2
            freqs = np.fft.rfftfreq(len(x), 1.0 / rate)
            total = spec.sum() or 1.0
            centroid = float((spec * freqs).sum() / total)
            sub = float(spec[freqs < 80].sum() / total)
        row = dict(name=name, bpm=track.bpm, key="%s %s" % (tonic, mode), dark=round(dark, 2),
                   bright=round(bright, 2), lead=_note_name(lead_med) if lead_med else "-",
                   lead_midi=round(lead_med, 1), top=_note_name(max(lead_notes)) if lead_notes else "-",
                   high_share=round(high_share, 2), voices=lead_voices, centroid=round(centroid), sub=round(sub, 3))
        flags = []
        if mode in ("major", "mixolydian", "lydian") or bright > dark:
            flags.append("BRIGHTKEY")
        if lead_med > LEAD_MIDI_MAX:
            flags.append("SHRILL")
        if any(v in BRIGHT_VOICES for v in lead_voices):
            flags.append("BRIGHTLEAD")
        row["flags"] = flags
        rows.append(row)
    return rows


## Chip-era building blocks: square waves, blips, arpeggio sparkles and
## bit crushing. The 8-bit sound the game started with; the dark direction
## builds on noise, bodies and resonators instead.
CHIP_CALLS = ("pulse(", "blip(", "arp_up(", "bitcrush(", "_melody(")


def recipe_rows():
    """How much of each recipe in tools/audio/sfx_lib.py is built from chip
    voices: calls to CHIP_CALLS against every other voice call."""
    import ast
    path = os.path.join(HERE, "audio", "sfx_lib.py")
    src = open(path).read()
    tree = ast.parse(src)
    rows = []
    for node in tree.body:
        if not isinstance(node, ast.FunctionDef):
            continue
        body = ast.get_source_segment(src, node)
        chip = sum(body.count(c) for c in CHIP_CALLS)
        other = sum(body.count(c) for c in ("thump(", "burst(", "whoosh(", "triangle(", "saw(", "noise(",
                                             "s32.", "lowpass(", "bandpass(", "_clatter("))
        if chip + other:
            rows.append(dict(name=node.name, chip=chip, other=other, share=round(chip / (chip + other), 2)))
    return rows


def print_recipes(rows):
    print("%-22s %5s %6s %6s" % ("recipe", "chip", "other", "chip%"))
    for r in sorted(rows, key=lambda r: (-r["share"], r["name"])):
        print("%-22s %5d %6d %6.0f" % (r["name"], r["chip"], r["other"], 100 * r["share"]))
    chip = sum(r["chip"] for r in rows)
    total = chip + sum(r["other"] for r in rows)
    print("\n%d recipes; chip voices are %d of %d voice calls (%.0f%%)." % (len(rows), chip, total, 100.0 * chip / max(total, 1)))


def audition(out, names, banks, gap=0.45):
    """One file to listen to on a phone: each named sound (a prefix picks every
    sound starting with it) played from each bank in turn, A then B, with a
    gap between. Written as .mp3 (or .ogg/.wav by the extension) via ffmpeg."""
    loaded = [read_bank(b) for b in banks]
    rate = loaded[0][1]
    pick = []
    for n in names:
        found = sorted(k for k in loaded[0][0] if k == n or (n.endswith("*") and k.startswith(n[:-1])))
        pick += found or [n]
    parts, order = [], []
    for n in pick:
        for i, (sounds, r) in enumerate(loaded):
            if n not in sounds:
                continue
            x = sounds[n]
            if r != rate:
                x = np.interp(np.arange(0, len(x), r / rate), np.arange(len(x)), x)
            parts += [x, np.zeros(int(gap * rate))]
            order.append("%s%s" % (n, "" if len(banks) == 1 else " (%s)" % "AB"[i]))
        parts.append(np.zeros(int(gap * rate)))
    data = (np.clip(np.concatenate(parts), -1, 1) * 32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "s16le", "-ar", str(rate), "-ac", "1", "-i", "-", out],
                   input=data, check=True)
    with open(os.path.splitext(out)[0] + ".txt", "w") as f:
        f.write("\n".join(order) + "\n")
    print("%s: %d clips, %.0f s" % (out, len(order), len(data) / 2 / rate))


def print_sfx(rows, everything):
    print("%-26s %5s %6s %6s %5s %5s %5s %5s %6s %6s %5s  %s" % ("sound", "sec", "dB", "cent", "sub", "body",
                                                                 "high", "pitch", "rise", "atk", "crest", "flags"))
    for r in sorted(rows, key=lambda r: r["name"]):
        if not everything and not r["flags"]:
            continue
        print("%-26s %5.2f %6.1f %6d %5.2f %5.2f %5.2f %5d %+6.1f %6.1f %5.1f  %s" % (
            r["name"], r["seconds"], r["rms_db"], r["centroid"], r["sub"], r["body"], r["high"], r["pitch"], r["contour"],
            r["attack_ms"], r["crest_db"], " ".join(r["flags"])))
    flagged = [r for r in rows if r["flags"]]
    counts = {}
    for r in flagged:
        for f in r["flags"]:
            counts[f] = counts.get(f, 0) + 1
    impact = [r for r in rows if is_impact(r["name"])]
    print("\n%d sounds, %d flagged (%s). Impact sounds: %d, median centroid %d Hz, median body share %.2f, median sub share %.2f, median attack %.1f ms." % (
        len(rows), len(flagged), ", ".join("%s %d" % kv for kv in sorted(counts.items())), len(impact),
        np.median([r["centroid"] for r in impact]), np.median([r["body"] for r in impact]),
        np.median([r["sub"] for r in impact]), np.median([r["attack_ms"] for r in impact])))


def print_families(rows):
    fams = {}
    for r in rows:
        fams.setdefault(family(r["name"]), []).append(r)
    print("%-22s %4s %6s %5s %5s %5s %6s %6s  %s" % ("family", "n", "cent", "sub", "body", "high", "pitch", "atk", "flagged"))
    for f, rs in sorted(fams.items(), key=lambda kv: -np.median([r["centroid"] for r in kv[1]])):
        pitched = [r["pitch"] for r in rs if r["pitch"]]
        print("%-22s %4d %6d %5.2f %5.2f %5.2f %6d %6.1f  %d/%d" % (
            f, len(rs), np.median([r["centroid"] for r in rs]), np.median([r["sub"] for r in rs]),
            np.median([r["body"] for r in rs]), np.median([r["high"] for r in rs]), np.median(pitched) if pitched else 0,
            np.median([r["attack_ms"] for r in rs]), sum(1 for r in rs if r["flags"]), len(rs)))


def print_music(rows):
    print("%-14s %4s %-15s %5s %6s %5s %5s %6s %6s %5s  %-24s %s" % (
        "track", "bpm", "key", "dark", "bright", "lead", "top", "high%", "cent", "sub", "lead voices", "flags"))
    for r in rows:
        print("%-14s %4d %-15s %5.2f %6.2f %5s %5s %6.2f %6d %5.3f  %-24s %s" % (
            r["name"], r["bpm"], r["key"], r["dark"], r["bright"], r["lead"], r["top"], r["high_share"],
            r["centroid"], r["sub"],
            ",".join(r["voices"])[:24], " ".join(r["flags"])))


def diff(a_path, b_path):
    a = {r["name"]: r for r in json.load(open(a_path))}
    b = {r["name"]: r for r in json.load(open(b_path))}
    keys = [k for k in ("centroid", "sub", "body", "high", "pitch", "attack_ms", "crest_db", "lead_midi", "dark") if
            any(k in r for r in a.values())]
    print("%-26s " % "name" + " ".join("%14s" % k for k in keys) + "  flags")
    for name in sorted(set(a) | set(b)):
        ra, rb = a.get(name), b.get(name)
        if not ra or not rb:
            print("%-26s %s" % (name, "added" if rb else "removed"))
            continue
        cells = ["%6s->%-6s" % (ra.get(k, "-"), rb.get(k, "-")) for k in keys]
        print("%-26s " % name + " ".join("%14s" % c for c in cells) + "  %s -> %s" % (
            " ".join(ra["flags"]) or "-", " ".join(rb["flags"]) or "-"))


# --- The small speaker check (mastering pass, 2026-11-07) ---
## A phone or laptop speaker plays little under about 180 Hz and rolls off over 10 kHz. Each sound or track is
## filtered like that and its loudness compared with the full sound: an impact that loses more than
## SPEAKER_IMPACT_MAX_LOSS dB, or a track that loses more than SPEAKER_MUSIC_MAX_LOSS dB, has its weight in the
## sub only, where those speakers never play it.
SPEAKER_LOW_HZ, SPEAKER_HIGH_HZ = 180.0, 10000.0
SPEAKER_IMPACT_MAX_LOSS = 9.0
SPEAKER_MUSIC_MAX_LOSS = 9.0


def small_speaker(x, rate):
    spec = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1.0 / rate)
    gain = 1.0 / np.sqrt(1.0 + (SPEAKER_LOW_HZ / np.maximum(f, 1e-3)) ** 4) / np.sqrt(1.0 + (f / SPEAKER_HIGH_HZ) ** 4)
    return np.fft.irfft(spec * gain, len(x))


def _rms_db(x):
    return 20 * np.log10(max(float(np.sqrt(np.mean(np.asarray(x) ** 2))), 1e-9))


def speaker_rows():
    rows = []
    sounds, rate = read_bank()
    for name, x in sounds.items():
        loss = _rms_db(x) - _rms_db(small_speaker(x, rate))
        rows.append({"name": name, "kind": "sfx", "loss": round(loss, 1),
                     "flag": is_impact(name) and loss > SPEAKER_IMPACT_MAX_LOSS})
    for fn in sorted(os.listdir(MUSIC_DIR)):
        if fn.endswith(".ogg"):
            x, rate = _decode(os.path.join(MUSIC_DIR, fn))
            loss = _rms_db(x) - _rms_db(small_speaker(x, rate))
            rows.append({"name": fn[:-4], "kind": "music", "loss": round(loss, 1), "flag": loss > SPEAKER_MUSIC_MAX_LOSS})
    return rows


def print_speaker(rows, everything):
    print("%-30s %-6s %s" % ("name", "kind", "dB lost on a small speaker"))
    for r in sorted(rows, key=lambda r: -r["loss"]):
        if everything or r["flag"]:
            print("%-30s %-6s %5.1f%s" % (r["name"], r["kind"], r["loss"], "  SMALL" if r["flag"] else ""))
    sfx = [r["loss"] for r in rows if r["kind"] == "sfx"]
    music = [r["loss"] for r in rows if r["kind"] == "music"]
    print("sfx median loss %.1f dB, music median loss %.1f dB; flagged: %d" % (
        float(np.median(sfx)), float(np.median(music)) if music else 0.0, sum(1 for r in rows if r["flag"])))


def _voices(music_lib):
    """Every voice the music plays, by name: the tracks', the stems', the stings' and the tunes'."""
    out = {}
    tracks = list(music_lib.TRACKS.values())
    for extra in ("stings", "tunes"):
        fn = getattr(music_lib, extra, None)
        if fn:
            got = fn()
            tracks += list(got.values()) if isinstance(got, dict) else list(got)
    for t in tracks:
        for ch in getattr(t, "channels", []):
            out.setdefault(getattr(ch.inst, "__name__", "voice"), ch.inst)
    import synth32
    out.setdefault("handpan", synth32.handpan)
    return out


def struck_rows(music_lib=None):
    """Each struck or plucked voice of the music and whether its partials are in tune."""
    if music_lib is None:
        import music_lib
    import synth as base
    rate, f0 = base.SR, 220.0
    rows = []
    for name, make in sorted(_voices(music_lib).items()):
        if name == "<lambda>":
            continue
        x = np.asarray(make(f0, 1.0, 1.0), dtype=np.float64)
        if not len(x) or not np.abs(x).max():
            continue
        env = np.abs(x)
        attack = 1000.0 * int(np.argmax(env >= 0.9 * env.max())) / rate
        if attack > STRUCK_ATTACK_MS:
            continue
        spec = np.abs(np.fft.rfft(x * np.hanning(len(x))))
        freqs = np.fft.rfftfreq(len(x), 1.0 / rate)
        floor = spec.max() * 10 ** (PARTIAL_FLOOR_DB / 20.0)
        off = []
        peaks = [i for i in range(2, len(spec) - 2) if spec[i] > floor and spec[i] >= spec[i - 1] and spec[i] > spec[i + 1]
                 and spec[i] >= spec[i - 2] and spec[i] > spec[i + 2] and freqs[i] > 40]
        tonal = float(sum(spec[i] ** 2 for i in peaks) / max((spec ** 2).sum(), 1e-12))
        for i in peaks:
            ratio = freqs[i] / f0
            near = 0.5 if ratio < 0.75 else float(round(ratio))
            if near and abs(ratio - near) / near > PARTIAL_TOLERANCE:
                off.append(round(float(ratio), 2))
        rows.append(dict(name=name, attack_ms=round(attack, 1), off=sorted(set(off)), flag="COWBELL" if off else ""))
    return rows


def _mix_row(name):
    import music_lib
    import synth as base
    track = music_lib.TRACKS[name]
    step_s = 60.0 / track.bpm / 4.0
    n = int(round(track.bars * track.steps * step_s * base.SR))
    tail = int(6.0 * base.SR)
    # Each part alone: its level while it sounds (over the 100 ms frames within SOUNDING of its loudest), so a
    # sparse lead is not judged quieter than a bed that never stops.
    win = int(0.1 * base.SR)
    parts = []
    voices = set()
    for ch in track.channels:
        if not ch.events:
            continue
        voice = getattr(ch.inst, "__name__", "voice")
        voices.add(voice)
        mono = music_lib._lay(ch.events, ch.inst, n, tail, step_s) * music_lib.bed_gain(ch)
        frames = mono[:len(mono) // win * win].reshape(-1, win)
        frame_rms = np.sqrt((frames ** 2).mean(axis=1))
        sounding = frame_rms[frame_rms > SOUNDING * frame_rms.max()] if frame_rms.max() > 0 else frame_rms
        loud = float(np.sqrt((sounding ** 2).mean())) if len(sounding) else 0.0
        starts = {}
        for e in ch.events:
            starts[e[0]] = starts.get(e[0], 0) + 1
        chords = float(np.mean(list(starts.values()))) >= BED_CHORD
        held = float(np.median([e[1] for e in ch.events])) >= track.steps
        # A bed voice that sings one line of notes shorter than a bar is a tune (a chanting choir).
        kind = "bed" if voice in music_lib.BED and (chords or held) else ("under" if voice in UNDER_VOICES else "tune")
        parts.append((voice, kind, loud))
    beds = [(v, l) for v, k, l in parts if k == "bed"]
    others = [(v, l) for v, k, l in parts if k == "tune"]
    top_bed = max(beds, key=lambda kv: kv[1]) if beds else ("-", 0.0)
    top = max(others, key=lambda kv: kv[1]) if others else ("-", 0.0)
    flags = []
    if voices & set(BANNED_VOICES):
        flags.append("COWBELL")
    if any(b in v for v in voices for b in BRASS_VOICES):
        flags.append("BRASS")
    if top[1] and top_bed[1] > top[1] * BED_SLACK:
        flags.append("BEDLOUD")
    kinds = {d[2] for d in track.drums}
    if not {"f", "j"} <= kinds:
        flags.append("NOPERC")
    beat = music_lib.beat_steps(track)
    if any(d[2] == "f" and (d[0] % track.steps) % beat for d in track.drums):
        flags.append("OFFBEAT")
    high = 0.0
    path = os.path.join(MUSIC_DIR, name + ".ogg")
    if os.path.exists(path):
        x, rate = _decode(path)
        spec = np.abs(np.fft.rfft(x)) ** 2
        freqs = np.fft.rfftfreq(len(x), 1.0 / rate)
        high = float(spec[freqs > 2000].sum() / (spec.sum() or 1.0))
        if high < MIX_HIGH_MIN:
            flags.append("MUFFLED")
    return dict(name=name, bed=top_bed[0], bed_level=round(top_bed[1], 4), tune=top[0], tune_level=round(top[1], 4),
                bed_over_tune=round(top_bed[1] / top[1], 2) if top[1] else 0.0, high=round(high, 4),
                drums=len(track.drums), voices=sorted(voices),
                parts=[(v, k, round(l, 4)) for v, k, l in parts], flags=flags)


def mix_rows(names=None, jobs=4):
    import multiprocessing
    import music_lib
    names = list(names) if names else list(music_lib.TRACKS)
    struck = struck_rows(music_lib)
    sour = {r["name"] for r in struck if r["flag"]}
    with multiprocessing.Pool(jobs) as pool:
        rows = pool.map(_mix_row, names, chunksize=1)
    for r in rows:
        if sour & set(r["voices"]) and "COWBELL" not in r["flags"]:
            r["flags"].insert(0, "COWBELL")
    return struck, rows


def print_mix(struck, rows):
    print("Struck and plucked voices (a partial out of tune is the clank of a cow bell):")
    for r in struck:
        print("  %-14s attack %5.1f ms  %s" % (r["name"], r["attack_ms"],
                                             ("out of tune at x%s  COWBELL" % ", x".join(str(o) for o in r["off"])) if r["off"] else "in tune"))
    print()
    print("%-22s %-11s %7s  %-12s %7s %6s %7s  %s" % ("track", "bed", "level", "loudest", "level", "ratio", ">2kHz", "flags"))
    for r in sorted(rows, key=lambda r: -r["bed_over_tune"]):
        print("%-22s %-11s %7.4f  %-12s %7.4f %6.2f %6.2f%%  %s" % (r["name"], r["bed"], r["bed_level"], r["tune"], r["tune_level"],
                                                               r["bed_over_tune"], 100 * r["high"], " ".join(r["flags"])))
    bad = [r for r in rows if r["flags"]]
    print()
    print("%d of %d tracks flagged, %d of %d struck voices out of tune" % (len(bad), len(rows), sum(1 for r in struck if r["flag"]), len(struck)))


def land_rows():
    """Every track with its land, the land's signature voice and how many notes that voice plays in it."""
    import music_lib
    rows = []
    signatures = {v.__name__: land for land, v in music_lib.SIGNATURE.items()}
    areas = set(music_lib.STEM_AREAS)
    for name, track in music_lib.TRACKS.items():
        land = music_lib.land_of(name)
        counts = {}
        for ch in track.channels:
            if ch.events:
                voice = getattr(ch.inst, "__name__", "voice")
                counts[voice] = counts.get(voice, 0) + len(ch.events)
        mine = music_lib.SIGNATURE[land].__name__ if land else ""
        flags = []
        if name in areas and counts.get(mine, 0) == 0:
            flags.append("NOSIGN")
        if any(v in counts and owner != land for v, owner in signatures.items()):
            flags.append("BORROWED")
        if land and counts.get("marcato", 0):
            flags.append("KINGDOMLEAD")
        rows.append(dict(name=name, land=land or "kingdom", signature=mine or "marcato, cello",
                         notes=counts.get(mine, 0) if mine else counts.get("marcato", 0) + counts.get("cello", 0), flags=flags))
    return rows


def print_lands(rows):
    print("%-28s %-10s %-14s %5s  %s" % ("track", "land", "signature", "notes", "flags"))
    for r in rows:
        print("%-28s %-10s %-14s %5d  %s" % (r["name"], r["land"], r["signature"], r["notes"], " ".join(r["flags"])))
    lands = sorted({r["land"] for r in rows})
    for land in lands:
        mine = [r for r in rows if r["land"] == land]
        print("%-10s %2d tracks, %2d with its signature" % (land, len(mine), sum(1 for r in mine if r["notes"])))


def space_audition(out_path, names):
    """Each sound dry, then as the game plays it in every space (echoes and tail, tools/audio/space.py)."""
    import space
    sounds, rate = read_bank()
    data = space.load()
    gap = np.zeros(int(rate * 0.45))
    parts = []
    for name in names:
        x = sounds[name]
        parts += [x, gap]
        for sp in data["spaces"]:
            parts += [space.apply(x, name, sp, rate, data), gap]
        parts.append(gap)
    pcm = (np.clip(np.concatenate(parts), -1, 1) * 32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "s16le", "-ar", str(rate), "-ac", "1", "-i", "-", out_path],
                   input=pcm, check=True)
    print("%s: %s, each dry then in %s" % (out_path, ", ".join(names), ", ".join(data["spaces"])))


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("what", choices=["sfx", "music", "families", "recipes", "diff", "check", "audition", "speaker", "lands", "space", "mix",
                                     "ladder"])
    ap.add_argument("files", nargs="*")
    ap.add_argument("--json")
    ap.add_argument("--all", action="store_true", help="list unflagged sounds too")
    ap.add_argument("--bank", action="append", help="audition: a bank to play from (twice to compare A then B); "
                    "sfx, families, check, ladder: the bank to measure")
    ap.add_argument("--jobs", type=int, default=4, help="mix: how many tracks are measured at once")
    ap.add_argument("--names", help="audition: comma separated sound names, a trailing * for a prefix")
    args = ap.parse_args()
    if args.bank and args.what in ("sfx", "families", "check", "ladder"):
        # Measure another bank (a sound frame's candidate) instead of audio/sfx.bank.
        global BANK
        BANK = args.bank[0]
    if args.what == "audition":
        audition(args.files[0], args.names.split(","), args.bank or [BANK])
        return
    if args.what == "mix":
        struck, rows = mix_rows(args.files, args.jobs)
        print_mix(struck, rows)
        if args.json:
            with open(args.json, "w") as f:
                json.dump(dict(struck=struck, tracks=rows), f, indent=1)
        sys.exit(1 if any(r["flags"] for r in rows) or any(r["flag"] for r in struck) else 0)
    if args.what == "lands":
        rows = land_rows()
        print_lands(rows)
        if args.json:
            with open(args.json, "w") as f:
                json.dump(rows, f, indent=1)
        sys.exit(1 if any(f in r["flags"] for r in rows for f in ("NOSIGN", "BORROWED")) else 0)
    if args.what == "space":
        space_audition(args.files[0], (args.names or "hit_blunt_h,parry_ok,ko").split(","))
        return
    if args.what == "diff":
        diff(*args.files)
        return
    if args.what == "ladder":
        sounds, rate = read_bank()
        rows = ladder_rows(sounds, rate)
        print_ladder(rows)
        sys.exit(1 if any(r["flag"] for r in rows) else 0)
    if args.what == "speaker":
        rows = speaker_rows()
        print_speaker(rows, args.all)
        if args.json:
            with open(args.json, "w") as f:
                json.dump(rows, f, indent=1)
        sys.exit(1 if any(r["flag"] for r in rows) else 0)
    if args.what == "recipes":
        rows = recipe_rows()
        print_recipes(rows)
    elif args.what == "music":
        rows = music_rows()
        print_music(rows)
    else:
        rows = all_sfx()
        if args.what == "families":
            print_families(rows)
        elif args.what == "check":
            bad = [r for r in rows if is_impact(r["name"]) and r["flags"]]
            for r in bad:
                print("%s: %s" % (r["name"], " ".join(r["flags"])))
            sounds, rate = read_bank()
            ladder = [r for r in ladder_rows(sounds, rate) if r["flag"]]
            for r in ladder:
                print("%s: LADDER at %s" % (r["kind"], ", ".join(r["bad"])))
            sys.exit(1 if bad or ladder else 0)
        else:
            print_sfx(rows, args.all)
    if args.json:
        with open(args.json, "w") as f:
            json.dump(rows, f, indent=1)


if __name__ == "__main__":
    main()
