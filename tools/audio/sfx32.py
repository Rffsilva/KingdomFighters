"""The 32/64-bit finish of the sound effects: jingles played by real
instruments (brass, strings, timpani, a harp, bells, a choir), a room tail on
the big sounds, a low layer under the heavy blows, and the level of each
group of sounds (so swings, impacts and defense feedback sit where they should).

sfx_lib.build() runs every recipe through polish(), at the bank's sample rate.
"""
import numpy as np

import synth as s
import synth32 as s32
from synth import note, mix

# --- Levels: the loudness (RMS, dB full scale) each group is brought to. ---
# A rule matches a sound's name exactly or as a prefix ending in '_' (hit_);
# the first rule that matches wins. Sounds with no rule keep their recipe level.
LEVELS = [
    ("hit_super", -10.0), ("hit_", -11.5),
    ("swing_", -14.5),
    ("barrier_break", -12.0), ("barrier_hit", -14.0), ("armor_clang", -13.0), ("thorns_hit", -13.5),
    ("stagger", -14.0), ("dot_tick", -14.5), ("block_", -12.0), ("parry_ok_", -12.0),
    ("ui_move", -17.0), ("ui_tab", -17.0), ("ui_back", -16.0), ("ui_select", -15.0),
    ("ui_start", -13.0), ("ui_error", -14.0),
]

# --- Room tails: (rule, reverb time, wet amount, tail seconds) ---
ROOMS = [
    ("jingle_", 1.0, 0.30, 0.7), ("chest_open", 0.8, 0.28, 0.5), ("gem_", 0.6, 0.25, 0.4),
    ("super_start", 0.9, 0.30, 0.5), ("ultimate_start", 1.1, 0.32, 0.6), ("ko", 0.6, 0.25, 0.35),
    ("hit_super", 0.6, 0.28, 0.3), ("strike_", 0.7, 0.25, 0.35), ("area_", 0.7, 0.22, 0.35),
    ("gate_", 0.8, 0.25, 0.4), ("heal", 0.5, 0.25, 0.3),
    ("buff_", 0.5, 0.2, 0.25), ("barrier_break", 0.5, 0.25, 0.25), ("death_", 0.6, 0.2, 0.3),
]

# --- A low layer under heavy blows: (rule, gain, seconds, start Hz, end Hz) ---
SUBS = [
    ("hit_super", 0.55, 0.30, 100, 38), ("hit_blunt_h", 0.5, 0.22, 95, 42), ("hit_slash_h", 0.4, 0.2, 105, 45),
    ("hit_pierce_h", 0.4, 0.2, 105, 45), ("hit_fire_h", 0.4, 0.22, 90, 40), ("hit_ki_h", 0.45, 0.24, 90, 40),
    ("hit_lightning_h", 0.4, 0.2, 100, 44), ("hit_", 0.0, 0, 0, 0),
    ("ko", 0.5, 0.35, 85, 36), ("barrier_break", 0.4, 0.2, 110, 50), ("gem_destroyed", 0.5, 0.3, 80, 36),
    ("super_start", 0.45, 0.35, 80, 36), ("ultimate_start", 0.55, 0.45, 70, 32),
    ("area_shockwave", 0.5, 0.3, 90, 38), ("area_quake", 0.55, 0.4, 70, 32), ("strike_meteor", 0.5, 0.4, 80, 34),
    ("strike_pillar", 0.4, 0.3, 90, 40),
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
    lv = _prefix(LEVELS, name)
    if lv:
        x = x * 10 ** ((lv[1] - rms_db(x)) / 20.0)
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
    if kind == "fight":
        layers = (_play([("E4", 1), ("E4", 1), ("B4", 2), ("A4", 1), ("B4", 1), ("E5", 4)], 0.08, s32.brass, 0.6)
                  + _play([("E2", 2), ("B2", 2), ("E2", 4)], 0.08, s32.timpani, 0.8)
                  + _play([("E3", 10)], 0.08, s32.strings, 0.4))
    elif kind == "victory":
        step = 0.11
        layers = (_play([("C5", 1), ("E5", 1), ("G5", 1), ("C6", 3), ("G5", 1), ("C6", 1), ("E6", 6)], step, s32.brass, 0.55)
                  + _play([("E5", 1), ("G5", 1), ("C6", 1), ("E6", 3), ("C6", 1), ("E6", 1), ("G6", 6)], step, s32.strings, 0.35)
                  + _play([("C3", 3), ("G2", 3), ("C3", 2), ("G2", 2), ("C3", 4)], step, s32.timpani, 0.8)
                  + _play([("C4", 14)], step, s32.choir, 0.5, 0.35))
    elif kind == "defeat":
        step = 0.14
        layers = (_play([("E4", 3), ("D#4", 3), ("D4", 3), ("C#4", 8)], step, s32.strings, 0.7)
                  + _play([("A2", 3), ("G2", 3), ("F#2", 3), ("E2", 8)], step, s32.horn, 0.6)
                  + _play([("A1", 17)], step, s32.timpani, 0.8)
                  + _play([("A3", 17)], step, s32.choir, 0.35, 0.2))
    elif kind == "round_win":
        step = 0.09
        layers = (_play([("G4", 1), ("B4", 1), ("D5", 1), ("G5", 4)], step, s32.brass, 0.6)
                  + _play([("G2", 7)], step, s32.timpani, 0.7)
                  + _play([("D5", 7)], step, s32.strings, 0.3))
    elif kind == "hard_wave":
        step = 0.11
        layers = (_play([("E3", 2), ("E3", 1), ("F3", 1), ("E3", 2), ("B2", 4)], step, s32.horn, 0.8)
                  + _play([("E2", 10)], step, s32.timpani, 0.9)
                  + _play([("E2", 6), ("E1", 4)], step, s32.sub_bass, 0.6)
                  + [(s.lowpass(s32.white(s.n_samples(0.5), 5), 900) * s32.dec(0.5, 0.2) * 0.4, 0.0)])
    elif kind == "levelup":
        step = 0.07
        layers = (_play([("C5", 1), ("G4", 1), ("C5", 1), ("E5", 1), ("G5", 1), ("C6", 1), ("E6", 1), ("G6", 4)], step, s32.nylon, 0.9)
                  + _play([("C6", 1), ("E6", 1), ("G6", 1), ("C7", 4)], step, s32.bell, 0.5, 0.35)
                  + _play([("C3", 12)], step, s32.strings, 0.5)
                  + _play([("C4", 12)], step, s32.choir, 0.4, 0.2))
    else:
        raise KeyError(kind)
    return s.finish(mix(*layers), 0.85)
