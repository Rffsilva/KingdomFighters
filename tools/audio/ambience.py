"""Ambience beds (2026-11-07): one seamless 24 second stereo loop per place,
played on their own bus under the music (audio/ambience/<name>.ogg). They are
air, not tunes: wind, damp, fire, rain, a drone you feel more than hear. All
made from noise and sines by our own filters, like everything else.

A bed loops seamlessly because every slow movement in it (gust, breath,
bellows) is a whole number of cycles per loop, every drone is tuned to a whole
number of cycles in the loop, and every filter runs on the loop tiled three
times, keeping the middle copy.

  courtyard        the castle in a cold wind, a far low hum
  crypt            damp stone air, a low drone, a slow breath
  graveyard        a thin wind with a whistle in it
  warcamp          wind, a fire's crackle, a far drum
  troll_caverns    deep cave, water trickling, a throb
  ember_forge      a furnace roar breathing in and out, crackle
  dragons_roost    a high howl and a deep thermal
  scrapmoor        reeds in the wind
  scrapmoor_rain   rain on mud and a far grumble
  siege            the field before the gate at dusk: wind, torches, the enemy host murmuring, far war drums

Each is brought to BED_RMS_DB; the game puts them under the music with the
Ambience bus (SoundPlayer.AMBIENCE_TRIM_DB).
"""
import zlib

import numpy as np

import synth32 as s32

SR = 32000
LOOP = 24.0
N = int(SR * LOOP)
BED_RMS_DB = -30.0
BEDS = ["courtyard", "crypt", "graveyard", "warcamp", "troll_caverns", "ember_forge", "dragons_roost", "scrapmoor", "scrapmoor_rain", "siege"]


def _t():
    return np.arange(N) / SR


def _filter(x, fn):
    """fn on the loop as a circle: tiled three times, the middle copy kept."""
    return fn(np.concatenate([x, x, x]))[N:2 * N]


def _noise(rng):
    return rng.standard_normal(N)


def _bp(x, lo, hi):
    return _filter(x, lambda y: s32.lp(s32.hp(y, lo), hi, 2))


def _lp(x, hz):
    return _filter(x, lambda y: s32.lp(y, hz, 2))


def _cyc(k, phase=0.0):
    """A slow wave of k whole cycles per loop, 0 to 1."""
    return 0.5 + 0.5 * np.sin(2 * np.pi * k * _t() / LOOP + phase)


def _gust(rng, depth=0.6, ks=(2, 3, 5)):
    g = sum(_cyc(k, float(rng.random()) * 6.28) for k in ks) / len(ks)
    return (1 - depth) + depth * g


def _drone(freqs, gain=1.0, drive=2.0, breath=2):
    """Sines tuned to whole cycles per loop, driven a little, breathing."""
    tt = _t()
    x = 0
    for i, f in enumerate(freqs):
        f = round(f * LOOP) / LOOP
        x = x + np.sin(2 * np.pi * f * tt + i)
    x = np.tanh(x / max(len(freqs), 1) * drive) * (0.6 + 0.4 * _cyc(breath, float(zlib.crc32(str(freqs).encode()) % 6)))
    return x * gain


def _crackle(rng, density, lo, hi, tau_ms=6.0, gain=1.0):
    """Sparse pops: impulses at random places, each a short filtered burst."""
    imp = (rng.random(N) < density / SR) * rng.random(N)
    k = int(SR * tau_ms / 1000 * 6)
    kern = np.exp(-np.arange(k) / (SR * tau_ms / 1000))
    # Circular convolution (the loop's end feeds its start).
    x = np.real(np.fft.irfft(np.fft.rfft(imp) * np.fft.rfft(kern, N), N))
    return _bp(x * rng.standard_normal(N).clip(-1, 1), lo, hi) * gain * 6


def _stereo(left, right):
    return np.stack([left, right], axis=1)


def _pair(rng, make):
    """Two independent takes of a noise texture: a wide bed."""
    return _stereo(make(rng), make(rng))


