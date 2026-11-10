"""Levels and tone of the lands' signature instruments (synth32) against the
marcato strings they stand in for: prints the gain that would match each to
the marcato (put it in synth32.SIGNATURE_GAIN), its spectral centroid and the
share of its energy from 700 Hz to 2.5 kHz (the nasal band that tells a reed or a fiddle from the strings).

  python3 tools/audio/signature_check.py
  python3 tools/audio/signature_check.py --demo out.mp3 [seconds]
      a file to listen to: the Kingdom's strings, then each land's instrument alone (with the land's
      drone and hall), playing its own area track's part for `seconds` (default 14) from its first note
"""
import copy
import subprocess
import sys

import numpy as np

import synth as s
import synth32 as s32

s.SR = 32000
NOTES = [48, 55, 60, 64, 69, 72]
DURS = [0.35, 1.0, 2.5]


def rms(x):
    return float(np.sqrt(np.mean(np.asarray(x) ** 2)))


def measure(voice):
    level, cents, highs = [], [], []
    for m in NOTES:
        for d in DURS:
            x = np.asarray(voice(440.0 * 2 ** ((m - 69) / 12.0), d, 1.0))
            # The level while the note is held (a plucked voice is judged by its whole ring).
            level.append(rms(x))
            spec = np.abs(np.fft.rfft(x)) ** 2
            fr = np.fft.rfftfreq(len(x), 1.0 / s.SR)
            cents.append(float((spec * fr).sum() / spec.sum()))
            highs.append(float(spec[(fr > 700) & (fr < 2500)].sum() / spec.sum()))
    return float(np.mean(level)), float(np.mean(cents)), float(np.mean(highs)), float(np.max(np.abs(x)))


def main():
    ref = measure(s32.marcato)
    print("%-13s level %.3f centroid %5.0f Hz mids %.3f" % (("marcato",) + ref[:3]))
    for name in s32.SIGNATURE_GAIN:
        lv, c, h, _ = measure(getattr(s32, name))
        print("%-13s level %.3f centroid %5.0f Hz mids %.3f  gain to match: %.2f" % (name, lv, c, h, s32.SIGNATURE_GAIN[name] * ref[0] / lv))


DEMO = (("kingdom", "courtyard"), ("goblin", "crypt"), ("skeleton", "graveyard"), ("orc", "warcamp"),
        ("troll", "troll_caverns"), ("demon", "ember_forge"), ("dragonkin", "dragons_roost"))


def demo(out_path, seconds=14.0):
    import music_lib as m
    parts = []
    for land, name in DEMO:
        track = copy.copy(m.TRACKS[name])
        voice = m.SIGNATURE[land] if land != "kingdom" else s32.marcato
        keep = [ch for ch in track.channels if ch.inst is voice and ch.events]
        first = min(e[0] for ch in keep for e in ch.events)
        track.channels = keep + [ch for ch in track.channels if ch.inst in (s32.drone, s32.throat_sing)]
        track.drums = []
        x = m.render(track)
        at = int(first * 60.0 / track.bpm / 4.0 * s.SR)
        cut = x[at: at + int(seconds * s.SR)].copy()
        fade = int(0.4 * s.SR)
        cut[-fade:] *= np.linspace(1.0, 0.0, fade)[:, None]
        parts += [cut, np.zeros((int(0.8 * s.SR), 2))]
        print("%-10s %-13s from %s" % (land, voice.__name__, name))
    pcm = (np.clip(np.concatenate(parts), -1, 1) * 32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "s16le", "-ar", str(s.SR), "-ac", "2", "-i", "-", out_path],
                   input=pcm, check=True)


if __name__ == "__main__":
    if len(sys.argv) > 2 and sys.argv[1] == "--demo":
        demo(sys.argv[2], float(sys.argv[3]) if len(sys.argv) > 3 else 14.0)
    else:
        main()
