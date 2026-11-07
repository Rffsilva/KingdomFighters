"""The dark building blocks (2026-11-07, Ricardo picked "Grit and dread"):
the parts every rebuilt sound effect is made of, so the weight of a blow
lands in the 120 to 600 Hz band laptop and phone speakers play, instead of
a sub drop only good speakers hear (see .claude/skills/sound-bible).

  body       the weight: a low drop with its harmonics, driven into saturation
  crunch     the front of a blow: short band-limited noise, rolled off at TOP
  thud       flesh: damp, low, filtered noise
  rumble     a long low noise under the heaviest blows
  sub        a little sub for good speakers, never the only weight
  resonator  struck metal: inharmonic partials that fall a little as they ring
  throat     a cry: a buzzing source through two moving formants
  room       the style's room (a stone hall, RT seconds)
  level      brings a sound to a loudness (RMS dB), soft-limiting the peaks

Noise comes from synth's generator, which sfx_lib.build() seeds by the
sound's name, so every run gives the same bytes.
"""
import numpy as np

import synth as s
import synth32 as s32

# --- The style's knobs ("Grit and dread") ---
DRIVE = 4.0          # how hard the bodies are driven (more harmonics in the body band)
TOP = 3000           # crunches roll off here: no hiss over it
RT = 1.3             # the room's reverb time, seconds
WET = 0.35           # how much room


def n(sec):
    return max(1, int(sec * s.SR))


def t(sec):
    return np.arange(n(sec)) / s.SR


def env_dec(sec, tau, attack=0.001):
    tt = t(sec)
    return np.clip(tt / max(attack, 1e-4), 0, 1) * np.exp(-tt / max(tau, 1e-4))


def glide_phase(f0, f1, sec, curve=2.0):
    k = (t(sec) / sec) ** (1 / curve)
    return 2 * np.pi * np.cumsum(f0 * (f1 / f0) ** k) / s.SR


def sat(x, drive):
    return np.tanh(x * drive) / np.tanh(drive)


def lp(x, hz):
    return s32.lp(np.asarray(x, float), hz, 2)


def hp(x, hz):
    return s32.hp(np.asarray(x, float), hz)


def bp(x, lo, hi):
    return lp(hp(x, lo), hi)


def noise(sec):
    return s._rng.standard_normal(n(sec))


def mix(*parts):
    """Each part is a signal or (signal, start seconds, gain)."""
    items = []
    for p in parts:
        if isinstance(p, tuple):
            items.append(p if len(p) == 3 else (p[0], p[1], 1.0))
        else:
            items.append((p, 0.0, 1.0))
    total = max(int(st * s.SR) + len(x) for x, st, _ in items)
    out = np.zeros(total)
    for x, st, g in items:
        i = int(st * s.SR)
        out[i:i + len(x)] += np.asarray(x, float) * g
    return out


# --- Blocks --------------------------------------------------------------

def body(f0, f1, sec, drive=None, tau=None):
    ph = glide_phase(f0, f1, sec)
    x = np.sin(ph) + 0.6 * np.sin(2 * ph + 0.3) + 0.25 * np.sin(3 * ph + 0.7)
    x = sat(x * env_dec(sec, tau or sec * 0.35, 0.0015), drive or DRIVE)
    return hp(lp(x, 1000), 60)


def crunch(sec, lo=1300, hi=None, tau=0.012):
    return bp(noise(sec), lo, hi or TOP) * env_dec(sec, tau, 0.0005)


def thud(sec, hz=500):
    return bp(noise(sec), 140, hz) * env_dec(sec, sec * 0.25, 0.001) * 3.0


def rumble(sec, hz=180):
    return bp(noise(sec), 55, hz) * env_dec(sec, sec * 0.45, 0.01) * 2.0


def sub(f0, f1, sec):
    return np.sin(glide_phase(f0, f1, sec)) * env_dec(sec, sec * 0.4, 0.004)


