"""The 32/64-bit finish of the sound effects: jingles played by real
instruments (brass, strings, timpani, a harp, bells, a choir), a room tail on
the big sounds, a low layer under the heavy blows, and a trimmed, soft-limited end. (Levels per group are the SoundDirector's volumes, set by the review of 2026-10-28.)

sfx_lib.build() runs every recipe through polish(), at the bank's sample rate.
"""
import numpy as np

import synth as s
import synth32 as s32
from synth import note, mix

# --- Room tails: (rule, reverb time, wet amount, tail seconds) ---
ROOMS = [
    ("jingle_", 1.0, 0.30, 0.7), ("chest_open", 0.8, 0.28, 0.5), ("gem_", 0.6, 0.25, 0.4), ("gate_", 0.8, 0.25, 0.4),
]

# --- A low layer under heavy blows: (rule, gain, seconds, start Hz, end Hz) ---
SUBS = [
    ("hit_", 0.0, 0, 0, 0),  # the dark sounds carry their own weight (dark.py)
    ("gem_destroyed", 0.5, 0.3, 80, 36),
]


def _prefix(rules, name):
    """Exact name, or a rule that is a prefix of the name."""
    best = None
    for rule in rules:
        key = rule[0]
        if name == key or name.startswith(key):
            if best is None or len(key) > len(best[0]):
                best = rule
    return best


def trim(x, floor=0.004, fade=0.01):
    """Cuts the silent end off a sound (a tail the ear can't hear costs bank
    size) and fades the last few milliseconds."""
    loud = np.nonzero(np.abs(x) > floor)[0]
    if len(loud) == 0:
        return x
    end = min(len(x), int(loud[-1] + fade * s.SR))
    x = x[:end].copy()
    n = min(len(x), int(fade * s.SR))
    x[-n:] *= np.linspace(1.0, 0.0, n)
    return x


def rms_db(x):
    x = np.asarray(x, dtype=float)
    return 20 * np.log10(max(float(np.sqrt(np.mean(x ** 2))), 1e-9))


def room(x, rt60, wet, tail):
    """A short reverb: the sound with a tail and a sense of space."""
    x = np.asarray(x, dtype=float)
    pad = np.concatenate([x, np.zeros(int(tail * s.SR))])
    rev = s32.reverb(pad, rt60, damp=5500).mean(axis=0)
    return pad + wet * rev * 2.0


def sub_layer(x, gain, dur, f0, f1):
    n = len(x)
    layer = s32.sine(np.concatenate([s.glide(f0, f1, dur, 0.6), np.full(max(0, s.n_samples(dur * 1.4) - s.n_samples(dur)), float(f1))]))
    layer = layer * s32.dec(len(layer) / s.SR, dur * 0.45, 0.002)
    out = np.zeros(max(n, len(layer)))
    out[:n] += x
    out[:len(layer)] += layer * gain
    return out


def polish(name, x):
    """The 32/64-bit finish of one sound (float in -1..1, at the bank's rate)."""
    x = np.asarray(x, dtype=float)
    sub = _prefix(SUBS, name)
    if sub and sub[1] > 0:
        x = sub_layer(x, *sub[1:])
    rm = _prefix(ROOMS, name)
    if rm:
        x = room(x, *rm[1:])
    x = trim(x)
    # A soft ceiling instead of a hard clip: peaks bend over, they don't buzz.
    peak = float(np.max(np.abs(x))) if len(x) else 0.0
    if peak > 0.92:
        x = np.tanh(x / peak * 1.1) / np.tanh(1.1) * 0.92
    return x


# --- Jingles, played by an orchestra ----------------------------------

def _play(notes, step, inst, gain=1.0, start=0.0):
    """notes: (name, beats) in a row; returns (array, delay) layers for mix()."""
    layers, t = [], start
    for name, beats in notes:
        d = beats * step
        if name not in ("-", "r"):
            layers.append((np.asarray(inst(note(name), d, 1.0)) * gain, t))
        t += d
    return layers


def jingle(kind):
    """The jingles (dark, 2026-11-07): low horns, a dark choir, timpani and
    taiko in minor and phrygian shapes. A win ends on a bare, hard-won major
    third, never a bright fanfare."""
    if kind == "fight":
        step = 0.1
        layers = (_play([("E3", 2), ("F3", 2), ("E3", 6)], step, s32.horn, 0.8)
                  + _play([("E2", 2), ("E2", 2), ("E2", 6)], step, s32.timpani, 0.8)
                  + _play([("E3", 10)], step, s32.choir, 0.35))
    elif kind == "victory":
        step = 0.14
        layers = []
        for root, at, beats in ((("D3", "F3", "A3"), 0, 4), (("Bb2", "F3", "Bb3"), 4, 4), (("D3", "F#3", "A3"), 8, 10)):
            for i, n_ in enumerate(root):
                layers += _play([(n_, beats)], step, s32.horn, 0.35 if i == 0 else 0.25, at * step)
                layers += _play([(n_, beats)], step, s32.choir, 0.25, at * step)
        layers += _play([("D2", 4), ("D2", 4), ("D2", 10)], step, s32.timpani, 0.7)
    elif kind == "defeat":
        step = 0.16
        layers = (_play([("E3", 3), ("D#3", 3), ("D3", 3), ("C#3", 8)], step, s32.strings, 0.7)
                  + _play([("A1", 3), ("G1", 3), ("F#1", 3), ("E1", 8)], step, s32.horn, 0.6)
                  + _play([("A1", 17)], step, s32.timpani, 0.8)
                  + _play([("A2", 17)], step, s32.choir, 0.35, 0.2))
    elif kind == "round_win":
        step = 0.12
        layers = (_play([("D3", 2), ("F3", 2), ("A3", 5)], step, s32.horn, 0.6)
                  + _play([("D2", 4), ("D2", 5)], step, s32.timpani, 0.7)
                  + _play([("D3", 9)], step, s32.choir, 0.3))
    elif kind == "hard_wave":
        step = 0.11
        layers = (_play([("E3", 2), ("E3", 1), ("F3", 1), ("E3", 2), ("B2", 4)], step, s32.horn, 0.8)
                  + _play([("E2", 10)], step, s32.timpani, 0.9)
                  + _play([("E2", 6), ("E1", 4)], step, s32.sub_bass, 0.6)
                  + [(s.lowpass(s32.white(s.n_samples(0.5), 5), 900) * s32.dec(0.5, 0.2) * 0.4, 0.0)])
    elif kind == "levelup":
        step = 0.1
        layers = (_play([("D3", 2), ("F3", 2), ("G3", 2), ("A3", 6)], step, s32.horn, 0.6)
                  + _play([("D3", 6), ("F#3", 6)], step, s32.choir, 0.35)
                  + _play([("A3", 6), ("A3", 6)], step, s32.choir, 0.25)
                  + _play([("D2", 6), ("D2", 6)], step, s32.timpani, 0.6))
    else:
        raise KeyError(kind)
    return s.finish(mix(*layers), 0.85)
