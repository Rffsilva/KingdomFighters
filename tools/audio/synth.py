"""The synthesizer under the sound effects (and, through synth32.py, the
music): pulse, triangle, noise and saw voices, envelopes, pitch sweeps and
a few filters, all on numpy float arrays at SR samples per second.

MODERN (on) makes the oscillators band-limited and the noise smooth, the
voices of a 32 or 64-bit console; off gives the old 8-bit chip (hard
squares, 4-bit triangle, stepped noise, bit crushing).

Everything here is original synthesis from math: no samples, no copied
melodies. The sound library (sfx_lib.py) and the music (music_lib.py) are
built from these pieces; tools/gen_audio.py renders them.
"""
import numpy as np

SR = 22050
MODERN = True


class Sig(np.ndarray):
    """A signal. Multiplying two of different lengths (an envelope and the
    tone it shapes, built from slightly different durations) cuts the longer
    one short instead of failing."""

    def __mul__(self, other):
        if isinstance(other, np.ndarray) and other.ndim == 1 and other.shape != self.shape:
            n = min(len(self), len(other))
            return np.multiply(np.asarray(self)[:n], np.asarray(other)[:n]).view(Sig)
        return np.multiply(self, other).view(Sig)

    __rmul__ = __mul__


def sig(fn):
    """Decorator: the function's result is a Sig."""
    def wrapper(*args, **kwargs):
        return np.asarray(fn(*args, **kwargs), dtype=float).view(Sig)
    wrapper.__name__ = fn.__name__
    wrapper.__doc__ = fn.__doc__
    return wrapper

_NOTE_INDEX = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def note(name):
    """'A4' -> 440.0 Hz; 'C#3', 'Bb2' work. A rest ('-' or 'r') is 0."""
    if name in ("-", "r", "."):
        return 0.0
    n = _NOTE_INDEX[name[0]]
    i = 1
    while name[i] in "#b":
        n += 1 if name[i] == "#" else -1
        i += 1
    octave = int(name[i:])
    midi = 12 * (octave + 1) + n
    return 440.0 * 2 ** ((midi - 69) / 12)


def semis(f, s):
    """Frequency `f` (or array) moved by `s` semitones."""
    return f * 2 ** (s / 12.0)


def n_samples(seconds):
    return max(1, int(round(seconds * SR)))


def t_axis(seconds):
    return np.arange(n_samples(seconds)) / SR


# --- Frequency curves --------------------------------------------------

def const(f, seconds):
    return np.full(n_samples(seconds), float(f))


def glide(f0, f1, seconds, curve=1.0):
    """Frequency sweep from f0 to f1 (exponential in pitch). curve > 1 makes
    the change late, < 1 early."""
    n = n_samples(seconds)
    x = np.linspace(0.0, 1.0, n) ** curve
    return f0 * (f1 / f0) ** x


def steps(freqs, seconds_each):
    """Stepped pitches (an arpeggio or a melody run), one value per step."""
    total = n_samples(seconds_each * len(freqs))
    idx = np.arange(total) * len(freqs) // total
    return np.asarray(freqs, dtype=float)[idx]


def vibrato(freq, rate=6.0, depth=0.3, delay=0.0):
    """Wobble a frequency curve by `depth` semitones at `rate` Hz, starting
    after `delay` seconds."""
    freq = np.asarray(freq, dtype=float)
    t = np.arange(len(freq)) / SR
    amount = depth * np.clip((t - delay) * 8.0, 0.0, 1.0)
    return freq * 2 ** (amount * np.sin(2 * np.pi * rate * t) / 12.0)


# --- Oscillators -------------------------------------------------------

def _phase(freq):
    return np.cumsum(np.asarray(freq, dtype=float) / SR) % 1.0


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


def _blsaw(freq):
    freq = np.asarray(freq, dtype=float)
    dt = np.clip(freq / SR, 1e-6, 0.45)
    t = np.cumsum(dt) % 1.0
    return np.where(freq > 0, 2.0 * t - 1.0 - _blep(t, dt), 0.0)


def _blpulse(freq, duty):
    freq = np.asarray(freq, dtype=float)
    dt = np.clip(freq / SR, 1e-6, 0.45)
    t = np.cumsum(dt) % 1.0
    t2 = (t + duty) % 1.0
    out = (2.0 * t - 1.0 - _blep(t, dt)) - (2.0 * t2 - 1.0 - _blep(t2, dt))
    return np.where(freq > 0, out, 0.0)


