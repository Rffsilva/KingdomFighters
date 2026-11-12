"""The sample layer (sound frame v2, 2026-11-12): building blocks that make sound effects out of real
recordings (the CC0 clips in tools/audio/samples/, listed in SOURCES.md, cut by sample_cut.py) instead
of oscillators. Everything is numpy, at the bank's rate, and deterministic: a sound's random choices
come from rng(name), seeded by its name.

  load        a clip by name (mono float at SR), cached
  trim        a length from the onset, faded at the end
  pitch       shift by resampling (semitones; down makes it longer and heavier)
  reverse     backwards (air pulled in)
  layer       parts laid with offsets and gains in dB
  shape       transient shaping: lift or lower the attack against the sustain
  sat         soft saturation (tanh), with its drive in dB
  lowshelf / highshelf / peak / lowpass / highpass   RBJ biquads
  damp        forces a sound to fall 30 dB within a time after its peak (nothing rings)
  room        a short baked room: an exponentially decaying, low passed noise tail, convolved
  blow_level  the blow (its first BLOW_MS from the onset) at a loudness in dB RMS, peaks bent under 0.95
  DIRECTION / PROFILES / profile()   the one switch between the two directions (see below)

Since the rollout (2026-11-12) every combat sound in the bank is made from these blocks by
tools/audio/sfx_sampled.py; sampled_frames.py is the frame that chose between A and B.
"""
import os
import wave
import zlib

import numpy as np

SR = 32000
HERE = os.path.dirname(os.path.abspath(__file__))
SAMPLES = os.path.join(HERE, "samples")
BLOW_MS = 250.0
_cache = {}

## The direction of every combat sound (the rollout, 2026-11-12): ONE switch. Ricardo is choosing by ear
## between the frame's two directions; change this letter and rerender (python3 tools/gen_audio.py --sfx).
##   A "Raw steel and bone": the recordings layered tight and dry, little processing.
##   B "Heavy cinema": the same layers plus a copy pitched about an octave down under the blow, real low
##     booms under heavies, Skills and Supers, more saturation, a slightly bigger baked room on rungs 3 to 5.
DIRECTION = "B"
## What differs between the two (tools/audio/sfx_sampled.py reads it through profile()):
##   drive     saturation of the body layers (dB into tanh)
##   under     the octave copy under a blow: tier -> (semitones, gain dB); None leaves it out
##   boom      gain (dB) added to every real low boom layer under heavies, Skills and Supers; None leaves them out
##   room      the baked room on rungs 3 to 5 (Skills, Supers, KO): (rt seconds, wet dB); None is dry
##   shelf     a low shelf on every blow from rung 2 up: (Hz, dB)
##   length    how much longer than the id's frozen length a sound may run (the room needs a little)
##   crack     the share of a blow's first 20 ms over 2.5 kHz the recorded crack is laid on to (sound_audit DULL)
PROFILES = {
    "A": dict(name="Raw steel and bone", drive=3.0, under=None, boom=None, room=None, shelf=(150.0, 0.0),
              length=1.0, crack=0.22),
    "B": dict(name="Heavy cinema", drive=8.0,
              under={"l": (-5, -12.0), "m": (-7, -8.0), "h": (-12, -6.0), "skill": (-12, -4.0)},
              boom=0.0, room=(0.45, -15.0), shelf=(150.0, 1.5), length=1.12, crack=0.20),
}


def profile():
    return PROFILES[DIRECTION]


def rng(name):
    return np.random.default_rng(zlib.crc32(name.encode()))


def n(sec):
    return max(1, int(round(sec * SR)))


def load(name):
    if name not in _cache:
        with wave.open(os.path.join(SAMPLES, name + ".wav"), "rb") as w:
            assert w.getframerate() == SR and w.getnchannels() == 1 and w.getsampwidth() == 2, name
            _cache[name] = np.frombuffer(w.readframes(w.getnframes()), dtype="<i2").astype(np.float64) / 32768.0
    return _cache[name].copy()


def onset(x, frac=0.1):
    x = np.asarray(x, float)
    return int(np.argmax(np.abs(x) > frac * (np.abs(x).max() or 1.0)))


