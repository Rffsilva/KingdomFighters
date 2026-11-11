"""The family's theme, the gods' pieces, the stings and the tuned Perfect parry (music_lib, 2026-11-11):
checks them and makes the files to listen to.

  python3 tools/audio/theme_check.py
      exits 1 when a land's area track has no call woven in, a field boss carries no piece of its god,
      a track has no key, or a land's files are missing from audio/theme/
  python3 tools/audio/theme_check.py --demo DIR
      listening files in DIR (what is in each: DIR/README.md)
"""
import os
import subprocess
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import music_lib as m
import synth as s
import synth32 as s32

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SR = m.MUSIC_SR
PARRY_GAP = 1.1


def check():
    bad = []
    for name in m.TRACKS:
        if name not in m.KEYS:
            bad.append("%s has no key in the table at the top of music_lib.py" % name)
    for land, area in m.LAND_AREA.items():
        for name in [n for n in m.STEM_AREAS if m.land_of(n) == land]:
            if not any(ch.extra and ch.events for ch in m.TRACKS[name].channels):
                bad.append("%s: the family's call is not woven in (WEAVE_BARS)" % name)
        for name in m.FIELD_BOSSES[land]:
            if not any(ch.extra and ch.events for ch in m.TRACKS[name].channels):
                bad.append("%s carries no piece of its god's theme" % name)
        for file in list(n for n in m.stings() if n.endswith(land) or ("_%s_" % land) in n) + ["camp_" + land]:
            if not os.path.exists(os.path.join(ROOT, "audio", "theme", file + ".ogg")):
                bad.append("audio/theme/%s.ogg is missing (gen_audio.py --theme)" % file)
    for line in bad:
        print("MISSING  " + line)
    print("%d tracks with a key, %d area tracks with the call, %d field bosses with a piece, %d stings, %d tunes"
          % (len(m.KEYS), len(m.WEAVE_BARS), sum(len(v) for v in m.FIELD_BOSSES.values()), len(m.stings()), len(m.tunes())))
    return 1 if bad else 0


def ogg(path):
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", path, "-ac", "2", "-f", "f32le", "-ar", str(SR), "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype=np.float32).reshape(-1, 2).astype(np.float64)


def music(name):
    return ogg(os.path.join(ROOT, "audio", "music", name + ".ogg"))


def theme(name):
    return ogg(os.path.join(ROOT, "audio", "theme", name + ".ogg"))


def cut(x, start, seconds, fade=0.4):
    a = int(start * SR)
    y = x[a:a + int(seconds * SR)].copy()
    f = int(fade * SR)
    y[:f] *= np.linspace(0, 1, f)[:, None]
    y[-f:] *= np.linspace(1, 0, f)[:, None]
    return y


def gap(seconds=1.2):
    return np.zeros((int(seconds * SR), 2))


def write(path, parts):
    x = np.concatenate(parts)
    pcm = (np.clip(x, -1, 1) * 32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "s16le", "-ar", str(SR), "-ac", "2", "-i", "-",
                    "-b:a", "128k", path], input=pcm, check=True)
    return len(x) / SR


