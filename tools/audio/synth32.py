"""The 32/64-bit voices: what a PlayStation, Saturn or N64 sound chip played.
Band-limited oscillators (no hard aliasing), detuned stacks, filtered
envelopes, sampled-style drums, plucked strings, FM pianos and bells, a
choir, and the effects those machines leaned on: a chorus, a stereo echo
and a room reverb. All plain numpy on top of synth.py, all original
synthesis (no recordings, no samples of anyone's work).

Voices return a mono float array; the music renderer pans and sends them.
"""
import numpy as np

import synth as s
from synth import const, note, n_samples

TWO_PI = 2 * np.pi


# --- Band-limited oscillators ------------------------------------------

def _blep(t, dt):
    """The polyBLEP correction that rounds a saw's jump (no aliasing)."""
    out = np.zeros_like(t)
    lo = t < dt
    x = t[lo] / dt[lo]
    out[lo] = x + x - x * x - 1.0
    hi = t > 1.0 - dt
    x = (t[hi] - 1.0) / dt[hi]
    out[hi] = x * x + x + x + 1.0
    return out


def blsaw(freq, phase0=0.0):
    freq = np.asarray(freq, dtype=float)
    dt = np.clip(freq / s.SR, 1e-6, 0.45)
    t = (np.cumsum(dt) + phase0) % 1.0
    out = 2.0 * t - 1.0 - _blep(t, dt)
    return np.where(freq > 0, out, 0.0)


def blpulse(freq, duty=0.5):
    freq = np.asarray(freq, dtype=float)
    dt = np.clip(freq / s.SR, 1e-6, 0.45)
    t = np.cumsum(dt) % 1.0
    t2 = (t + duty) % 1.0
    out = (2.0 * t - 1.0 - _blep(t, dt)) - (2.0 * t2 - 1.0 - _blep(t2, dt))
    return np.where(freq > 0, out, 0.0)


def sine(freq, phase0=0.0):
    freq = np.asarray(freq, dtype=float)
    return np.where(freq > 0, np.sin(TWO_PI * (np.cumsum(freq / s.SR) + phase0)), 0.0)


def stack(freq, detune_cents=(-9, 0, 9), wave=blsaw):
    """Detuned copies of one wave (a supersaw, a string section)."""
    out = 0.0
    for k, c in enumerate(detune_cents):
        out = out + wave(np.asarray(freq, dtype=float) * 2 ** (c / 1200.0), k * 0.31)
    return out / len(detune_cents)


def lp(x, cutoff, poles=2):
    """A steeper lowpass: the one-pole run `poles` times."""
    x = np.asarray(x, dtype=float)
    for _ in range(poles):
        x = np.asarray(s.lowpass(x, cutoff))
    return x


def hp(x, cutoff):
    return np.asarray(s.highpass(x, cutoff))


def bright(x, dark, light, seconds, rise=0.12):
    """A filter that opens as a note starts (a brass or synth attack): the
    dark and bright versions of the tone blended over `rise` seconds."""
    x = np.asarray(x, dtype=float)
    e = np.clip(np.arange(len(x)) / (rise * s.SR), 0.0, 1.0)
    return lp(x, dark) * (1.0 - e) + lp(x, light) * e


def white(n, seed):
    return np.random.default_rng(seed).uniform(-1.0, 1.0, n)


def env(seconds, a=0.01, d=0.1, sus=0.7, r=0.1):
    return np.asarray(s.adsr(seconds, a, d, sus, r))


def dec(seconds, tau, attack=0.002):
    return np.asarray(s.decay(seconds, tau, attack))


def vib(freq, dur, rate=5.4, depth=0.25, delay=0.2):
    return s.vibrato(freq, rate, depth, delay)


# --- Melodic voices: f is a frequency in Hz, dur in seconds, v a velocity ---

def strings(f, dur, v):
    d = dur + 0.3
    x = stack(vib(const(f, d), d, 5.0, 0.12, 0.3), (-11, -4, 3, 10))
    return lp(x, 3200) * env(d, 0.22, 0.2, 0.85, 0.3) * v * 0.9


def strings_stac(f, dur, v):
    """Short bowed notes (spiccato)."""
    d = max(dur, 0.1) + 0.08
    x = stack(const(f, d), (-8, 0, 8))
    return lp(x, 3800) * dec(d, 0.11, 0.008) * v * 1.1


def tremolo_strings(f, dur, v):
    d = dur + 0.1
    x = stack(const(f, d), (-9, 0, 9))
    trem = 0.55 + 0.45 * np.asarray(s.gate(d, 13, 0.6))
    return lp(x, 3400) * trem * env(d, 0.05, 0.1, 0.85, 0.1) * v


def brass(f, dur, v):
    d = dur + 0.1
    x = stack(vib(const(f, d), d, 5.2, 0.15, 0.25), (-6, 6))
    x = bright(x, 650, 3600, d, 0.1)
    return x * env(d, 0.035, 0.12, 0.85, 0.08) * v * 1.2