@sig
def pulse(freq, duty=0.5):
    """NES-style pulse wave. `duty` may be an array (pulse width sweeps)."""
    if MODERN:
        return _blpulse(freq, duty)
    ph = _phase(freq)
    # Centred on zero: a narrow pulse would otherwise carry a DC offset.
    out = np.where(ph < duty, 1.0, -1.0) - (2.0 * np.asarray(duty) - 1.0)
    return np.where(np.asarray(freq) > 0, out, 0.0)


@sig
def triangle(freq, levels=16):
    """4-bit stepped triangle, like the NES triangle channel."""
    ph = _phase(freq)
    tri = 4.0 * np.abs(ph - 0.5) - 1.0
    if levels and not MODERN:
        tri = np.round((tri + 1.0) * (levels - 1) / 2.0) / ((levels - 1) / 2.0) - 1.0
    return np.where(np.asarray(freq) > 0, tri, 0.0)


@sig
def saw(freq):
    if MODERN:
        return _blsaw(freq)
    ph = _phase(freq)
    return np.where(np.asarray(freq) > 0, 2.0 * ph - 1.0, 0.0)


@sig
def sine(freq):
    ph = _phase(freq)
    return np.where(np.asarray(freq) > 0, np.sin(2 * np.pi * ph), 0.0)


@sig
def fm(freq, ratio=2.0, index=2.0, index_decay=None):
    """Two-operator FM tone (a nod to the Mega Drive's YM2612). `index_decay`
    is an optional array scaling the modulation index over time."""
    freq = np.asarray(freq, dtype=float)
    mod = np.sin(2 * np.pi * _phase(freq * ratio))
    idx = index if index_decay is None else index * index_decay
    ph = 2 * np.pi * np.cumsum(freq / SR)
    return np.where(freq > 0, np.sin(ph + idx * mod), 0.0)


_rng = np.random.default_rng(1989)


def _lfsr(short):
    """The NES noise channel's shift register: 32767 steps (hissy) or the
    93-step short mode (metallic, pitched)."""
    reg = 1
    out = []
    taps = 6 if short else 1
    for _ in range(93 if short else 32767):
        bit = (reg ^ (reg >> taps)) & 1
        reg = (reg >> 1) | (bit << 14)
        out.append(1.0 if reg & 1 else -1.0)
    return np.array(out)


_LFSR_LONG = _lfsr(False)
_LFSR_SHORT = _lfsr(True)


@sig
def noise(freq, short=False):
    """Noise clocked at `freq` Hz (the higher, the brighter)."""
    table = _LFSR_SHORT if short else _LFSR_LONG
    pos = np.cumsum(np.asarray(freq, dtype=float) / SR)
    idx = pos.astype(np.int64)
    if MODERN and not short:
        # Smooth noise: the clocked values joined by straight lines.
        frac = pos - idx
        return table[idx % len(table)] * (1.0 - frac) + table[(idx + 1) % len(table)] * frac
    return table[idx % len(table)]


@sig
def white(seconds):
    return _rng.uniform(-1.0, 1.0, n_samples(seconds))


# --- Envelopes ---------------------------------------------------------

@sig
def adsr(seconds, a=0.005, d=0.05, s=0.6, r=0.05):
    """Linear attack, decay to level `s`, hold, release over the last `r`."""
    n = n_samples(seconds)
    t = np.arange(n) / SR
    env = np.ones(n)
    na, nd = int(a * SR), int(d * SR)
    if na:
        env[:na] = np.linspace(0.0, 1.0, na, endpoint=False)
    if nd:
        end = min(n, na + nd)
        env[na:end] = np.linspace(1.0, s, end - na, endpoint=False)
        env[end:] = s
    else:
        env[na:] = s
    nr = int(r * SR)
    if nr and nr < n:
        env[-nr:] *= np.linspace(1.0, 0.0, nr)
    return env


@sig
def decay(seconds, tau=0.1, attack=0.002):
    """Exponential decay (a struck or plucked sound)."""
    t = t_axis(seconds)
    env = np.exp(-t / tau)
    na = int(attack * SR)
    if na:
        env[:na] *= np.linspace(0.0, 1.0, na, endpoint=False)
    nf = min(len(env), int(0.004 * SR))
    env[-nf:] *= np.linspace(1.0, 0.0, nf)
    return env


@sig
def ramp(seconds, a, b):
    return np.linspace(a, b, n_samples(seconds))