def trim(x, sec, start=None, fade=0.25):
    """`sec` seconds from the onset (or from `start` seconds), the last `fade` share faded out."""
    x = np.asarray(x, float)
    a = max(0, onset(x) - n(0.002)) if start is None else n(start)
    y = x[a:a + n(sec)].copy()
    k = max(1, int(len(y) * fade))
    y[-k:] *= 0.5 + 0.5 * np.cos(np.linspace(0, np.pi, k))
    return y


def pitch(x, semis):
    """Resampled: -12 is an octave down and twice as long."""
    x = np.asarray(x, float)
    step = 2.0 ** (semis / 12.0)
    pos = np.arange(0, len(x) - 1, step)
    return np.interp(pos, np.arange(len(x)), x)


def reverse(x):
    return np.asarray(x, float)[::-1].copy()


def gain(db):
    return 10 ** (db / 20.0)


def layer(*parts):
    """Each part is a signal or (signal, offset seconds, gain dB)."""
    items = [(p, 0.0, 0.0) if isinstance(p, np.ndarray) else (p[0], p[1] if len(p) > 1 else 0.0, p[2] if len(p) > 2 else 0.0)
             for p in parts]
    size = max(n(o) + len(np.asarray(sig)) for sig, o, _ in items)
    out = np.zeros(size)
    for sig, o, db in items:
        sig = np.asarray(sig, float)
        out[n(o):n(o) + len(sig)] += sig * gain(db)
    return out


def envelope(x, ms):
    w = max(1, n(ms / 1000.0))
    return np.sqrt(np.convolve(np.asarray(x, float) ** 2, np.ones(w) / w, mode="full")[:len(x)] + 1e-12)


def shape(x, attack_db=0.0, sustain_db=0.0, fast_ms=1.0, slow_ms=25.0):
    """Transient shaping: where the fast envelope runs over the slow one (an attack) the gain is
    attack_db; elsewhere sustain_db."""
    x = np.asarray(x, float)
    fast, slow = envelope(x, fast_ms), envelope(x, slow_ms)
    att = np.clip((fast / slow - 1.0) / 1.5, 0.0, 1.0)
    g = gain(sustain_db) * (1 - att) + gain(attack_db) * att
    g = np.convolve(g, np.ones(16) / 16, mode="same")
    return x * g


def sat(x, drive_db=6.0):
    """Soft saturation: driven into tanh, brought back to the same peak."""
    x = np.asarray(x, float)
    pk = np.abs(x).max() or 1.0
    d = gain(drive_db)
    return np.tanh(x / pk * d) / np.tanh(d) * pk


def _biquad(x, b, a):
    b = np.asarray(b, float) / a[0]
    a = np.asarray(a, float) / a[0]
    b0, b1, b2, a1, a2 = b[0], b[1], b[2], a[1], a[2]
    y = np.empty(len(x))
    x1 = x2 = y1 = y2 = 0.0
    for i, v in enumerate(np.asarray(x, float).tolist()):
        o = b0 * v + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
        x2, x1, y2, y1 = x1, v, y1, o
        y[i] = o
    return y


def _w(hz, q):
    w0 = 2 * np.pi * min(hz, SR * 0.45) / SR
    return w0, np.cos(w0), np.sin(w0) / (2 * q)


def lowpass(x, hz, q=0.707):
    w0, c, al = _w(hz, q)
    return _biquad(x, [(1 - c) / 2, 1 - c, (1 - c) / 2], [1 + al, -2 * c, 1 - al])


def highpass(x, hz, q=0.707):
    w0, c, al = _w(hz, q)
    return _biquad(x, [(1 + c) / 2, -(1 + c), (1 + c) / 2], [1 + al, -2 * c, 1 - al])


def peak(x, hz, db, q=1.0):
    w0, c, al = _w(hz, q)
    A = 10 ** (db / 40.0)
    return _biquad(x, [1 + al * A, -2 * c, 1 - al * A], [1 + al / A, -2 * c, 1 - al / A])