def horn(f, dur, v):
    """A rounder, darker brass (war horns, French horns)."""
    d = dur + 0.15
    x = stack(vib(const(f, d), d, 4.8, 0.12, 0.3), (-5, 5))
    x = bright(x, 380, 1900, d, 0.2)
    return x * env(d, 0.06, 0.15, 0.85, 0.12) * v * 1.4


def flute(f, dur, v):
    d = dur + 0.08
    fr = vib(const(f, d), d, 5.6, 0.3, 0.18)
    tone = sine(fr) + 0.28 * sine(fr * 2) + 0.08 * sine(fr * 3)
    breath = lp(hp(white(n_samples(d), int(f) + 7), 1800), 7000) * 0.07
    return (tone * 0.8 + breath) * env(d, 0.05, 0.08, 0.8, 0.09) * v


def choir(f, dur, v):
    """Sung 'ah': a bright stack of harmonics weighted by two formant bumps."""
    d = dur + 0.3
    fr = vib(const(f, d), d, 5.0, 0.2, 0.25)
    out = 0.0
    for k in range(1, 15):
        hz = f * k
        if hz > s.SR * 0.42:
            break
        w = np.exp(-((hz - 750) / 260.0) ** 2) * 1.0 + np.exp(-((hz - 1250) / 300.0) ** 2) * 0.55 + 0.9 / (k ** 1.6)
        out = out + w * (sine(fr * k, 0.13 * k) + sine(fr * k * 1.004, 0.37 * k)) * 0.5
    return out * env(d, 0.32, 0.2, 0.85, 0.35) * v * 0.55


def pad(f, dur, v):
    d = dur + 0.5
    x = stack(const(f, d), (-14, -5, 5, 14))
    return lp(x, 1500) * env(d, 0.5, 0.3, 0.85, 0.5) * v


def supersaw(f, dur, v):
    d = dur + 0.06
    x = stack(vib(const(f, d), d, 5.5, 0.12, 0.2), (-14, -6, 0, 6, 14))
    return bright(x, 1200, 6500, d, 0.09) * env(d, 0.006, 0.08, 0.8, 0.07) * v * 0.9


def synth_pluck(f, dur, v):
    d = max(dur, 0.1) + 0.12
    x = stack(const(f, d), (-6, 6))
    return bright(x, 6500, 700, d, 0.18) * dec(d, 0.2, 0.003) * v * 1.2


def arp_pluck(f, dur, v):
    d = max(dur, 0.06) + 0.06
    x = blpulse(const(f, d), 0.3) * 0.7 + blsaw(const(f * 1.004, d)) * 0.4
    return bright(x, 5200, 900, d, 0.07) * dec(d, 0.09, 0.002) * v


def ep(f, dur, v):
    """An FM electric piano with a bell-like tine."""
    d = max(dur, 0.2) + 0.25
    n = n_samples(d)
    idx = np.exp(-np.arange(n) / (0.2 * s.SR))
    body = np.asarray(s.fm(const(f, d), 1.0, 2.2, idx))
    tine = np.asarray(s.fm(const(f, d), 14.0, 0.9, idx ** 2)) * 0.18
    return (body + tine) * dec(d, 0.55, 0.003) * v


def karplus(f, dur, damp=0.5, seed=1):
    """A plucked string (Karplus-Strong, blockwise)."""
    n = n_samples(dur)
    period = max(2, int(round(s.SR / f)))
    buf = np.zeros(n + period)
    buf[:period] = white(period, seed + int(f)) * 0.9
    for k in range(period, n + period - 1, period):
        prev = buf[k - period:k]
        sm = (1 - damp) * prev + damp * 0.5 * (prev + np.roll(prev, 1))
        buf[k:k + period] = sm[:len(buf[k:k + period])] * 0.996
    return buf[:n]


def nylon(f, dur, v):
    d = max(dur, 0.25) + 0.3
    x = karplus(f, d, 0.55, 3)
    return lp(x, 4200) * dec(d, 0.9, 0.001) * v * 1.4


def steel(f, dur, v):
    d = max(dur, 0.25) + 0.3
    x = karplus(f, d, 0.35, 5)
    return x * dec(d, 0.8, 0.001) * v * 1.3


def bell(f, dur, v):
    d = max(dur, 0.6) + 0.8
    out = 0.0
    for ratio, g in ((1.0, 1.0), (2.76, 0.55), (5.4, 0.35), (8.93, 0.2)):
        out = out + sine(const(f * ratio, d)) * g * dec(d, 0.9 / (1 + 0.45 * (ratio - 1)), 0.001)
    return out * v * 0.5


def anvil(f, dur, v):
    d = 0.9
    out = 0.0
    for ratio, g, t in ((1.0, 1.0, 0.35), (2.31, 0.6, 0.22), (4.1, 0.5, 0.14), (6.7, 0.35, 0.08)):
        out = out + sine(const(f * ratio, d)) * g * dec(d, t, 0.0005)
    clang = hp(white(n_samples(d), 11), 2500) * dec(d, 0.03, 0.0003) * 0.6
    return (out + clang) * v * 0.5


