"""Loudness and sanity numbers for the rendered music and the sound bank, for
checking by numbers what nobody can check by ear in a build machine:

  python3 tools/audio/music_stats.py                 table of every track
  python3 tools/audio/music_stats.py --png DIR       also a spectrogram per track

Per track: length, integrated loudness (LUFS, ffmpeg's ebur128), the
sample peak, the loudness range, the band energy split (bass / mid / high),
the stereo correlation (1 mono, 0 wide) and the jump at the loop seam. The
sound bank gets its loudest and average sound for comparing with the music.
"""
import argparse
import glob
import os
import re
import struct
import subprocess
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
MUSIC_DIR = os.path.join(ROOT, "audio", "music")
BANK = os.path.join(ROOT, "audio", "sfx.bank")


def decode(path, rate=32000):
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", path, "-f", "f32le", "-ac", "2", "-ar", str(rate), "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype="<f4").reshape(-1, 2).astype(np.float64), rate


def ebur128(path):
    out = subprocess.run(["ffmpeg", "-nostats", "-i", path, "-af", "ebur128=peak=true", "-f", "null", "-"],
                         capture_output=True, text=True).stderr
    tail = out[out.rfind("Summary:"):]
    lufs = float(re.search(r"I:\s+(-?[\d.]+) LUFS", tail).group(1))
    lra = float(re.search(r"LRA:\s+(-?[\d.]+) LU", tail).group(1))
    tp = float(re.search(r"Peak:\s+(-?[\d.]+) dBFS", tail).group(1))
    return lufs, lra, tp


def bands(x, rate):
    mono = x.mean(axis=1)
    spec = np.abs(np.fft.rfft(mono)) ** 2
    freqs = np.fft.rfftfreq(len(mono), 1.0 / rate)
    total = spec.sum() or 1.0
    return [spec[(freqs >= lo) & (freqs < hi)].sum() / total for lo, hi in ((0, 200), (200, 2000), (2000, 16000))]


def track_row(path):
    x, rate = decode(path)
    lufs, lra, tp = ebur128(path)
    b = bands(x, rate)
    left, right = x[:, 0], x[:, 1]
    corr = float(np.corrcoef(left, right)[0, 1])
    seam = float(np.abs(x[0] - x[-1]).max())
    return dict(name=os.path.basename(path)[:-4], seconds=len(x) / rate, lufs=lufs, lra=lra, tp=tp,
                peak=float(np.abs(x).max()), rms=float(np.sqrt((x ** 2).mean())), bands=b, corr=corr, seam=seam)


def bank_rows(path=BANK):
    data = open(path, "rb").read()
    version, rate, count = struct.unpack_from("<HIH", data, 4)
    at = 12
    entries = []
    for _ in range(count):
        n = data[at]
        name = data[at + 1:at + 1 + n].decode()
        at += 1 + n
        off, ln = struct.unpack_from("<II", data, at)
        at += 8
        entries.append((name, off, ln))
    base = at
    width = 2 if version >= 2 else 1
    rows = []
    for name, off, ln in entries:
        raw = data[base + off:base + off + ln]
        a = (np.frombuffer(raw, dtype="<i2") / 32768.0) if width == 2 else (np.frombuffer(raw, dtype=np.int8) / 127.0)
        rows.append((name, len(a) / rate, float(np.abs(a).max()), float(np.sqrt((a ** 2).mean()))))
    return rate, width, rows


def spectrogram_png(path, out):
    """A log-frequency spectrogram (40 Hz at the bottom, 11 kHz at the top, 70 dB of range)."""
    from PIL import Image
    x, rate = decode(path, 22050)
    mono = x.mean(axis=1)
    n, hop = 2048, 1024
    win = np.hanning(n)
    freqs = np.fft.rfftfreq(n, 1.0 / rate)
    edges = np.geomspace(40, 11000, 161)
    rows = []
    frames = [np.abs(np.fft.rfft(mono[i:i + n] * win)) ** 2 for i in range(0, len(mono) - n, hop)]
    sp = np.array(frames).T
    for lo, hi in zip(edges[:-1], edges[1:]):
        sel = (freqs >= lo) & (freqs < hi)
        rows.append(sp[sel].sum(axis=0) if sel.any() else sp[np.argmin(abs(freqs - lo))] * 0)
    sp = 10 * np.log10(np.array(rows)[::-1] + 1e-12)
    sp = np.clip((sp - sp.max() + 70) / 70, 0, 1)
    Image.fromarray((sp * 255).astype(np.uint8)).resize((1400, 320)).save(out)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--png", metavar="DIR")
    args = ap.parse_args()
    print("%-14s %5s %7s %6s %6s %5s  %-16s %5s %6s" % ("track", "sec", "LUFS", "LRA", "TP", "peak", "bass/mid/high %", "corr", "seam"))
    for path in sorted(glob.glob(os.path.join(MUSIC_DIR, "*.ogg"))):
        r = track_row(path)
        print("%-14s %5.1f %7.1f %6.1f %6.1f %5.2f  %4.0f/%3.0f/%3.0f        %5.2f %6.3f" % (
            r["name"], r["seconds"], r["lufs"], r["lra"], r["tp"], r["peak"], *(100 * v for v in r["bands"]), r["corr"], r["seam"]))
        if args.png:
            os.makedirs(args.png, exist_ok=True)
            spectrogram_png(path, os.path.join(args.png, r["name"] + ".png"))
    if os.path.exists(BANK):
        rate, width, rows = bank_rows()
        rms = np.array([r[3] for r in rows])
        peaks = np.array([r[2] for r in rows])
        print("\nsound bank: %d sounds, %d Hz, %d-bit; peak %.2f..%.2f; rms median %.3f, p90 %.3f, max %.3f (%s)" % (
            len(rows), rate, 8 * width, peaks.min(), peaks.max(), np.median(rms), np.percentile(rms, 90), rms.max(),
            max(rows, key=lambda r: r[3])[0]))


if __name__ == "__main__":
    main()
