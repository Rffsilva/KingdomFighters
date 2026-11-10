"""The space of each place (2026-11-10): the tails SoundSpace plays under a
sound, and the same space applied to a sound off line (for listening files).

The web build cannot run a reverb (it plays samples; bus effects skip them),
so a place's space is made of what does work there (data/audio/spaces.json):
  - echoes: the game plays the same sound again, later and quieter (`taps`);
  - a tail: a baked wash of the room, played under the sound. Two per space:
    `<space>_low` under blows (the room's body) and `<space>_ring` under
    steel (an octave and a half up, thinner). Noise through the room's band,
    rising over its pre-delay and dying over its length; a cave's has lumps
    (late returns), a forge's rings like plate.

  python3 tools/gen_audio.py --space          renders audio/space/*.ogg
"""
import json
import os
import zlib

import numpy as np

import synth32 as s32

SR = 32000
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
SPACES_PATH = os.path.join(ROOT, "data", "audio", "spaces.json")
SPACE_DIR = os.path.join(ROOT, "audio", "space")
## Every tail's level over its first TAIL_REF_S seconds is spaces.json's `tail_rms_db` (dB full scale,
## RMS); the game sets how loud it plays from the sound's volume, the space's low_db / ring_db and
## `source_ref_db` (the level of a typical blow in the bank over the same time).
TAIL_REF_S = 0.3
KINDS = ("low", "ring")
## The ring tail sits this much higher than the low one (a factor on the band's edges).
RING_SHIFT = 2.8
## Plate partials of a forge's tail, over its band's low edge.
METAL = (1.0, 2.76, 5.4, 8.93)


def load():
    with open(SPACES_PATH) as f:
        return json.load(f)


TAIL_RMS_DB = float(load()["tail_rms_db"])


def tail_names(data=None):
    data = data or load()
    return ["%s_%s" % (name, kind) for name, sp in data["spaces"].items() if sp.get("tail") for kind in KINDS]


def tail(space, kind, data=None):
    """One tail as a mono float array."""
    data = data or load()
    spec = data["spaces"][space]["tail"]
    seconds = float(spec["seconds"]) * (0.8 if kind == "ring" else 1.0)
    lo, hi = spec["band"]
    if kind == "ring":
        lo, hi = lo * RING_SHIFT, min(hi * RING_SHIFT, 5200)
    n = int(SR * (seconds + 0.15))
    rng = np.random.default_rng(zlib.crc32(("%s_%s" % (space, kind)).encode()))
    t = np.arange(n) / SR
    x = s32.lp(s32.hp(rng.standard_normal(n), lo), hi, 2)
    # The room answers after its pre-delay, swells quickly and dies to -60 dB over its length.
    pre = spec.get("pre_ms", 20) / 1000.0
    rise = np.clip((t - pre) / 0.03, 0.0, 1.0)
    env = rise * 10 ** (-3.0 * np.clip(t - pre, 0.0, None) / seconds)
    # A cavern's late returns: lumps in the tail.
    for k in range(int(spec.get("lumps", 0))):
        at = pre + seconds * (0.12 + 0.6 * rng.random())
        env = env * (1.0 + 0.9 * np.exp(-((t - at) / 0.035) ** 2))
    x = x * env
    metal = float(spec.get("metal", 0.0))
    if metal > 0.0:
        base = lo * (1.6 if kind == "ring" else 1.1)
        ring = sum(np.sin(2 * np.pi * base * r * (1.0 - 0.01 * t) * t + k) / (k + 1) for k, r in enumerate(METAL) if base * r < SR * 0.4)
        x = x + metal * ring * env * float(np.sqrt(np.mean(x[: int(SR * TAIL_REF_S)] ** 2))) * 1.4
    # The end fades to nothing (no click when the file stops).
    fade = int(SR * 0.05)
    x[-fade:] *= np.linspace(1.0, 0.0, fade)
    ref = float(np.sqrt(np.mean(x[int(SR * pre): int(SR * (pre + TAIL_REF_S))] ** 2))) or 1e-9
    return np.clip(x * (10 ** (TAIL_RMS_DB / 20.0) / ref), -0.98, 0.98)


def carry_of(sound, data):
    """How much a sound excites the space (the longest matching prefix in `carry`), 0 for none."""
    best = ""
    for prefix in data["carry"]:
        if sound.startswith(prefix) and len(prefix) > len(best):
            best = prefix
    return float(data["carry"][best]) if best else 0.0


def rings(sound, data):
    return any(sound.startswith(p) for p in data["ring"])


def apply(samples, sound, space, rate=SR, data=None):
    """What the game plays for `sound` in `space`: the sound, its echoes and its tail (mono float array)."""
    data = data or load()
    sp = data["spaces"][space]
    carry = carry_of(sound, data)
    x = np.asarray(samples, dtype=float)
    taps = sp.get("taps", []) if carry > 0 else []
    spec = sp.get("tail") if carry > 0 else None
    wash = None
    if spec:
        kind = "ring" if rings(sound, data) else "low"
        wash = tail(space, kind, data) * carry * 10 ** (spec[kind + "_db"] / 20.0) / 10 ** (TAIL_RMS_DB / 20.0) * float(np.sqrt(np.mean(x[: int(rate * 0.3)] ** 2)))
        if rate != SR:
            wash = np.interp(np.arange(int(len(wash) * rate / SR)) * SR / rate, np.arange(len(wash)), wash)
    n = len(x) + int(rate * max([ms for ms, _ in taps] + [0]) / 1000.0)
    n = max(n, len(wash) if wash is not None else 0)
    out = np.zeros(n)
    out[: len(x)] += x
    for ms, db in taps:
        at = int(rate * ms / 1000.0)
        out[at: at + len(x)] += x * carry * 10 ** (db / 20.0)
    if wash is not None:
        out[: len(wash)] += wash
    return out
