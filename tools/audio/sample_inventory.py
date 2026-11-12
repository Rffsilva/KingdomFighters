"""Numbers for choosing raw recordings without ears: decodes every audio file under a folder to mono
32 kHz and prints, per file (and per event, for files that hold several hits in a row), what a
sound designer would listen for.

  python3 -I tools/audio/sample_inventory.py <folder> [--json out.json] [--events] [--grep text]

Per file or event:
  dur      seconds (an event: from its onset to the next event or the end)
  peak     dBFS
  onset    seconds from the file's start to the first sample at a tenth of the peak
  cent30   spectral centroid (Hz) of the first 30 ms from the onset: how bright the attack is
  low      energy share under 150 Hz (sub and boom)
  body     energy share 150 to 600 Hz (the weight a laptop or phone can play)
  high     energy share over 2.5 kHz (crack, hiss, sizzle)
  early    share over 2.5 kHz of the first 20 ms from the onset (the crack; sound_audit's DULL reads the same)
  dec30    seconds from the peak until the envelope stays 30 dB under it (ringing metal is long)
  events   how many separate hits the file holds (onsets with at least EVENT_GAP of quiet between)

The shares are taken over the first SHARE_WINDOW seconds from the onset (the blow, not a long tail).
Files are data: they are only decoded by ffmpeg, never run.
"""
import argparse
import json
import os
import subprocess
import sys

import numpy as np

SR = 32000
EXTS = (".wav", ".ogg", ".mp3", ".flac", ".aif", ".aiff")
SHARE_WINDOW = 0.4
EVENT_GAP = 0.12
EVENT_FLOOR_DB = -32.0


def decode(path, rate=SR):
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", path, "-f", "f32le", "-ac", "1", "-ar", str(rate), "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype="<f4").astype(np.float64)


def envelope(x, rate=SR, ms=5.0):
    w = max(1, int(rate * ms / 1000.0))
    return np.sqrt(np.convolve(x ** 2, np.ones(w) / w, mode="same") + 1e-18)


def shares(seg, rate=SR):
    if len(seg) < 64:
        return 0.0, 0.0, 0.0
    spec = np.abs(np.fft.rfft(seg * np.hanning(len(seg)))) ** 2
    f = np.fft.rfftfreq(len(seg), 1.0 / rate)
    t = spec.sum() or 1.0
    return (float(spec[f < 150].sum() / t), float(spec[(f >= 150) & (f < 600)].sum() / t),
            float(spec[f >= 2500].sum() / t))


def centroid(seg, rate=SR):
    if len(seg) < 32:
        return 0.0
    spec = np.abs(np.fft.rfft(seg * np.hanning(len(seg)), 2048)) ** 2
    f = np.fft.rfftfreq(2048, 1.0 / rate)
    return float((spec * f).sum() / (spec.sum() or 1.0))


def measure(x, rate=SR):
    """The numbers of one sound (x starts anywhere before its onset)."""
    peak = float(np.abs(x).max()) if len(x) else 0.0
    if peak <= 0:
        return None
    on = int(np.argmax(np.abs(x) > 0.1 * peak))
    env = envelope(x, rate)
    pk = int(np.argmax(env))
    above = np.nonzero(env[pk:] > env[pk] * 10 ** (-30 / 20.0))[0]
    dec = float(above[-1] / rate) if len(above) else 0.0
    low, body, high = shares(x[on:on + int(SHARE_WINDOW * rate)], rate)
    seg = x[max(0, on - int(0.001 * rate)):on + int(0.02 * rate)]
    early = shares(np.concatenate([seg, np.zeros(max(0, 64 - len(seg)))]), rate)[2]
    return dict(dur=round(len(x) / rate, 3), peak=round(20 * np.log10(peak), 1), onset=round(on / rate, 3),
                cent30=round(centroid(x[on:on + int(0.03 * rate)], rate)), low=round(low, 3), body=round(body, 3),
                high=round(high, 3), early=round(early, 3), dec30=round(dec, 3))


def events(x, rate=SR):
    """Start and end samples of each separate hit: the envelope over EVENT_FLOOR_DB of the file's peak,
    split where it stays under that for EVENT_GAP."""
    env = envelope(x, rate, 10.0)
    loud = env > env.max() * 10 ** (EVENT_FLOOR_DB / 20.0)
    spans, start, quiet = [], None, 0
    gap = int(EVENT_GAP * rate)
    for i in range(0, len(loud), 64):
        if loud[i]:
            if start is None:
                start = i
            quiet = 0
        elif start is not None:
            quiet += 64
            if quiet >= gap:
                spans.append((start, i - quiet + 64))
                start, quiet = None, 0
    if start is not None:
        spans.append((start, len(x)))
    return [(max(0, a - int(0.01 * rate)), b) for a, b in spans if b - a > int(0.02 * rate)]


def walk(folder):
    for root, _, files in os.walk(folder):
        for f in sorted(files):
            if f.lower().endswith(EXTS) and not f.startswith("._"):
                yield os.path.join(root, f)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("folder")
    ap.add_argument("--json")
    ap.add_argument("--events", action="store_true", help="a row per event too")
    ap.add_argument("--grep", default="")
    args = ap.parse_args()
    rows = []
    for path in walk(args.folder):
        rel = os.path.relpath(path, args.folder)
        if args.grep.lower() not in rel.lower():
            continue
        try:
            x = decode(path)
        except subprocess.CalledProcessError:
            print("cannot decode", rel, file=sys.stderr)
            continue
        m = measure(x)
        if not m:
            continue
        ev = events(x)
        m.update(file=rel, events=len(ev))
        rows.append(m)
        if args.events and len(ev) > 1:
            for k, (a, b) in enumerate(ev):
                e = measure(x[a:b])
                if e:
                    e.update(file="%s#%d@%.2f" % (rel, k, a / SR), events=1)
                    rows.append(e)
    print("%-70s %6s %6s %6s %6s %5s %5s %5s %5s %6s %3s" % ("file", "dur", "peak", "onset", "cent30", "low", "body", "high",
                                                            "early", "dec30", "ev"))
    for r in rows:
        print("%-70s %6.2f %6.1f %6.3f %6d %5.2f %5.2f %5.2f %5.2f %6.2f %3d" % (
            r["file"][-70:], r["dur"], r["peak"], r["onset"], r["cent30"], r["low"], r["body"], r["high"], r["early"], r["dec30"],
            r["events"]))
    if args.json:
        with open(args.json, "w") as f:
            json.dump(rows, f, indent=1)


if __name__ == "__main__":
    main()