def timpani(f, dur, v):
    d = max(dur, 0.5) + 0.5
    fr = s.glide(f * 1.35, f, 0.09, 0.5)
    fr = np.concatenate([fr, np.full(n_samples(d) - len(fr), f)])
    thump = sine(fr) * dec(d, 0.45) + sine(fr * 1.5) * dec(d, 0.18) * 0.3
    head = lp(white(n_samples(d), 17), 900) * dec(d, 0.03) * 0.5
    return (thump + head) * v * 1.2


# --- Guitars -----------------------------------------------------------

def guitar_dist(f, dur, v, mute=False, drive=9.0):
    """A distorted rhythm guitar: a stack of saws into a hard clip, a cabinet
    lowpass; `mute` is the palm-muted chug."""
    d = max(dur, 0.06) + (0.04 if mute else 0.14)
    x = stack(const(f, d), (-7, 0, 7)) * 0.6 + blpulse(const(f * 1.002, d), 0.4) * 0.4
    pre = env(d, 0.003, 0.05, 0.8, 0.06) if not mute else dec(d, 0.07, 0.002)
    x = np.tanh(x * drive * (0.6 + 0.4 * pre)) * 0.7
    x = lp(hp(x, 70), 3600 if not mute else 1900)
    return x * (pre if not mute else (pre ** 0.5)) * v


def guitar_chug(f, dur, v):
    return guitar_dist(f, min(dur, 0.12), v, True)


def guitar_lead(f, dur, v):
    d = dur + 0.12
    fr = vib(const(f, d), d, 5.6, 0.35, 0.12)
    x = blpulse(fr, 0.35) * 0.5 + blsaw(fr) * 0.5
    x = np.tanh(x * 3.2) * 0.8
    return lp(x, 4800) * env(d, 0.01, 0.1, 0.85, 0.1) * v


# --- Basses ------------------------------------------------------------

def sub_bass(f, dur, v):
    d = dur + 0.03
    x = sine(const(f, d)) + 0.35 * sine(const(f * 2, d)) * dec(d, 0.12)
    return np.tanh(x * 1.6) * env(d, 0.004, 0.06, 0.9, 0.04) * v * 0.85


def synth_bass(f, dur, v):
    d = dur + 0.04
    x = blsaw(const(f, d)) * 0.7 + blpulse(const(f, d), 0.5) * 0.3
    x = bright(x, 220, 1300, d, 0.05) * 0.9 + sine(const(f, d)) * 0.6
    return np.tanh(x * 1.4) * env(d, 0.003, 0.07, 0.8, 0.04) * v * 0.8


def fm_bass(f, dur, v):
    d = dur + 0.03
    n = n_samples(d)
    idx = np.exp(-np.arange(n) / (0.07 * s.SR))
    x = np.asarray(s.fm(const(f, d), 1.0, 3.4, idx)) + 0.5 * sine(const(f, d))
    return np.tanh(x) * env(d, 0.002, 0.05, 0.8, 0.04) * v * 0.9


def finger_bass(f, dur, v):
    d = dur + 0.1
    x = karplus(f, d, 0.7, 9)
    return (lp(x, 1400) * dec(d, 0.5, 0.001) * 1.8 + sine(const(f, d)) * 0.4 * env(d, 0.002, 0.1, 0.7, 0.05)) * v


def metal_bass(f, dur, v):
    d = dur + 0.03
    x = np.tanh(blsaw(const(f, d)) * 5.0) * 0.6 + sine(const(f, d)) * 0.7
    return lp(x, 900) * env(d, 0.003, 0.05, 0.9, 0.03) * v


# --- Drums: sampled-style one-shots, rendered once and reused ----------

_DRUM_CACHE = {}


def _kick(hard=False):
    d = 0.32
    n = n_samples(d)
    fr = s.glide(150 if not hard else 190, 46, 0.18, 0.5)
    fr = np.concatenate([fr, np.full(n - len(fr), 46.0)])
    body = sine(fr) * dec(d, 0.11 if hard else 0.16, 0.001)
    click = lp(hp(white(n, 21), 1500), 7000) * dec(d, 0.006, 0.0004) * (1.0 if hard else 0.5)
    sub = sine(const(48, d)) * dec(d, 0.12) * 0.4
    return np.tanh((body * 1.3 + click + sub) * 1.2)


def _snare():
    d = 0.4
    n = n_samples(d)
    body = sine(np.concatenate([s.glide(260, 170, 0.07, 0.7), np.full(n - n_samples(0.07), 170.0)])[:n]) * dec(d, 0.05)
    noise = lp(hp(white(n, 33), 1200), 9000) * dec(d, 0.11, 0.0008)
    crack = hp(white(n, 34), 4000) * dec(d, 0.02, 0.0003) * 0.5
    return np.tanh((body * 0.8 + noise * 1.1 + crack) * 1.3)