def stamp(t):
    return "%d:%02d" % (int(t) // 60, int(t) % 60)


def candidates(out):
    """Each candidate tune whole (call, then answer) on the Kingdom's cello over a drone, twice."""
    s.SR = SR
    parts, notes, at = [], [], 0.0
    for name, (call, answer) in m.CANDIDATES.items():
        bars = call + answer
        tune = m.dmel(bars, "D3", "aeolian")
        tr = m.Track("candidate", 60, len(bars) + 2, [
            m.Channel(tune, s32.cello, 0.5, 0.0, 0.4),
            m.Channel(m.hold_roots(["Dm"] * len(bars), 2, 16, 1.0), s32.drone, 0.2, 0.0, 0.1),
        ], rt60=2.6, wet=0.4)
        x = m.render_once(tr) * 1.6
        notes.append("%s  candidate %s" % (stamp(at), name))
        parts += [x, gap(1.5)]
        at += len(x) / SR + 1.5
    write(out, parts)
    return notes


def calls(out):
    """Where each land's area track plays the call: from two bars before it."""
    parts, notes, at = [], [], 0.0
    for land, area in m.LAND_AREA.items():
        for name in [n for n in m.STEM_AREAS if m.land_of(n) == land]:
            t = m.TRACKS[name]
            bar_s = t.steps * 60.0 / t.bpm / 4.0
            first = m.WEAVE_BARS[name][0]
            start = max(0.0, (first - 1) * bar_s)
            seconds = (len(m.BEND[land]) + 2.5) * bar_s
            notes.append("%s  %s (%s): the call on the %s, %s into the track" % (stamp(at), name, land, m.SIGNATURE[land].__name__, stamp(first * bar_s)))
            parts += [cut(music(name), start, seconds), gap()]
            at += seconds + 1.2
    write(out, parts)
    return notes


def falls(out):
    """As the game plays a boss's fall: the fight's music, cut dead, the sting."""
    parts, notes, at = [], [], 0.0
    scenes = [("boss_goblin_warlord", "fall_goblin", "a Crypt boss falls (Gruk): silence, the toll, the call on the goblins' wheel fiddle")]
    for k in range(1, 5):
        boss = m.FIELD_BOSSES["skeleton"][k - 1]
        scenes.append((boss, "omen_skeleton_%d" % k, "the Barrowfields, brazier %d (%s falls): Morwen's theme as far as it is won" % (k, boss)))
    scenes.append(("gorthak_5", "fall_god_orc", "Gor'Thak falls: the orcs' fiddle asks, the Kingdom's strings answer (the whole tune)"))
    scenes.append(("ulgrim_5", "fall_god_troll", "Ulgrim falls: the stone voice asks, the Kingdom answers"))
    for track, sting, text in scenes:
        fight = cut(music(track), 20.0, 6.0)
        fight[-int(0.08 * SR):] *= np.linspace(1, 0, int(0.08 * SR))[:, None]
        st = theme(sting)
        notes.append("%s  %s" % (stamp(at), text))
        parts += [fight[:-int(0.32 * SR)], st, gap(2.0)]
        at += 6.0 - 0.32 + len(st) / SR + 2.0
    write(out, parts)
    return notes


def parries(out):
    """Eight Perfect parries in a row over two tracks in different keys: each ring a scale step higher."""
    sys.path.insert(0, os.path.join(ROOT, "tools"))
    import sound_audit
    import sfx_lib
    sounds, rate = sound_audit.read_bank()
    assert rate == SR
    parts, notes, at = [], [], 0.0
    for name in ("crypt", "graveyard", "boss_orc_warchief"):
        tonic, mode = m.KEYS[name]
        bed = cut(music(name), 30.0, 8 * PARRY_GAP + 3.0) * 0.45
        pc = m._midi(tonic + "4") % 12
        base = (pc - sfx_lib.PARRY_TONE_MIDI + 6) % 12 - 6
        for streak in range(1, 9):
            step = streak - 1
            semis = base + m.MODES[mode][step % 7] + 12 * (step // 7)
            tone = "parry_tone"
            if semis > 6:
                tone, semis = "parry_tone_hi", semis - 12
            ring = sounds[tone]
            idx = np.arange(0, len(ring) - 1, 2 ** (semis / 12.0))
            ring = np.interp(idx, np.arange(len(ring)), ring) * 0.9
            a = int((1.0 + step * PARRY_GAP) * SR)
            for snd in (sounds["parry_perfect"], ring):
                bed[a:a + len(snd)] += np.stack([snd, snd], axis=1)[:len(bed) - a]
        notes.append("%s  eight Perfect parries over %s (%s %s)" % (stamp(at), name, tonic, mode))
        parts += [bed, gap()]
        at += len(bed) / SR + 1.2
    write(out, parts)
    return notes


def camps(out):
    """Each land's camp musician: one round of the loop, then cut dead (they saw you)."""
    parts, notes, at = [], [], 0.0
    for land in m.SIGNATURE:
        x = theme("camp_" + land)
        n = min(len(x), int(14.0 * SR))
        y = x[:n].copy()
        y[-int(0.1 * SR):] *= np.linspace(1, 0, int(0.1 * SR))[:, None]
        notes.append("%s  %s camp (%s)" % (stamp(at), land, m.SIGNATURE[land].__name__))
        parts += [y * 1.8, gap(1.5)]
        at += n / SR + 1.5
    write(out, parts)
    return notes


def pieces(out):
    """The first 20 s of each of one land's four field boss themes: the god's piece is the low choir at the start."""
    parts, notes, at = [], [], 0.0
    for name in m.FIELD_BOSSES["orc"]:
        notes.append("%s  %s: piece %d of Gor'Thak's theme in the low choir, from the first bar" % (stamp(at), name, m.FIELD_BOSSES["orc"].index(name) + 1))
        parts += [cut(music(name), 0.0, 18.0, 0.05), gap()]
        at += 19.2
    write(out, parts)
    return notes


def demo(folder):
    os.makedirs(folder, exist_ok=True)
    files = [
        ("1-three-candidate-tunes.mp3", "The family's tune: three candidates, each whole (the call, then the answer) on the Kingdom's cello. The first is the one built into everything below (it is the tune the title screen already sings). Pick by ear; swapping is two lines (FAMILY_CALL, FAMILY_ANSWER) and a rerender.", candidates),
        ("2-the-call-in-every-land.mp3", "The call (never the answer) as each land's area track plays it, on the land's own instrument, in the land's own rhythm and mode.", calls),
        ("3-a-boss-falls.mp3", "The killing blow as the game plays it: six seconds of the fight, the music cut dead, a second of silence, one toll, the sting, and nothing after (in the game the area's music fades back in).", falls),
        ("4-perfect-parry-streak.mp3", "Eight Perfect parries in a row over three tracks in three keys (the music turned down so the ring is clear): the clang as before, and the new ring a step of the track's own scale higher each time.", parries),
        ("5-camp-musicians.mp3", "Each land's camp musician, about one round, then cut dead (the moment they see you).", camps),
        ("6-lullaby.mp3", "The Helper's hum: the whole tune, a synth voice standing in for a real one.", lambda out: [stamp(0) + "  one round" for _ in [write(out, [theme("lullaby") * 2.0])]]),
        ("7-a-gods-theme-in-pieces.mp3", "The four Bloodfields bosses' themes, the first seconds of each: under each, in the low choir, one of the four pieces of Gor'Thak's theme.", pieces),
    ]
    lines = ["# One tune through the whole game (2026-11-11)", ""]
    for name, about, fn in files:
        notes = fn(os.path.join(folder, name))
        lines.append("- `%s`: %s" % (name, about))
        lines += ["   - " + n for n in notes]
        print(name)
    with open(os.path.join(folder, "README.md"), "w") as f:
        f.write("\n".join(lines) + "\n")


if __name__ == "__main__":
    if len(sys.argv) > 2 and sys.argv[1] == "--demo":
        demo(sys.argv[2])
    else:
        sys.exit(check())