@sig
def swell(seconds, peak=0.4):
    """Rises to a peak at `peak` (0..1) of the length, then falls."""
    n = n_samples(seconds)
    x = np.linspace(0.0, 1.0, n)
    return np.where(x < peak, x / peak, (1.0 - x) / (1.0 - peak)) ** 1.2


@sig
def gate(seconds, rate, duty=0.5):
    """On/off flutter (tremolo steps, crackle)."""
    t = t_axis(seconds)
    return np.where((t * rate) % 1.0 < duty, 1.0, 0.0)


@sig
def random_gate(seconds, rate, density=0.5):
    """Random on/off steps `rate` times a second (crackling fire)."""
    n = n_samples(seconds)
    steps_n = int(seconds * rate) + 1
    vals = (_rng.uniform(0, 1, steps_n) < density).astype(float)
    return np.repeat(vals, int(SR / rate) + 1)[:n]


# --- Filters and effects ----------------------------------------------

@sig
def lowpass(x, cutoff):
    """One-pole lowpass (the kernel is the filter's impulse response)."""
    x = np.asarray(x, dtype=float)
    a = 1.0 - np.exp(-2 * np.pi * cutoff / SR)
    length = min(len(x), max(8, int(6.0 / a)))
    kernel = a * (1.0 - a) ** np.arange(length)
    return np.convolve(x, kernel)[:len(x)]


@sig
def highpass(x, cutoff):
    return np.asarray(x, dtype=float) - lowpass(x, cutoff)


@sig
def bandpass(x, lo, hi):
    return lowpass(highpass(x, lo), hi)


@sig
def bitcrush(x, bits=6):
    if MODERN:
        bits = bits + 5
    levels = 2 ** (bits - 1)
    return np.round(np.asarray(x) * levels) / levels


@sig
def hold(x, factor):
    """Sample-rate reduction: repeat every `factor`-th sample."""
    x = np.asarray(x)
    if factor <= 1 or MODERN:
        return x
    return np.repeat(x[::factor], factor)[:len(x)]


@sig
def echo(x, delay=0.12, gain=0.4, times=2):
    x = np.asarray(x, dtype=float)
    d = int(delay * SR)
    out = np.concatenate([x, np.zeros(d * times)])
    for k in range(1, times + 1):
        out[k * d:k * d + len(x)] += x * gain ** k
    return out


@sig
def distort(x, drive=2.0):
    return np.tanh(np.asarray(x) * drive) / np.tanh(drive)


# --- Mixing ------------------------------------------------------------

def pad_to(x, n):
    x = np.asarray(x, dtype=float)
    if len(x) >= n:
        return x[:n]
    return np.concatenate([x, np.zeros(n - len(x))])


@sig
def mix(*layers):
    """Sum layers. Each is an array, or (array, delay_seconds) or
    (array, delay_seconds, gain)."""
    parts = []
    for layer in layers:
        if isinstance(layer, tuple):
            arr = np.asarray(layer[0], dtype=float)
            delay = layer[1] if len(layer) > 1 else 0.0
            gain = layer[2] if len(layer) > 2 else 1.0
        else:
            arr, delay, gain = np.asarray(layer, dtype=float), 0.0, 1.0
        parts.append((arr * gain, int(delay * SR)))
    total = max(len(a) + d for a, d in parts)
    out = np.zeros(total)
    for a, d in parts:
        out[d:d + len(a)] += a
    return out


@sig
def seq(*pieces):
    """Play pieces one after another."""
    return np.concatenate([np.asarray(p, dtype=float) for p in pieces])


@sig
def silence(seconds):
    return np.zeros(n_samples(seconds))


def finish(x, peak=0.9, fade=0.004):
    """Normalise to `peak`, fade the last few ms so nothing clicks, and
    return float samples in -1..1."""
    x = np.asarray(x, dtype=float)
    x = x - x.mean()
    top = np.max(np.abs(x)) if len(x) else 0.0
    if top > 0:
        x = x * (peak / top)
    nf = min(len(x), int(fade * SR))
    if nf:
        x[-nf:] *= np.linspace(1.0, 0.0, nf)
        x[:nf] *= np.linspace(0.0, 1.0, nf)
    return x


def to_int16(x):
    """Signed 16-bit samples (the sound bank's format since version 2)."""
    return np.clip(np.round(np.asarray(x) * 32767.0), -32767, 32767).astype("<i2")


def to_int8(x):
    """Signed 8-bit samples, the way Godot's AudioStreamWAV wants them."""
    return np.clip(np.round(np.asarray(x) * 127.0), -127, 127).astype(np.int8)