def _clap():
    d = 0.35
    n = n_samples(d)
    x = np.zeros(n)
    for k, at in enumerate((0.0, 0.011, 0.023, 0.035)):
        i = int(at * s.SR)
        burst = bandpass_noise(n - i, 40 + k, 900, 5200) * dec(d - at, 0.018 if k < 3 else 0.13, 0.0008)
        x[i:] += burst
    return x


def bandpass_noise(n, seed, lo, hi):
    return lp(hp(white(n, seed), lo), hi)


def _hat(open_=False):
    d = 0.32 if open_ else 0.07
    n = n_samples(d)
    x = hp(white(n, 51 + open_), 6500)
    return x * dec(d, 0.12 if open_ else 0.017, 0.0003) * 0.7


def _tom(f):
    d = 0.5
    n = n_samples(d)
    fr = np.concatenate([s.glide(f * 1.5, f, 0.07, 0.6), np.full(n - n_samples(0.07), float(f))])[:n]
    return sine(fr) * dec(d, 0.17, 0.001) + lp(white(n, int(f)), 1800) * dec(d, 0.02) * 0.4


def _crash():
    d = 1.6
    n = n_samples(d)
    x = hp(white(n, 61), 3500) + 0.3 * hp(white(n, 62), 7000)
    return x * dec(d, 0.5, 0.0005) * 0.55


def _ride():
    d = 0.7
    n = n_samples(d)
    ping = sine(const(5400, d)) * dec(d, 0.12) * 0.25 + sine(const(8100, d)) * dec(d, 0.09) * 0.15
    return (hp(white(n, 71), 6000) * dec(d, 0.22, 0.0004) * 0.4 + ping)


def _taiko():
    d = 0.8
    n = n_samples(d)
    fr = np.concatenate([s.glide(110, 62, 0.12, 0.5), np.full(n - n_samples(0.12), 62.0)])[:n]
    return np.tanh((sine(fr) * dec(d, 0.3, 0.001) * 1.4 + lp(white(n, 81), 1500) * dec(d, 0.05) * 0.5) * 1.2)


def _rim():
    d = 0.08
    n = n_samples(d)
    return (sine(const(1750, d)) * 0.5 + hp(white(n, 91), 3000) * 0.5) * dec(d, 0.012, 0.0003)


def handpan(f, dur, v):
    """A handpan's note (2026-11-11, Ricardo: "substitute the cowbells for handpan sounds"): the
    fundamental, its octave and the fifth over that, in tune (a handpan's dome is hammered to
    exactly these), a soft finger thump and no clang. Unlike the anvil it replaces (partials at
    2.31, 4.1 and 6.7 times the note: a cow bell) nothing in it is out of tune."""
    d = max(dur, 0.5) + 0.9
    out = 0.0
    for ratio, g, tau in ((1.0, 1.0, 0.75), (2.0, 0.55, 0.55), (3.0, 0.32, 0.38), (4.0, 0.10, 0.22)):
        out = out + sine(const(f * ratio, d), 0.3 * ratio) * g * dec(d, tau, 0.004)
    n = n_samples(d)
    thump = lp(white(n, 23), 900) * dec(d, 0.012, 0.001) * 0.35 + sine(const(f * 0.5, d)) * dec(d, 0.05, 0.002) * 0.25
    return lp(out + thump, 4200) * v * 0.55


def _hammer():
    """The drum bars' 'a': once an anvil, now a handpan's D (music_lib.render tunes it to the track's key)."""
    return handpan(note("D4"), 0.5, 1.0)


def _frame():
    """A frame drum: a low, dry skin with a short slap, between the taiko and the toms."""
    d = 0.45
    n = n_samples(d)
    fr = np.concatenate([s.glide(150, 96, 0.05, 0.6), np.full(n - n_samples(0.05), 96.0)])[:n]
    return sine(fr) * dec(d, 0.13, 0.001) + bandpass_noise(n, 57, 700, 2600) * dec(d, 0.018, 0.0005) * 0.5


def _shaker():
    """A dry seed shaker: a short breath of noise with a soft start."""
    d = 0.12
    n = n_samples(d)
    return bandpass_noise(n, 63, 3000, 7500) * dec(d, 0.028, 0.006) * 0.6


def drum_sample(kind):
    if kind not in _DRUM_CACHE:
        _DRUM_CACHE[kind] = {
            "k": lambda: _kick(False), "K": lambda: _kick(True), "s": _snare, "x": _clap,
            "h": lambda: _hat(False), "o": lambda: _hat(True), "t": lambda: _tom(150),
            "T": lambda: _tom(88), "u": lambda: _tom(220), "c": _crash, "r": _ride,
            "d": _taiko, "m": _rim, "a": _hammer, "f": _frame, "j": _shaker,
        }[kind]()
    return _DRUM_CACHE[kind]


# --- Effects -----------------------------------------------------------

def pan_gains(pan):
    """Constant-power pan, -1 (left) to 1 (right)."""
    ang = (pan + 1.0) * np.pi / 4.0
    return np.cos(ang), np.sin(ang)


