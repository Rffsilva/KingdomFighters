"""The impact ladder as the game would layer it (the impact pass, 2026-11-11): five moments, one per rung,
each about a second apart, so the rungs can be told apart blind, and the numbers behind them.

  python3 tools/audio/impact_ladder.py out.mp3 [--bank audio/sfx.bank]

  1 a Combo hit (a hammer jab)          swing, then hit_<kind>_l
  2 a Combo ender or Unique              swing, then hit_<kind>_h
  3 a Special landing (fire)             cast, then hit_fire_h + blast_fire, aftermath_embers settling after
  4 a Super                              super_start (the inhale and its cut), swing, then hit_<kind>_h +
                                         blast_<kind> + hit_super + blast_boom and the victim's cry
  5 a big Super (2 or 3 bars) that kills ultimate_start, a breath of silence, then all of rung 4 louder,
                                         kill_flesh and aftermath_debris

RUNGS holds the layers of each rung's landing with their gains relative to the hit; the script solves one gain
per rung so its blow (the RMS of the first 250 ms, as sound_audit.blow_db) lands on TARGET_DB, and prints the
multiplier every layer gets in the end: those are the numbers SoundDirector should play them at (docs/design/
audio.md, "The impact ladder"). The whole file is then scaled by one gain, so the differences are real.
"""
import argparse
import os
import subprocess
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import sound_audit as sa  # noqa: E402

## Where each rung's blow should land (dB RMS of its first 250 ms, the game's volumes applied, before the
## player's sliders): 2 to 3 dB a rung, the spec's -18 / -15 / -12 / -10 / -8.
TARGET_DB = [-18.0, -15.0, -12.0, -10.0, -8.0]
## The swing and a Skill's start sound, as SoundDirector plays them today (SWING_VOLUME; 0.6 for a start).
SWING_VOLUME = 0.7
START_VOLUME = 0.6
## Each rung's landing: (sound, gain against the hit, delay in seconds). {k} is the moment's kind of hit.
RUNGS = [
    [("hit_{k}_l", 1.0, 0.0)],
    [("hit_{k}_h", 1.0, 0.0)],
    [("hit_{k}_h", 1.0, 0.0), ("blast_{k}", 0.9, 0.008), ("aftermath_{after}", 0.9, 0.06)],
    [("hit_{k}_h", 1.0, 0.0), ("blast_{k}", 0.9, 0.008), ("hit_super", 1.0, 0.016), ("blast_boom", 0.9, 0.0),
     ("pain_orc", 0.7, 0.03)],
    [("hit_{k}_h", 1.0, 0.0), ("blast_{k}", 0.9, 0.008), ("hit_super", 1.0, 0.016), ("blast_boom", 1.2, 0.0),
     ("kill_flesh", 0.8, 0.01), ("aftermath_{after}", 1.0, 0.08)],
]
## The five moments: kind of hit, what settles after, the lead-in (sound, volume, start), and when it lands.
MOMENTS = [
    dict(k="blunt", after="debris", lead=[("swing_blunt_l", SWING_VOLUME, 0.0)], land=0.09),
    dict(k="blunt", after="debris", lead=[("swing_blunt_h", SWING_VOLUME, 0.0)], land=0.16),
    dict(k="fire", after="embers", lead=[("cast_fire", START_VOLUME, 0.0)], land=0.45),
    dict(k="slash", after="debris", lead=[("super_start", 1.0, 0.0), ("swing_slash_h", SWING_VOLUME, 0.40)], land=0.50),
    dict(k="blunt", after="debris", lead=[("ultimate_start", 1.0, 0.0)], land=0.90),
]
GAP = 1.0


def lay(parts, rate):
    end = max(int(at * rate) + len(x) for x, g, at in parts)
    out = np.zeros(end)
    for x, g, at in parts:
        i = int(at * rate)
        out[i:i + len(x)] += x * g
    return out


def landing(sounds, rate, rung, moment, gain=1.0):
    parts = []
    for name, g, at in RUNGS[rung]:
        name = name.format(k=moment["k"], after=moment["after"])
        parts.append((sounds[name], g * gain, at))
    return lay(parts, rate)


def stats(x, rate):
    peak = float(np.abs(x).max())
    rms = float(np.sqrt(np.mean(x ** 2)))
    loud = np.nonzero(np.abs(x) > peak * 10 ** (-40 / 20.0))[0]
    return dict(blow=sa.blow_db(x, rate), body=sa.body_energy_db(x, rate), crest=20 * np.log10(peak / rms),
                peak=20 * np.log10(peak), seconds=(loud[-1] + 1) / rate, early=sa.early_high(x, rate))


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("out")
    ap.add_argument("--bank", default=sa.BANK)
    args = ap.parse_args()
    sounds, rate = sa.read_bank(args.bank)
    pieces = []
    print("rung  blow dB  body dB  crest  peak dB  length  crack  layers (multiplier, delay)")
    for rung, moment in enumerate(MOMENTS):
        unity = landing(sounds, rate, rung, moment)
        gain = 10 ** ((TARGET_DB[rung] - sa.blow_db(unity, rate)) / 20.0)
        land = landing(sounds, rate, rung, moment, gain)
        st = stats(land, rate)
        layers = ", ".join("%s x%.2f%s" % (n.format(k=moment["k"], after=moment["after"]), g * gain,
                                           " +%d ms" % (at * 1000) if at else "") for n, g, at in RUNGS[rung])
        print("%d    %6.1f   %6.1f  %5.1f   %6.1f  %5.2fs  %5.2f  %s" % (
            rung + 1, st["blow"], st["body"], st["crest"], st["peak"], st["seconds"], st["early"], layers))
        lead = [(sounds[n], v, at) for n, v, at in moment["lead"]]
        pieces.append(lay(lead + [(land, 1.0, moment["land"])], rate))
    gap = np.zeros(int(GAP * rate))
    x = np.concatenate([np.concatenate([p, gap]) for p in pieces])
    k = 0.89 / max(float(np.abs(x).max()), 1e-9)
    print("whole file scaled by %.2f (%.1f dB) so its loudest peak is 0.89" % (k, 20 * np.log10(k)))
    pcm = (np.clip(x * k, -1, 1) * 32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "s16le", "-ar", str(rate), "-ac", "1", "-i", "-",
                    "-b:a", "192k", args.out], input=pcm, check=True)
    print("%s: %.1f s" % (args.out, len(x) / rate))


if __name__ == "__main__":
    main()