def _shelf(x, hz, db, high):
    w0, c, al = _w(hz, 0.707)
    A = 10 ** (db / 40.0)
    s = 2 * np.sqrt(A) * al
    if high:
        b = [A * ((A + 1) + (A - 1) * c + s), -2 * A * ((A - 1) + (A + 1) * c), A * ((A + 1) + (A - 1) * c - s)]
        a = [(A + 1) - (A - 1) * c + s, 2 * ((A - 1) - (A + 1) * c), (A + 1) - (A - 1) * c - s]
    else:
        b = [A * ((A + 1) - (A - 1) * c + s), 2 * A * ((A - 1) - (A + 1) * c), A * ((A + 1) - (A - 1) * c - s)]
        a = [(A + 1) + (A - 1) * c + s, -2 * ((A - 1) + (A + 1) * c), (A + 1) + (A - 1) * c - s]
    return _biquad(x, b, a)


def lowshelf(x, hz, db):
    return _shelf(x, hz, db, False)


def highshelf(x, hz, db):
    return _shelf(x, hz, db, True)


def damp(x, sec30, hold=0.01):
    """After its peak (and `hold`), the sound falls at least 30 dB by `sec30` seconds: a ring is cut
    into a thud. The fall is exponential, so it never clicks."""
    x = np.asarray(x, float)
    pk = int(np.argmax(envelope(x, 3.0)))
    t = (np.arange(len(x)) - pk - n(hold)) / SR
    g = np.where(t > 0, np.exp(-t * np.log(10 ** 1.5) / max(sec30 - hold, 1e-3)), 1.0)
    return x * g


def room(x, rt=0.35, wet_db=-14.0, tone=2600.0, seed="room", pre=0.012):
    """A short baked room: the sound convolved with a decaying noise tail (`rt` seconds to -60 dB),
    low passed at `tone`, starting `pre` after the dry sound, `wet_db` under it, then added."""
    x = np.asarray(x, float)
    r = rng(seed)
    m = n(rt)
    ir = r.standard_normal(m) * np.exp(-np.arange(m) / SR * np.log(1000) / rt)
    ir = lowpass(ir, tone)
    ir /= np.sqrt(np.sum(ir ** 2)) or 1.0
    size = 1 << int(np.ceil(np.log2(len(x) + m)))
    wet = np.fft.irfft(np.fft.rfft(x, size) * np.fft.rfft(ir, size), size)[:len(x) + m]
    wet = np.concatenate([np.zeros(n(pre)), wet])
    wet *= gain(wet_db) * (np.sqrt(np.mean(x ** 2)) / (np.sqrt(np.mean(wet[:len(x)] ** 2)) or 1.0))
    return layer(x, wet)


def cut_tail(x, floor_db=-42.0):
    """Ends the sound where it stays under `floor_db` from its peak (with a short fade)."""
    x = np.asarray(x, float)
    loud = np.nonzero(np.abs(x) > np.abs(x).max() * gain(floor_db))[0]
    if len(loud):
        x = x[:loud[-1] + 1].copy()
    k = min(len(x), n(0.01))
    x[-k:] *= np.linspace(1, 0, k)
    return x


def blow_db(x):
    x = np.asarray(x, float)
    on = onset(x)
    seg = x[on:on + n(BLOW_MS / 1000.0)]
    return float(20 * np.log10(max(float(np.sqrt(np.mean(seg ** 2))), 1e-9)))


def blow_level(x, db, ceiling=0.95):
    """The blow at `db` (RMS of its first BLOW_MS from the onset), peaks bent under `ceiling` and the
    loudness held."""
    x = np.asarray(x, float) - np.mean(x)
    for _ in range(12):
        x = x * gain(db - blow_db(x))
        pk = np.abs(x).max()
        if pk <= ceiling:
            return x
        # Only what is over the knee is bent (a soft limiter), so the loudness moves little each pass.
        knee = ceiling * 0.7
        over = np.abs(x) > knee
        y = x.copy()
        y[over] = np.sign(x[over]) * (knee + (ceiling - knee) * np.tanh((np.abs(x[over]) - knee) / (ceiling - knee)))
        x = y
    return x * min(1.0, ceiling / (np.abs(x).max() or 1.0))