def chorus(x, rate=0.7, depth=0.0035, base=0.014):
    """A stereo chorus: two slowly modulated delays, one per side."""
    x = np.asarray(x, dtype=float)
    n = len(x)
    ext = np.concatenate([x, x])    # the signal is a loop: the delay reads its end at the start
    t = np.arange(n) / s.SR
    # A whole number of wobbles per loop, so the delay is the same at both
    # ends of the loop (a fractional one jumps at the wrap: a click).
    cycles = max(1, round(rate * n / s.SR))
    rate = cycles * s.SR / n
    idx = np.arange(2 * n, dtype=float)
    out = []
    for phase in (0.0, 0.5 * np.pi):
        delay = (base + depth * np.sin(TWO_PI * rate * t + phase)) * s.SR
        out.append(np.interp(np.arange(n) + n - delay, idx, ext))
    return np.array(out)


def _comb(x, delay, g):
    y = x.copy()
    for k in range(delay, len(y), delay):
        seg = y[k:k + delay]
        seg += g * y[k - delay:k - delay + len(seg)]
    return y


def _allpass(x, delay, g):
    y = np.zeros_like(x)
    for k in range(0, len(x), delay):
        seg = x[k:k + delay]
        xd = x[k - delay:k - delay + len(seg)] if k >= delay else np.zeros(len(seg))
        yd = y[k - delay:k - delay + len(seg)] if k >= delay else np.zeros(len(seg))
        y[k:k + len(seg)] = -g * seg + xd + g * yd
    return y


def reverb(x, rt60=1.8, damp=4800):
    """A room/hall reverb (parallel combs into allpasses) on a mono signal,
    two decorrelated sides out. The signal is treated as a loop."""
    x = np.asarray(x, dtype=float)
    n = len(x)
    tiled = np.concatenate([x, x])
    pre = int(0.018 * s.SR)
    tiled = np.concatenate([np.zeros(pre), tiled])[:2 * n]
    sides = []
    for off in (0.0, 1.0):
        acc = np.zeros(2 * n)
        for ms in (29.7, 37.1, 41.1, 43.7, 53.3, 61.7):
            d = int((ms + off * 0.9) * s.SR / 1000.0)
            acc += _comb(tiled, d, 10 ** (-3.0 * (d / s.SR) / rt60))
        acc /= 6.0
        for ms, g in ((5.0, 0.7), (1.7, 0.7)):
            acc = _allpass(acc, int((ms + off * 0.4) * s.SR / 1000.0), g)
        sides.append(hp(lp(acc, damp, 1), 160)[n:])
    return np.array(sides)


def ping_pong(x, delay, feedback, taps=4):
    """A stereo echo that bounces left and right; the signal is a loop."""
    x = np.asarray(x, dtype=float)
    d = int(delay * s.SR)
    out = np.zeros((2, len(x)))
    for k in range(1, taps + 1):
        out[k % 2] += np.roll(x, d * k) * feedback ** k
    return out


def soft_limit(x, drive=1.4):
    return np.tanh(x * drive) / drive


# --- Dark voices (2026-11-07, the "Dread" music) -------------------------
# Low, dark instruments for the music Ricardo picked: a cello section, low
# horns, an "oh" choir, a dull tolling bell, drones, low tremolo strings, a
# pipe organ, a dark pluck (harpsichord and pizzicato), bowed metal, a music
# box, a breathy low whistle and a throat singer.

def cello(f, dur, v):
    d = dur + 0.4
    x = stack(vib(const(f, d), d, 4.6, 0.1, 0.35), (-7, 0, 7))
    return lp(x, 3400) * env(d, 0.18, 0.2, 0.85, 0.4) * v


def low_horn(f, dur, v):
    d = dur + 0.25
    x = stack(vib(const(f, d), d, 4.4, 0.08, 0.4), (-5, 5))
    x = bright(x, 450, 2000, d, 0.3)
    return x * env(d, 0.12, 0.2, 0.85, 0.25) * v * 1.4


def marcato(f, dur, v):
    """Low strings dug in hard (2026-11-07, in place of the low horn, which
    read as a trumpet): a quick bite, a gritty saw body, no brass bloom."""
    d = dur + 0.2
    x = stack(vib(const(f, d), d, 5.0, 0.06, 0.45), (-9, -3, 4, 10))
    x = np.tanh(x * 1.8) * 0.7
    x = bright(x, 700, 3000, d, 0.08)
    return lp(x, 3400) * env(d, 0.025, 0.15, 0.75, 0.2) * v * 1.25


def war_bass(f, dur, v):
    """The fight ostinato's bass: a short, driven saw with a sine core; its
    grit puts the note in the body band phones play."""
    d = max(dur, 0.08) + 0.04
    x = np.tanh(blsaw(const(f, d)) * 4.0) * 0.6 + sine(const(f, d)) * 0.4 + 0.35 * np.tanh(blsaw(const(f * 2, d)) * 2.0)
    return lp(x, 1100) * dec(d, 0.16, 0.002) * v


def spiccato(f, dur, v):
    """The ostinato's strings an octave over the bass (strings_stac, named
    apart so the audit counts it as a bed, not a lead)."""
    return strings_stac(f, dur, v)