def resonator(f, sec, ratios=(1.0, 2.76, 5.40, 8.93, 13.34), taus=(0.5, 0.32, 0.2, 0.12, 0.07), drop=0.985):
    out = 0
    for i, (r, tau) in enumerate(zip(ratios, taus)):
        ph = glide_phase(f * r, f * r * drop, sec, 1.0)
        out = out + np.sin(ph + i) * env_dec(sec, tau * sec / 0.6, 0.0005) / (1 + 0.6 * i)
    return out


def throat(f0, f1, sec, vowels, rasp=0.3, breath=0.25, drive=1.5):
    ph = glide_phase(f0, f1, sec, 1.0)
    src = (2 * ((ph / (2 * np.pi)) % 1.0) - 1) * (1 - rasp) + noise(sec) * rasp
    src = src * (1 + 0.25 * np.sin(2 * np.pi * 9 * t(sec)))
    (a1, a2), (b1, b2) = vowels
    half = n(sec) // 2
    out = np.zeros(n(sec))
    for k, (f1_, f2_) in enumerate([(a1, a2), (b1, b2)]):
        seg = src[k * half:(k + 1) * half + 400][:n(sec) - k * half]
        f = bp(seg, f1_ * 0.75, f1_ * 1.3) * 1.4 + bp(seg, f2_ * 0.8, f2_ * 1.25) * 0.7
        out[k * half:k * half + len(f)] += f * np.hanning(len(f)) ** 0.3
    out += lp(hp(noise(sec), 1500), 5000) * breath * 0.3
    shape = np.minimum(1, t(sec) / 0.02) * np.exp(-t(sec) / (sec * 0.55))
    return sat(out * shape * 2, drive)


def swish(sec, hi, lo, peak=0.4, q=0.6):
    """Air moving: noise through a band that slides from `hi` to `lo` Hz,
    swelling to its loudest at `peak` of the way through."""
    x = noise(sec)
    cut = hi * (lo / hi) ** (t(sec) / sec)
    out = np.zeros(len(x))
    a = b = 0.0
    for i in range(len(x)):
        k = 1.0 - np.exp(-2 * np.pi * cut[i] / s.SR)
        a += k * (x[i] - a)
        b += k * (a - b)
        out[i] = b
    out = out - q * lp(out, max(lo * 0.5, 40))
    tt = t(sec) / sec
    shape = np.where(tt < peak, (tt / peak) ** 1.5, ((1 - tt) / (1 - peak)) ** 1.2)
    return out * shape


def room(x, rt=None, wet=None):
    rt = rt or RT
    wet = WET if wet is None else wet
    pad = np.concatenate([np.asarray(x, float), np.zeros(n(rt))])
    rev = s32.reverb(pad, rt)
    rev = (rev[0] + rev[1]) * 0.5
    # The room swells in over its first 40 ms, so the blow itself stays the peak.
    rev *= np.minimum(1.0, np.arange(len(rev)) / s.SR / 0.04)
    return pad + rev * wet


def punch(x, boost=0.6, tau=0.012):
    """Lifts the first few milliseconds so the blow lands at once (a layer
    that swells later must not become the peak)."""
    x = np.asarray(x, float)
    return x * (1 + boost * np.exp(-np.arange(len(x)) / (tau * s.SR)))


def level(x, db, floor_db=-40.0):
    """The sound at `db` RMS (full scale 1) over its audible length (the
    tail under `floor_db` from its peak is cut first, as the bank's polish
    would), peaks bent under 0.9."""
    x = np.asarray(x, float)
    x = x - x.mean()
    loud = np.nonzero(np.abs(x) > np.abs(x).max() * 10 ** (floor_db / 20.0))[0]
    if len(loud):
        x = x[:loud[-1] + 1]
    rms = float(np.sqrt(np.mean(x ** 2))) or 1e-9
    x = x * (10 ** (db / 20.0) / rms)
    peak = float(np.abs(x).max())
    if peak > 0.9:
        # Bend the peaks under 0.9 and keep the loudness asked for.
        y = np.tanh(x / peak * 1.5) / np.tanh(1.5) * 0.9
        x = y * min(10 ** (db / 20.0) / (float(np.sqrt(np.mean(y ** 2))) or 1e-9), 1.0)
    return x
