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

The impact pass (2026-11-11) added the front and the weight of a blow:

  crack      the bite on a blow's front: 2 to 7 kHz, under 10 ms, driven noise, by material (CRACK)
  bite       lays a crack on a blow so it is a set share of the blow's first 20 ms over 2.5 kHz
  glue       drives a blow into a soft ceiling over its loudness, so the crack bites without spiking
  grains     sparse little impacts at random times (grit, sparks, splinters, ice bits): no pitch
  boom       the room-shaking low blow under a Super, its weight in the body band
  inhale     air pulled in before a Super, cut dead at the end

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


## The crack (impact pass, 2026-11-11): the bite on the front of a blow, 2 to 7 kHz, under 10 ms, driven
## noise and never a tone. Each material bites its own way: (low Hz, high Hz, seconds, decay seconds, drive).
## Steel bites higher and tighter, blunt is a wider, lower knock, flesh is softer and wetter (a slap rides
## under it), wood is dry and mid, glass is the highest, a lightning clap is flat and wide.
CRACK = {
    "steel": (3000, 7000, 0.0075, 0.0028, 3.0),
    "blunt": (2000, 5200, 0.0095, 0.0042, 2.4),
    "flesh": (2000, 4600, 0.0090, 0.0038, 1.8),
    "wood": (2200, 5600, 0.0085, 0.0032, 2.6),
    "glass": (3200, 7000, 0.0080, 0.0028, 3.0),
    "clap": (2000, 7000, 0.0095, 0.0045, 3.5),
}
## Nothing of a crack is left over this (no hiss: the rule is "never over about 9 kHz").
CRACK_CEILING = 7500


def crack(material="blunt", gain=1.0, sec=None):
    """The bite on the front of a blow: band-limited noise driven into saturation, then band-limited
    again (4 poles over CRACK_CEILING) so the drive's harmonics never become hiss. Under 10 ms, an
    attack under 0.3 ms. Flesh adds a damp slap under 2.4 kHz, the wet part of a blow."""
    lo, hi, length, tau, drive = CRACK[material]
    length = min(sec or length, 0.0095)
    raw = bp(noise(length), lo * 0.8, hi * 1.2)
    raw = raw / (np.abs(raw).max() or 1.0)
    x = sat(raw * env_dec(length, tau, 0.0002) * 1.6, drive)
    x = s32.lp(hp(x, lo), min(hi, CRACK_CEILING), 4)
    x = x / (np.abs(x).max() or 1.0)
    # The last millisecond fades so nothing clicks.
    k = min(len(x), n(0.001))
    x[-k:] *= np.linspace(1.0, 0.0, k)
    if material == "flesh":
        slap = bp(noise(0.018), 700, 2400) * env_dec(0.018, 0.005, 0.0004)
        slap = slap / (np.abs(slap).max() or 1.0)
        x = mix(x, (slap, 0.0005, 0.55))
    return x * gain


## Where the crack is measured: the first BITE_MS of a blow, its energy over BITE_HZ (as tools/sound_audit.py's DULL).
BITE_MS = 20.0
BITE_HZ = 2500.0


def _high_energy(x):
    size = 1 << int(np.ceil(np.log2(max(len(x), 64) * 4)))
    spec = np.abs(np.fft.rfft(x, size)) ** 2
    f = np.fft.rfftfreq(size, 1.0 / s.SR)
    return float(spec[f >= BITE_HZ].sum() / size), float(spec.sum() / size)


def bite(x, material="blunt", share=0.2, at=0.0, sec=None):
    """A blow `x` with its crack laid on at `at` seconds, as loud as it takes for the crack to be `share`
    of the energy of the blow's first BITE_MS (over BITE_HZ): so every blow bites by the same measure
    whatever its body, and a rung bites harder by asking for a bigger share."""
    x = np.asarray(x, float)
    c = crack(material, 1.0, sec)
    i = int(at * s.SR)
    head = x[i:i + n(BITE_MS / 1000.0)]
    hi_x, all_x = _high_energy(head)
    hi_c, all_c = _high_energy(c)
    den = hi_c - share * all_c
    g2 = (share * all_x - hi_x) / den if den > 0 else 0.0
    if g2 <= 0:
        return x
    return mix(x, (c * np.sqrt(g2), at, 1.0))


def glue(x, crest_db, blow_ms=250.0):
    """Drives a blow into a soft ceiling `crest_db` over the loudness of its first `blow_ms`, so a crack
    on its front stays a bite and not a spike that the bank's peak limit would pay for in loudness (a
    blow, its crack and its body come out of it as one driven sound)."""
    x = np.asarray(x, float)
    peak = float(np.abs(x).max()) or 1.0
    on = int(np.argmax(np.abs(x) > 0.1 * peak))
    seg = x[on:on + n(blow_ms / 1000.0)]
    ceiling = float(np.sqrt(np.mean(seg ** 2))) * 10 ** (crest_db / 20.0)
    if peak <= ceiling:
        return x
    return np.tanh(x / ceiling) * ceiling


def grains(sec, rate, lo, hi, tau=0.004, decay=None, seed_gain=1.0):
    """Sparse little impacts (grit, sparks, splinters, ice bits): `rate` grains a second at the start,
    thinning as `decay` seconds pass, each a few ms of noise in lo..hi Hz at its own random level.
    Grains land at random, so no pitch is ever heard."""
    out = np.zeros(n(sec))
    decay = decay or sec * 0.4
    grain = n(tau * 4)
    tt = t(sec)
    chance = rate / s.SR * np.exp(-tt / decay)
    hits = np.nonzero(s._rng.random(len(out)) < chance)[0]
    shape = env_dec(tau * 4, tau, 0.0003)
    for i in hits:
        g = noise(tau * 4) * shape * (0.3 + 0.7 * s._rng.random()) * seed_gain
        end = min(len(out), i + grain)
        out[i:end] += g[:end - i]
    return s32.lp(hp(out, lo), hi, 4)


def boom(sec, f0=150, f1=48, drive=6.0):
    """The room-shaking low blow under the biggest moves: a driven body falling from `f0` (its harmonics
    in the 120 to 600 Hz band a phone plays), a rumble in the low body band, a little sub under it."""
    return mix(body(f0, f1, sec, drive, tau=sec * 0.28), (thud(0.07, 480), 0.0, 1.6),
               (bp(noise(sec), 90, 380) * env_dec(sec, sec * 0.3, 0.004) * 1.6, 0.0, 1.0),
               (rumble(sec, 240), 0.01, 0.55),
               (sub(f0 * 0.45, max(f1 * 0.7, 30), sec * 0.7), 0.0, 0.25))


def inhale(sec, lo=260, hi=1700, body_gain=1.0):
    """Air pulled in before a Super: a noise band rising from `lo` to `hi` Hz (no pitch: it is breath, not
    a tone), a low pressure swelling under it, both cut dead at the end so the blow after it is the event."""
    tt = t(sec) / sec
    air = swish(sec, lo, hi, 0.97, q=0.25)
    pressure = bp(noise(sec), 110, 420) * tt ** 2.2 * 1.4
    x = air * 1.6 + pressure * body_gain
    k = n(0.006)
    x[-k:] *= np.linspace(1.0, 0.0, k)
    return x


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