def riser(f, dur, v):
    """A swell into the next section: noise rising through a band."""
    d = max(dur, 0.3)
    n = n_samples(d)
    ramp = np.linspace(0.0, 1.0, n) ** 2
    x = bandpass_noise(n, 17, 400, 3500) * ramp + 0.4 * stack(const(f, d), (-12, 12)) * ramp
    return lp(x, 3000) * v * 0.5


def dark_choir(f, dur, v):
    """Sung 'oh': formants at 450 and 800 Hz, a slow swell."""
    d = dur + 0.5
    fr = vib(const(f, d), d, 4.6, 0.15, 0.4)
    out = 0.0
    for k in range(1, 12):
        hz = f * k
        if hz > s.SR * 0.42:
            break
        w = np.exp(-((hz - 450) / 180.0) ** 2) + 0.6 * np.exp(-((hz - 800) / 220.0) ** 2) + 0.7 / (k ** 1.8)
        out = out + w * (sine(fr * k, 0.11 * k) + sine(fr * k * 1.005, 0.29 * k)) * 0.5
    return lp(out, 3000) * env(d, 0.6, 0.3, 0.85, 0.5) * v * 0.6


def toll(f, dur, v):
    """A low, dull toll: one deep struck note that rings for a long time. Its partials are in tune
    (the note, the octave, the fifth over it) since 2026-11-11: it was a low passed bell with
    partials at 2.76 and 5.4 times the note, the cow bell fault an octave down (see handpan)."""
    d = max(dur, 2.0) + 0.8
    out = 0.0
    for ratio, g, tau in ((1.0, 1.0, 1.1), (2.0, 0.45, 0.8), (3.0, 0.22, 0.5), (0.5, 0.3, 1.3)):
        out = out + sine(const(f * ratio, d), 0.2 * ratio) * g * dec(d, tau, 0.003)
    thud = lp(white(n_samples(d), 29), 500) * dec(d, 0.03, 0.001) * 0.3
    return lp(out + thud, 1800) * v * 0.7


def drone(f, dur, v):
    d = dur + 0.6
    x = stack(const(f, d), (-6, 6)) + 0.6 * sine(const(f, d))
    return lp(x, 700) * env(d, 0.8, 0.3, 0.9, 0.6) * v


def low_trem(f, dur, v):
    return lp(tremolo_strings(f, dur, v), 2600)


def organ(f, dur, v):
    """A pipe organ: open and stopped ranks (1, 2, 3, 4, 6, 8 times the
    note), a little chorus between them, a slow speak."""
    d = dur + 0.3
    out = 0.0
    for ratio, g in ((0.5, 0.5), (1.0, 1.0), (2.0, 0.55), (3.0, 0.3), (4.0, 0.25), (6.0, 0.12), (8.0, 0.08)):
        if f * ratio > s.SR * 0.42:
            continue
        out = out + sine(const(f * ratio * (1 + 0.0007 * ratio), d)) * g
    return lp(out, 3200) * env(d, 0.08, 0.1, 0.9, 0.25) * v * 0.5


def pluck_dark(f, dur, v):
    """A harpsichord-like pluck, rolled off: bright attack, quick fade."""
    d = max(dur, 0.2) + 0.35
    x = karplus(f, d, 0.25, 7)
    return lp(x, 3000) * dec(d, 0.45, 0.001) * v * 1.4


def pizz(f, dur, v):
    """Pizzicato strings: a short, round pluck."""
    d = 0.5
    x = karplus(f, d, 0.7, 9)
    return lp(x, 1600) * dec(d, 0.18, 0.002) * v * 1.8


def bowed_metal(f, dur, v):
    """A bowed saw or cymbal: inharmonic partials swelling, wavering."""
    d = dur + 0.5
    fr = vib(const(f, d), d, 3.2, 0.35, 0.2)
    out = 0.0
    for ratio, g in ((1.0, 1.0), (2.41, 0.4), (3.87, 0.2)):
        out = out + sine(fr * ratio) * g
    return lp(out, 2400) * env(d, 0.5, 0.3, 0.8, 0.5) * v * 0.6


def music_box(f, dur, v):
    """A small, old music box: a struck tine. In tune since 2026-11-11 (it was 0.6% sharp with
    partials at 3.02 and 5.4: struck and out of tune, which the music does not play)."""
    d = max(dur, 0.4) + 0.5
    fr = const(f, d)
    x = sine(fr) + 0.25 * sine(fr * 3.0) * dec(d, 0.3, 0.001) + 0.1 * sine(fr * 5.0) * dec(d, 0.15, 0.001)
    return lp(x, 3500) * dec(d, 0.5, 0.001) * v * 0.6


def low_whistle(f, dur, v):
    """A breathy low tin whistle (a lament, never chirpy)."""
    return lp(flute(f, dur, v), 2200) * 1.1