def bed(name):
    rng = np.random.default_rng(zlib.crc32(name.encode()))
    if name == "courtyard":
        wind = _pair(rng, lambda r: _bp(_noise(r), 120, 700) * _gust(r, 0.7) * 1.0 + _bp(_noise(r), 1200, 2600) * _gust(r, 0.8) * 0.06)
        hum = _drone([55.0, 82.5], 0.12)[:, None]
        x = wind + hum
    elif name == "crypt":
        air = _pair(rng, lambda r: _lp(_noise(r), 380) * _gust(r, 0.5, (1, 2, 3)) * 0.9 + _bp(_noise(r), 2000, 5000) * 0.02)
        x = air + _drone([49.0, 73.5, 55.0], 0.22)[:, None]
    elif name == "graveyard":
        def thin(r):
            whistle = _bp(_noise(r), 650, 900) * _gust(r, 0.95, (3, 4)) * 0.25
            return _bp(_noise(r), 200, 1400) * _gust(r, 0.8) * 0.55 + whistle
        x = _pair(rng, thin) + _drone([41.2, 61.8], 0.12)[:, None]
    elif name == "warcamp":
        wind = _pair(rng, lambda r: _bp(_noise(r), 100, 600) * _gust(r, 0.6) * 0.6)
        fire = _pair(rng, lambda r: _crackle(r, 55, 800, 3500, 5.0, 0.5) + _bp(_noise(r), 120, 500) * 0.15)
        boom = np.zeros(N)
        for i in range(6):
            at = int((i * 4.0 + 1.0) * SR)
            k = int(SR * 1.0)
            tt = np.arange(k) / SR
            hit = np.sin(2 * np.pi * 58 * tt * np.exp(-tt * 1.5)) * np.exp(-tt * 5)
            boom[at:at + k] += hit[:N - at] * (0.7 if i % 2 else 1.0)
        x = wind + fire + (boom * 0.18)[:, None]
    elif name == "troll_caverns":
        trickle = _pair(rng, lambda r: _bp(_noise(r), 2500, 7000) * (0.3 + 0.7 * _bp(_noise(r), 4, 40)).clip(0, 1) * 0.04)
        throb = _drone([36.0, 54.0], 0.3, 2.5, 3)[:, None]
        x = trickle + throb + _pair(rng, lambda r: _lp(_noise(r), 260) * _gust(r, 0.4, (1, 2)) * 0.5)
    elif name == "ember_forge":
        def roar(r):
            bellows = 0.45 + 0.55 * _cyc(3)
            return (_bp(_noise(r), 60, 450) * bellows * 1.3 + _bp(_noise(r), 450, 2200) * bellows * 0.18
                    + _crackle(r, 80, 900, 4000, 5.0, 0.55))
        x = _pair(rng, roar) + _drone([43.7, 65.4], 0.18)[:, None]
    elif name == "dragons_roost":
        def howl(r):
            return (_bp(_noise(r), 350, 1800) * _gust(r, 0.9, (2, 3, 4)) * 0.55 + _bp(_noise(r), 900, 1300) * _gust(r, 0.95, (3, 5)) * 0.18)
        x = _pair(rng, howl) + _drone([44.0, 66.0], 0.2, 2.0, 2)[:, None]
    elif name == "scrapmoor":
        def reeds(r):
            return _bp(_noise(r), 1000, 3500) * _gust(r, 0.8, (3, 5, 7)) * 0.16 + _bp(_noise(r), 150, 600) * _gust(r, 0.6) * 0.5
        x = _pair(rng, reeds) + _drone([55.0], 0.1)[:, None]
    elif name == "scrapmoor_rain":
        def rain(r):
            return (_bp(_noise(r), 1800, 7000) * 0.2 + _bp(_noise(r), 400, 1200) * (0.5 + 0.5 * (r.random(N) > 0.85)).astype(float) * 0.06
                    + _crackle(r, 300, 1500, 5000, 3.0, 0.08))
        x = _pair(rng, rain) + _pair(rng, lambda r: _lp(_noise(r), 120) * _gust(r, 0.9, (1, 2)) * 0.3)
    elif name == "siege":
        # The field before the castle's gate under siege (Battles, 2026-11-11): a low wind, the wall's
        # torches crackling, the enemy host as a murmur that swells and settles (a crowd of throats is
        # noise through an "oh"), and far war drums, two by two, every three seconds.
        def field(r):
            wind = _bp(_noise(r), 110, 650) * _gust(r, 0.6) * 0.7
            host = (_bp(_noise(r), 380, 560) * 0.8 + _bp(_noise(r), 700, 950) * 0.35) * (0.35 + 0.65 * _gust(r, 0.9, (2, 3, 4)) ** 2) * 0.45
            return wind + host + _crackle(r, 30, 800, 3200, 5.0, 0.35)
        boom = np.zeros(N)
        k = int(SR * 0.9)
        tt = np.arange(k) / SR
        hit = np.tanh(3 * np.sin(2 * np.pi * 92 * tt * np.exp(-tt * 1.2))) * np.exp(-tt * 6)
        for i in range(8):
            for j, g in ((0, 1.0), (1, 0.7)):
                at = int((i * 3.0 + 0.5 + 0.38 * j) * SR)
                boom[at:at + k] += hit[:N - at] * g * (0.8 if i % 2 else 1.0)
        boom = _bp(boom, 60, 400)
        x = _pair(rng, field) + (boom * 0.16)[:, None] + _drone([55.0, 82.5], 0.08)[:, None]
    else:
        raise KeyError(name)
    x = x - x.mean(axis=0)
    rms = float(np.sqrt(np.mean(x ** 2))) or 1e-9
    x = x * (10 ** (BED_RMS_DB / 20.0) / rms)
    return np.clip(x, -0.95, 0.95)


def seam(x):
    """The jump across the loop's end, against the typical step between neighbours (about 1 for a clean seam)."""
    jump = np.abs(x[0] - x[-1]).mean()
    typical = np.abs(np.diff(x, axis=0)).mean()
    return float(jump / (typical or 1e-9))