def throat_sing(f, dur, v):
    """A throat singer: a low drone with a moving, nasal formant."""
    d = dur + 0.4
    fr = vib(const(f, d), d, 3.0, 0.08, 0.3)
    t = np.arange(n_samples(d)) / s.SR
    peak = 700 + 350 * np.sin(2 * np.pi * 0.35 * t)
    out = 0.0
    for k in range(1, 18):
        hz = f * k
        if hz > s.SR * 0.42:
            break
        w = np.exp(-((hz - peak) / 120.0) ** 2) * 1.2 + 0.8 / k
        out = out + w * sine(fr * k, 0.2 * k)
    return lp(out, 2600) * env(d, 0.3, 0.2, 0.85, 0.4) * v * 0.35


# --- Signature instruments (2026-11-10): one per land, so a land is known by
# the voice that leads its music (the Kingdom keeps the marcato strings and
# the cello). music_lib.SIGNATURE says which land has which; each is leveled
# to the marcato's loudness (SIGNATURE_GAIN below), so one can stand in for
# the other in any part.

def _scoop(f, d, semitones, seconds):
    """A note reached from `semitones` away over `seconds` (a slide in)."""
    n = n_samples(d)
    k = np.clip(np.arange(n) / max(seconds * s.SR, 1.0), 0.0, 1.0)
    return f * 2 ** (semitones * (1.0 - k) ** 2 / 12.0)


def gurdy(f, dur, v):
    """The goblins' wheel fiddle (a hurdy-gurdy of scrap): a wheel's endless
    rasping bow, a nasal box and the buzzing bridge that snarls on each note."""
    d = dur + 0.18
    n = n_samples(d)
    fr = const(f, d) * (1.0 + 0.002 * np.sin(TWO_PI * 6.3 * np.arange(n) / s.SR))
    x = stack(fr, (-11, -2, 6)) + 0.2 * blpulse(fr * 0.5, 0.3)
    box = lp(hp(x, 700), 1700) * 2.6 + lp(x, 500) * 0.45
    # The buzzing bridge: a hard, clipped rattle at the note's start.
    buzz = np.tanh(x * 9.0) * dec(d, 0.09, 0.002) * 0.5
    rosin = bandpass_noise(n, 31 + int(f), 900, 2600) * 0.10
    out = lp(np.tanh((box + buzz) * 1.4) + rosin, 2600)
    return out * env(d, 0.03, 0.08, 0.85, 0.15) * v * SIGNATURE_GAIN["gurdy"]


def grave_glass(f, dur, v):
    """The skeletons' grave glass (a glass harmonica): wet fingers on glass. No
    stroke and no vibrato: the note swells out of nothing, two tones a hair
    apart beat slowly against each other, a faint hiss of friction rides on it.
    (It replaced a bone xylophone on 2026-11-10: Ricardo heard cow bells in its
    struck, out-of-tune bars. Nothing struck and inharmonic leads a track.)"""
    d = dur + 0.7
    n = n_samples(d)
    fr = const(f, d)
    out = 0.0
    # A strong fundamental and a few soft, true harmonics: body enough for a small speaker.
    for k, g in ((1, 1.0), (2, 0.42), (3, 0.2), (4, 0.09), (5, 0.04)):
        if f * k > s.SR * 0.42:
            break
        out = out + g * (sine(fr * k, 0.13 * k) + sine(fr * k * 1.0022, 0.41 * k)) * 0.5
    rub = bandpass_noise(n, 83 + int(f), 1400, 3200) * 0.035
    swell = env(d, min(0.45, 0.25 + dur * 0.2), 0.3, 0.9, 0.7)
    return lp(out + rub, 2600) * swell * v * SIGNATURE_GAIN["grave_glass"]


def horse_fiddle(f, dur, v):
    """The orcs' horse-head fiddle: two coarse horsehair strings bowed hard, a
    slide up into each note, a wide vibrato that comes late, a throat of a box."""
    d = dur + 0.25
    n = n_samples(d)
    fr = vib(_scoop(f, d, -1.6, 0.11), d, 5.6, 0.32, 0.22)
    x = stack(fr, (-14, 3, 12)) + 0.35 * blsaw(fr * 2.0, 0.2)
    x = np.tanh(x * 2.6)
    box = lp(hp(x, 350), 900) * 1.2 + lp(hp(x, 1100), 2200) * 1.5 + lp(x, 350) * 0.5
    hair = bandpass_noise(n, 47 + int(f), 1200, 3000) * 0.14 * (0.6 + 0.4 * np.sin(TWO_PI * 5.6 * np.arange(n) / s.SR))
    return lp(box + hair, 2600) * env(d, 0.06, 0.12, 0.85, 0.22) * v * SIGNATURE_GAIN["horse_fiddle"]


def stone_voice(f, dur, v):
    """The trolls' stone voice: one huge closed-mouth bass, a growl an octave
    under it, sliding slowly onto each note."""
    d = dur + 0.6
    fr = vib(_scoop(f, d, -2.2, 0.35), d, 3.4, 0.12, 0.6)
    out = 0.0
    for k in range(1, 14):
        hz = f * k
        if hz > s.SR * 0.42:
            break
        w = np.exp(-((hz - 300) / 160.0) ** 2) + 0.35 * np.exp(-((hz - 950) / 200.0) ** 2) + 0.5 / (k ** 1.5)
        out = out + w * sine(fr * k, 0.17 * k)
    growl = np.tanh(blsaw(fr * 0.5) * 3.0) * 0.35
    growl = lp(growl, 420) * (0.75 + 0.25 * np.sin(TWO_PI * 27.0 * np.arange(len(growl)) / s.SR))
    return lp(out + growl, 1800) * env(d, 0.35, 0.3, 0.9, 0.55) * v * SIGNATURE_GAIN["stone_voice"]


def ash_reed(f, dur, v):
    """The demons' ash reed (a duduk's cousin): a soft, hollow double reed,
    breath in it, a slow deep vibrato, each note bent up from below."""
    d = dur + 0.3
    n = n_samples(d)
    fr = vib(_scoop(f, d, -0.9, 0.16), d, 4.2, 0.28, 0.3)
    # Odd harmonics (a stopped pipe), the upper ones soft.
    x = sine(fr) + 0.42 * sine(fr * 3, 0.1) + 0.16 * sine(fr * 5, 0.2) + 0.12 * sine(fr * 2, 0.3) + 0.06 * sine(fr * 7, 0.4)
    x = np.tanh(x * 1.5)
    breath = bandpass_noise(n, 59 + int(f), 500, 2400) * (0.10 + 0.25 * dec(d, 0.08, 0.004))
    return lp(x + breath, 2000) * env(d, 0.09, 0.15, 0.88, 0.28) * v * SIGNATURE_GAIN["ash_reed"]


def wyrm_zither(f, dur, v):
    """The dragonkin's long zither: a plucked silk string pressed after the
    pluck so the note bends and sinks back; a long note is plucked again."""
    ring = 1.3
    d = max(dur, 0.25) + ring
    n = n_samples(d)
    out = np.zeros(n)
    at, k = 0.0, 0
    again = 0.19
    while at < max(dur - 0.08, 0.01):
        m = n_samples(ring)
        t = np.arange(m) / s.SR
        # The press: up a little under a semitone 60 ms after the pluck, back by 400 ms.
        bend = 0.8 * np.exp(-((t - 0.11) / 0.07) ** 2) if k == 0 else 0.0
        fr = f * 2 ** (bend / 12.0) * np.ones(m)
        tone = sine(fr) + 0.55 * sine(fr * 2.003, 0.1) + 0.3 * sine(fr * 3.01, 0.2) + 0.14 * sine(fr * 4.02, 0.3)
        pick = karplus(f, ring, 0.35, 5 + k)[:m]
        nail = bandpass_noise(m, 71 + k, 1500, 3500) * dec(ring, 0.006, 0.0005) * 0.5
        pluck_ = (tone * 0.6 + pick * 0.8) * dec(ring, 0.42, 0.001) + nail
        i = int(at * s.SR)
        out[i:i + m] += pluck_[:n - i] * (1.0 if k == 0 else 0.5)
        at += again if dur > 1.1 else 1e9
        k += 1
    return lp(out, 2800) * v * SIGNATURE_GAIN["wyrm_zither"]


def hum(f, dur, v):
    """A person humming with the mouth closed (the Helper's lullaby): a soft
    chest tone, a nasal murmur, breath between notes, a pitch that wanders a
    little the way an untrained voice does. A stand-in until a real voice is
    recorded (audio/theme/lullaby.ogg may be replaced by a recording)."""
    d = dur + 0.35
    n = n_samples(d)
    t = np.arange(n) / s.SR
    wander = 1.0 + 0.004 * np.sin(TWO_PI * 0.7 * t + f) + 0.003 * np.sin(TWO_PI * 1.9 * t + 2.0 * f)
    fr = vib(_scoop(f, d, -1.2, 0.14), d, 5.2, 0.16, 0.5) * wander
    out = 0.0
    for k in range(1, 10):
        hz = f * k
        if hz > s.SR * 0.42:
            break
        w = np.exp(-((hz - 260) / 150.0) ** 2) + 0.18 * np.exp(-((hz - 1050) / 200.0) ** 2) + 0.35 / (k ** 2.2)
        out = out + w * sine(fr * k, 0.13 * k)
    breath = bandpass_noise(n, 97 + int(f), 700, 2600) * (0.02 + 0.07 * dec(d, 0.12, 0.004))
    return lp(out + breath, 1700) * env(d, 0.12, 0.2, 0.85, 0.3) * v * 0.9


## Each signature voice's level against the marcato (measured over C3 to C5 by
## tools/audio/signature_check.py; rerun it after changing a voice).
## The plucked one sits a little under the match: its plucks peak over their average.
SIGNATURE_GAIN = {"gurdy": 0.60, "grave_glass": 0.63, "horse_fiddle": 0.51, "stone_voice": 0.30, "ash_reed": 0.35, "wyrm_zither": 1.0}
