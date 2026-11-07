"""The sound effect library: every sound the game plays, as a recipe built
from the voices in synth.py, finished in the 32/64-bit style by sfx32.py (room
tails, a low layer under heavy blows, levels per group, jingles played by an
orchestra). `build_all()` returns {name: int16 samples}.

Sounds are chosen by category, not one per Skill: scripts/game/sound_map.gd
turns an action's data (its element, projectile or area shape, weight)
into one of these names, so a new weapon or Skill has a sound the moment it
exists. The names are listed in docs/content/sound-list.md.

Naming: swing_<kind>_<l|m|h> (a weapon swing starting), hit_<type>_<l|m|h>
(an impact), cast_<type> / shot_<shape> (a projectile leaving), strike_<shape>
(something coming down on a spot), ground_<shape>, area_<shape> (a burst
around the user), buff_*, heal, dash, blink, leap, parry_ok_<look>, block_*,
dodge, evade, status_*, ui_*, jingle_*.
"""
import zlib

import numpy as np

import synth as s
import synth32 as s32
import sfx32
import dark as dk
from synth import note, semis, glide, steps, const, decay, adsr, mix, seq, pulse, triangle, noise, saw, white

TYPES = ["blunt", "slash", "pierce", "arcane", "holy", "fire", "nature", "ice", "sacred", "lightning", "ki"]
TIERS = ["l", "m", "h"]
TIER_LEN = {"l": 0.10, "m": 0.15, "h": 0.24}
TIER_GAIN = {"l": 0.75, "m": 0.88, "h": 1.0}
TIER_PITCH = {"l": 1.18, "m": 1.0, "h": 0.8}

PROJECTILE_SHAPES = ["arrow", "throw", "axe", "spin", "spear", "chain", "boulder", "beam", "tornado",
                     "crescent", "ki", "roar", "missile"]
STRIKE_SHAPES = ["pillar", "rune", "arrow_rain", "meteor", "lightning", "flames", "thorns", "clap"]
GROUND_SHAPES = ["roots", "fissure", "stampede", "crawl_rune"]
AREA_SHAPES = ["shockwave", "quake", "spin", "nova", "vortex", "frost", "flames", "thorns", "bloom",
               "holy_light", "rune_ring", "sky_bolts", "meteor_shower", "sky_lightning", "clock", "roar",
               "sweep", "chi", "gale"]
SWING_KINDS = ["slash", "blunt", "pierce", "fist", "kick", "whip"]
ELEMENT_SWINGS = ["arcane", "holy", "fire", "nature", "ice", "sacred", "lightning", "ki"]
BUFFS = ["power", "haste", "ward", "nature", "arcane"]
STATUSES = ["burn", "poison", "bleed", "slow", "root", "stun", "generic"]
DEFENSE_LOOKS = ["plain", "flash", "bubble", "holy"]
UI = ["move", "select", "back", "error", "start", "tab"]
JINGLES = ["fight", "victory", "defeat", "round_win", "levelup", "hard_wave"]


# --- Building blocks ---------------------------------------------------

def thump(f0, f1, dur, tau=None):
    """A low triangle drop: the body of an impact."""
    return triangle(glide(f0, f1, dur)) * decay(dur, tau or dur * 0.45)


def burst(dur, rate0, rate1, tau=None, short=False, attack=0.001):
    """Clocked noise sweeping from one rate to another."""
    return noise(glide(rate0, rate1, dur), short) * decay(dur, tau or dur * 0.4, attack)


def blip(f0, f1, dur, duty=0.5, tau=None):
    return pulse(glide(f0, f1, dur), duty) * decay(dur, tau or dur * 0.5)


def arp_up(notes, each, duty=0.5, tau=None, vib=0.0):
    """Notes in a row, each decaying a bit (a chime or a sparkle)."""
    out = []
    for n_ in notes:
        f = note(n_) if isinstance(n_, str) else n_
        dur = each * 1.6
        tone = pulse(s.vibrato(const(f, dur), 7, vib) if vib else const(f, dur), duty) * decay(dur, tau or each * 1.2)
        out.append((tone, len(out) * each))
    return mix(*out)


def whoosh(dur, hi, lo, peak=0.35, rate_curve=1.0):
    return noise(glide(hi, lo, dur, rate_curve)) * s.swell(dur, peak)


# --- Type flavours: the tonal character of each element ------------

def flavor(kind, dur, scale=1.0):
    """A short layer that makes a hit or a cast sound like `kind`."""
    d = dur
    if kind == "blunt":
        return mix(thump(note("A2") * scale, note("A1"), d), burst(d * 0.6, 3000, 800) * 0.4)
    if kind == "slash":
        return mix(burst(d, 12000, 6000, d * 0.3) * 0.6, blip(3200 * scale, 1300, d, 0.125, d * 0.4) * 0.6)
    if kind == "pierce":
        return mix(blip(2400 * scale, 700, d * 0.8, 0.25, d * 0.25), burst(d * 0.4, 9000, 4000) * 0.4)
    if kind == "arcane":
        notes = [note("E5") * scale, note("B5") * scale, note("G5") * scale, note("E6") * scale]
        return mix(arp_up(notes, d / 5.0, 0.25, d * 0.4, vib=0.3), blip(note("E3"), note("E4"), d, 0.25) * 0.35)
    if kind == "holy":
        return mix(arp_up([note("C6") * scale, note("G6") * scale, note("E7") * scale], d / 4.0, 0.5, d * 0.6),
                   thump(note("C3"), note("C2"), d * 0.7) * 0.5)
    if kind == "fire":
        crackle = burst(d * 1.2, 6000, 1800, d * 0.7) * s.random_gate(d * 1.2, 90, 0.6) * 0.7
        return mix(crackle, s.lowpass(burst(d, 7000, 900, d * 0.5), 1400) * 1.4, thump(note("D2"), note("D1"), d * 0.8) * 0.6)
    if kind == "nature":
        return mix(triangle(glide(520 * scale, 190, d)) * decay(d, d * 0.35),
                   s.bandpass(burst(d, 6000, 2000), 500, 2500) * 0.6)
    if kind == "ice":
        sparkle = [note(n_) * scale for n_ in ("E7", "C7", "G6", "E6", "C6")]
        return mix(arp_up(sparkle, d / 6.0, 0.125, d * 0.4), s.highpass(burst(d * 0.7, 14000, 8000), 2500) * 0.5)
    if kind == "sacred":
        a = note("G5") * scale
        return mix(arp_up([a, a * 1.5, a * 2], d / 4.0, 0.5, d * 0.7), arp_up([a * 1.007, a * 1.508, a * 2.01], d / 4.0, 0.25, d * 0.7) * 0.6,
                   thump(note("G2"), note("G1"), d * 0.8) * 0.6)
    if kind == "lightning":
        zig = np.repeat(s._rng.uniform(300, 1800, int(d * 40) + 2), int(s.SR / 40))[:s.n_samples(d)]
        return mix(burst(d, 14000, 5000, d * 0.35) * 0.8, pulse(zig, 0.125) * decay(d, d * 0.4) * 0.5, saw(const(note("A2"), d)) * decay(d, d * 0.3) * 0.4)
    if kind == "ki":
        chirp = pulse(glide(note("C4") * scale, note("C5") * scale, d * 0.6, 0.7), 0.5) * adsr(d, 0.01, 0.05, 0.6, 0.3)
        return mix(chirp * 0.5, pulse(glide(note("G4") * scale, note("G5") * scale, d * 0.6, 0.7), 0.25) * adsr(d, 0.01, 0.05, 0.5, 0.3) * 0.35,
                   thump(note("C3") * scale, note("C2"), d * 0.8) * 0.6, s.highpass(burst(d * 0.4, 12000, 6000, 0.05), 2000) * 0.4)
    raise KeyError(kind)


# --- Magic weight -------------------------------------------------------

MAGIC = ["arcane", "holy", "fire", "nature", "ice", "sacred", "lightning"]
# The note each school's spells are built on (their low body).
MAGIC_ROOT = {"arcane": "E2", "holy": "C2", "fire": "D2", "nature": "G2", "ice": "A2", "sacred": "G2", "lightning": "A2"}


def _rms(x):
    x = np.asarray(x, dtype=float)
    return float(np.sqrt((x ** 2).mean())) if len(x) else 0.0


def weighty(kind, out, dur, amount=1.0, peak=0.8):
    """Gives a magic sound body and power without making it louder: a
    detuned low voice, a sub drop and a rumble under the bright layers, then
    the whole is brought back to the loudness the thin sound had."""
    root = note(MAGIC_ROOT[kind])
    d = dur
    low = mix(pulse(glide(root * 2, root * 1.4, d), 0.25) * adsr(d, 0.01, 0.1, 0.7, 0.3) * 0.5,
              saw(glide(root * 2.02, root * 1.42, d)) * adsr(d, 0.01, 0.1, 0.6, 0.3) * 0.3,
              triangle(glide(root, root * 0.5, d * 1.1)) * decay(d * 1.1, d * 0.7) * 0.9,
              s.lowpass(burst(d * 0.8, 5000, 300, d * 0.4), 700) * 0.7)
    heavy = s.finish(mix(out, low * amount * 1.6), peak)
    ref = s.finish(out, peak)
    heavy = heavy * (_rms(ref) / max(_rms(heavy), 1e-9))
    return np.clip(heavy, -0.95, 0.95)


# --- Impacts (dark, "Grit and dread", 2026-11-07) ----------------------
# Every hit is a driven body (the weight, in the band small speakers play), a
# crunch rolled off at dark.TOP and a flesh thud; the element adds a layer of
# its own on top, never a chime or a sparkle. Loudness by tier: HIT_DB.

HIT_SHAPE = {"l": (280, 0.16), "m": (240, 0.22), "h": (210, 0.34)}
HIT_DB = {"l": -16.0, "m": -14.5, "h": -13.0}


def _hit_core(tier, body_gain=1.0, crunch_lo=1300, crunch_hi=None, crunch_tau=0.012, crunch_len=0.05, thud_hz=500):
    f0, d = HIT_SHAPE[tier]
    x = dk.mix(dk.body(f0, f0 * 0.42, d) * body_gain,
               (dk.crunch(crunch_len, crunch_lo, crunch_hi, crunch_tau), 0, 0.9),
               (dk.thud(d * 0.7, thud_hz), 0, 0.8))
    if tier == "h":
        x = dk.mix(x, (dk.rumble(0.5), 0.004, 0.38), (dk.sub(58, 40, 0.4), 0, 0.3))
    return x, d


def hit(kind, tier):
    h = TIERS.index(tier)
    if kind == "slash":
        x, d = _hit_core(tier, 0.8, 2000, dk.TOP + 1500, 0.035, 0.12, 700)
        x = dk.mix(x, (dk.resonator(410 - 40 * h, d + 0.05, drop=0.97) * (0.1 + 0.05 * h), 0, 1))
    elif kind == "pierce":
        x, d = _hit_core(tier, 0.75, 1500, 3500, 0.006, 0.04, 650)
        x = dk.mix(x, (dk.thud(d * 0.5, 900), 0.01, 0.6))
    elif kind == "fire":
        x, d = _hit_core(tier, 0.85)
        roar = dk.bp(dk.noise(d + 0.25), 150, 1800) * dk.env_dec(d + 0.25, d * 0.7, 0.003) * 2.0
        crackle = dk.bp(dk.noise(d + 0.25), 1500, dk.TOP) * (s._rng.random(dk.n(d + 0.25)) > 0.93) * dk.env_dec(d + 0.25, d * 0.6) * 3
        x = dk.mix(x, roar, crackle)
    elif kind in ("holy", "sacred"):
        x, d = _hit_core(tier, 0.85)
        root = 146.8 if kind == "holy" else 130.8
        sec = d + 0.12
        choir = (np.asarray(s32.choir(root, sec, 0.8))[:dk.n(sec)] + np.asarray(s32.choir(root * 1.06, sec, 0.5))[:dk.n(sec)]) * dk.env_dec(sec, sec * 0.5, 0.03)
        shimmer = dk.resonator(1180 if kind == "holy" else 880, sec, ratios=(1.0, 1.41, 2.13, 2.97), taus=(0.4, 0.3, 0.2, 0.1), drop=0.96)
        x = dk.mix(x, (choir * (0.3 + 0.1 * h), 0.02, 1), (shimmer * 0.08, 0.02, 1))
    elif kind == "arcane":
        x, d = _hit_core(tier, 0.85)
        sec = d + 0.2
        tt = dk.t(sec)
        drone = sum(np.sin(2 * np.pi * f * tt + i) for i, f in enumerate((73.4, 73.4 * 1.498, 77.8)))
        drone = dk.lp(dk.sat(drone * 0.5, 2.0) * dk.env_dec(sec, sec * 0.4, 0.01), 700)
        x = dk.mix(x, (drone * 0.4, 0, 1), (dk.bp(dk.noise(sec), 600, 2400) * dk.env_dec(sec, sec * 0.2) * 0.4, 0, 1))
    elif kind == "nature":
        x, d = _hit_core(tier, 0.85, 400, 1800, 0.03, 0.08, 450)
        x = dk.mix(x, (dk.resonator(190, d, ratios=(1.0, 2.3, 4.1), taus=(0.12, 0.08, 0.05), drop=0.9) * 0.3, 0, 1))
    elif kind == "ice":
        x, d = _hit_core(tier, 0.85, 1000, dk.TOP, 0.02, 0.07)
        glass = dk.resonator(720 - 60 * h, d + 0.15, ratios=(1.0, 2.31, 3.89, 5.71), taus=(0.25, 0.18, 0.12, 0.08), drop=0.995)
        x = dk.mix(x, (glass * 0.12, 0.005, 1))
    elif kind == "lightning":
        x, d = _hit_core(tier, 0.85)
        sec = d + 0.15
        zap = dk.bp(dk.noise(sec), 700, dk.TOP) * (s._rng.random(dk.n(sec)) > 0.85) * dk.env_dec(sec, sec * 0.35) * 2.5
        buzz = dk.lp(np.sign(np.sin(2 * np.pi * 110 * dk.t(sec))), 900) * dk.env_dec(sec, sec * 0.3) * 0.25
        x = dk.mix(x, zap, buzz)
    elif kind == "ki":
        x, d = _hit_core(tier, 1.0)
        x = dk.mix(x, (dk.lp(dk.noise(d), 600) * dk.env_dec(d, d * 0.3, 0.004) * 1.5, 0, 1))
    else:
        x, d = _hit_core(tier)
    if tier == "h":
        x = dk.room(x, dk.RT * 0.4, dk.WET * 0.6)
    return dk.level(dk.punch(x), HIT_DB[tier] + (0.5 if kind in MAGIC else 0.0))


def hit_super():
    """A layer on top of the impact of a Super: a huge driven body, a long
    rumble, a dull crack and a big room."""
    x = dk.mix(dk.body(190, 60, 0.6, dk.DRIVE + 1, tau=0.25), (dk.thud(0.3, 400), 0, 1.0),
               (dk.rumble(0.8), 0.02, 0.9), (dk.crunch(0.06, 1000, dk.TOP, 0.015), 0, 0.7), (dk.sub(55, 36, 0.6), 0, 0.4))
    return dk.level(dk.punch(dk.room(x, dk.RT * 0.5, dk.WET)), -13.5)


# --- Swings (dark, 2026-11-07) ----------------------------------------
# Air moving at the weight of the weapon: a band of noise sliding down
# (heavier: lower and longer), a low body for the heavy ones, a faint blade
# ring for edges, leather for fists and feet, and a dark element layer for
# magic swings. Quieter than the hits (SWING_DB) and never a blip.

SWING_DB = {"l": -16.0, "m": -15.0, "h": -14.0}


def _element_layer(kind, d):
    if kind == "fire":
        return dk.bp(dk.noise(d), 150, 1500) * dk.env_dec(d, d * 0.6, d * 0.3) * 1.5
    if kind in ("holy", "sacred"):
        root = 146.8 if kind == "holy" else 130.8
        return np.asarray(s32.choir(root, d, 0.6))[:dk.n(d)] * 0.6
    if kind == "arcane":
        tt = dk.t(d)
        drone = sum(np.sin(2 * np.pi * f * tt + i) for i, f in enumerate((146.8, 220.0 * 0.995, 155.6)))
        return dk.lp(dk.sat(drone * 0.5, 2.0), 700) * np.sin(np.pi * tt / d) * 0.6
    if kind == "ice":
        return dk.lp(dk.hp(dk.noise(d), 1200), 2800) * np.sin(np.pi * dk.t(d) / d) * 0.5
    if kind == "lightning":
        return dk.lp(dk.bp(dk.noise(d), 600, 2200) * (s._rng.random(dk.n(d)) > 0.9), 1800) * np.sin(np.pi * dk.t(d) / d) * 0.8
    if kind == "nature":
        return dk.bp(dk.noise(d), 300, 1400) * (0.5 + 0.5 * np.sin(2 * np.pi * 23 * dk.t(d))) * np.sin(np.pi * dk.t(d) / d) * 0.8
    if kind == "ki":
        return dk.lp(dk.noise(d), 400) * np.sin(np.pi * dk.t(d) / d) * 1.2
    raise KeyError(kind)


def swing(kind, tier):
    h = TIERS.index(tier)
    d = TIER_LEN[tier] * (1.5 if kind in ("kick", "blunt") else 1.3)
    p = TIER_PITCH[tier]
    if kind == "slash":
        x = dk.mix(dk.swish(d, 3200 * p, 600, 0.45), (dk.resonator(820 * p, d, drop=0.96) * 0.04, 0, 1))
    elif kind == "blunt":
        x = dk.mix(dk.swish(d, 1500 * p, 250, 0.55), (dk.body(110 * p, 60, d, 1.5, tau=d * 0.5) * 0.3, 0, 1))
    elif kind == "pierce":
        x = dk.swish(d * 0.8, 3000 * p, 900, 0.35)
    elif kind == "fist":
        x = dk.mix(dk.swish(d * 0.8, 2000 * p, 500, 0.4), (dk.thud(d * 0.4, 600) * 0.15, d * 0.3, 1))
    elif kind == "kick":
        x = dk.mix(dk.swish(d, 1700 * p, 350, 0.5), (dk.thud(d * 0.4, 500) * 0.15, d * 0.4, 1))
    elif kind == "whip":
        crack = dk.crunch(0.03, 1500, dk.TOP, 0.006)
        x = dk.mix(dk.swish(d * 0.6, 2800, 800, 0.8), (crack, d * 0.55, 1.4))
    else:
        x = dk.mix(dk.swish(d, 2400 * p, 450, 0.45), (_element_layer(kind, d), 0, 0.8))
    return dk.level(x, SWING_DB[tier])


# --- Projectile launches ----------------------------------------------

def cast(kind):
    """A projectile leaving: the type's flavour rising out of a puff of air."""
    d = 0.3
    rise = whoosh(d, 3000, 9000, 0.7, 0.8) * 0.35 if kind not in ("blunt",) else whoosh(d, 2500, 900, 0.5) * 0.5
    out = mix(rise, (flavor(kind, d * 0.9, 1.05), 0.03, 0.9))
    if kind in MAGIC:
        return weighty(kind, out, d * 1.3)
    return s.finish(out, 0.8)


def shot(shape):
    if shape == "arrow":
        d = 0.18
        out = mix(burst(0.02, 8000, 5000, 0.01) * 1.0, (whoosh(d, 12000, 4000, 0.2) * 0.4, 0.015), blip(note("B3"), note("B2"), 0.12, 0.5, 0.05) * 0.5)
    elif shape == "throw":
        d = 0.16
        out = mix(whoosh(d, 13000, 5000, 0.3) * 0.7, blip(note("A6"), note("A5"), d * 0.8, 0.125, d * 0.3) * 0.35)
    elif shape == "axe":
        d = 0.3
        out = mix(whoosh(d, 6000, 2500, 0.5) * s.gate(d, 22, 0.7), triangle(glide(180, 120, d)) * 0.4 * s.swell(d, 0.4))
    elif shape == "spin":
        d = 0.3
        out = mix(pulse(steps([note("B6"), note("E7"), note("B6"), note("E7"), note("B6"), note("E7")], d / 6), 0.125) * 0.3 * decay(d, d * 0.8),
                  whoosh(d, 14000, 8000, 0.4) * 0.5)
    elif shape == "spear":
        d = 0.24
        out = mix(whoosh(d, 10000, 3500, 0.25) * 0.8, blip(note("G5"), note("G4"), d, 0.25, d * 0.3) * 0.3, thump(note("D3"), note("D2"), 0.12) * 0.5)
    elif shape == "chain":
        d = 0.3
        links = [(burst(0.025, 12000, 5000, 0.01) * 0.8, i * 0.045 + (0.01 if i % 2 else 0)) for i in range(6)]
        out = mix(whoosh(d, 8000, 3000, 0.4) * 0.4, *links, blip(note("G2"), note("G3"), 0.2, 0.25, 0.1) * 0.3)
    elif shape == "boulder":
        d = 0.32
        out = mix(thump(note("D2"), note("D1"), d) * 1.0, whoosh(d, 3000, 700, 0.5) * 0.7, burst(0.1, 2500, 800) * 0.6)
    elif shape == "beam":
        d = 0.42
        out = mix(pulse(glide(note("A3"), note("A5"), d, 0.7), 0.5) * adsr(d, 0.02, 0.1, 0.6, 0.15) * 0.5,
                  pulse(glide(note("A3") * 1.005, note("A5") * 1.005, d, 0.7), 0.25) * adsr(d, 0.02, 0.1, 0.5, 0.15) * 0.4,
                  whoosh(d, 5000, 12000, 0.8) * 0.3)
    elif shape == "tornado":
        d = 0.45
        sweep = s.vibrato(glide(note("F3"), note("F4"), d), 9, 3.0)
        out = mix(pulse(sweep, 0.25) * adsr(d, 0.05, 0.1, 0.6, 0.1) * 0.4, whoosh(d, 5000, 2000, 0.5, 1.0) * s.gate(d, 28, 0.6) * 0.6)
    elif shape == "crescent":
        d = 0.3
        out = mix(whoosh(d, 12000, 3500, 0.35) * 0.9, pulse(glide(note("E6"), note("E4"), d, 0.8), 0.125) * decay(d, d * 0.4) * 0.5)
    elif shape == "ki":
        d = 0.36
        out = mix(pulse(glide(note("C3"), note("C5"), d * 0.7, 0.6), 0.5) * adsr(d, 0.01, 0.08, 0.7, 0.1) * 0.5,
                  triangle(glide(note("C2"), note("C3"), d)) * 0.6 * decay(d, d * 0.5), whoosh(d * 0.6, 4000, 9000, 0.5) * 0.4)
    elif shape == "roar":
        d = 0.5
        growl = pulse(s.vibrato(glide(note("D2"), note("A1"), d), 30, 3.0), 0.125) * adsr(d, 0.02, 0.1, 0.8, 0.2)
        out = mix(growl * 0.7, noise(glide(1500, 600, d)) * adsr(d, 0.02, 0.1, 0.7, 0.2) * 0.4, s.bitcrush(growl, 4) * 0.2)
    elif shape == "missile":
        d = 0.3
        out = mix(blip(note("E5"), note("E6"), 0.06, 0.25, 0.03) * 0.5, (whoosh(d, 4000, 9000, 0.6) * 0.5, 0.0),
                  s.lowpass(burst(d, 6000, 1500, d * 0.6), 2000) * 0.6)
    else:
        raise KeyError(shape)
    return s.finish(out, 0.8)


# The magic school a spell strike is built on (the others are blows, not spells).
STRIKE_SCHOOL = {"pillar": "holy", "rune": "arcane", "meteor": "fire", "lightning": "lightning", "flames": "fire", "thorns": "nature"}


def strike(shape):
    if shape == "pillar":
        d = 0.55
        out = mix(pulse(glide(note("C4"), note("C6"), d * 0.4, 0.7), 0.5) * adsr(d * 0.5, 0.01, 0.05, 0.7, 0.2) * 0.4, (thump(note("C3"), note("C1"), 0.4) * 0.9, 0.18), (burst(0.3, 8000, 1500, 0.15) * 0.7, 0.18),
                  (arp_up([note("C6"), note("G6"), note("C7")], 0.06, 0.5, 0.2) * 0.4, 0.2))
    elif shape == "rune":
        d = 0.5
        out = mix(arp_up([note("A4"), note("C5"), note("E5"), note("A5"), note("E5"), note("C6")], 0.06, 0.25, 0.1, 0.2) * 0.6, thump(note("A2"), note("A1"), 0.3) * 0.4, (s.bitcrush(burst(0.2, 5000, 1500), 5) * 0.4, 0.2))
    elif shape == "arrow_rain":
        d = 0.6
        pat = [(0.0, 8000), (0.07, 6500), (0.12, 7600), (0.2, 5200), (0.26, 8800), (0.33, 6000), (0.4, 7200), (0.47, 5800)]
        out = mix(whoosh(0.35, 12000, 4000, 0.3) * 0.4, *[(burst(0.03, r, r * 0.4, 0.012) * 0.7, 0.2 + t_) for t_, r in pat])
    elif shape == "meteor":
        d = 0.8
        out = mix(pulse(glide(note("A5"), note("A3"), 0.4, 0.6), 0.25) * decay(0.4, 0.3) * 0.4, whoosh(0.45, 3000, 11000, 0.95) * 0.5,
                  (thump(note("E2"), note("E1"), 0.45) * 1.0, 0.4), (burst(0.4, 9000, 700, 0.2) * 0.9, 0.4))
    elif shape == "lightning":
        d = 0.5
        zig = np.repeat(s._rng.uniform(200, 2400, 30), int(s.SR / 40))[:s.n_samples(0.4)]
        out = mix(burst(0.06, 16000, 8000, 0.025) * 1.0, (burst(0.35, 14000, 3000, 0.12) * 0.9, 0.04), pulse(zig, 0.125) * decay(0.4, 0.2) * 0.5, (thump(note("D2"), note("D1"), 0.4) * 0.7, 0.05))
    elif shape == "flames":
        d = 0.55
        out = mix(s.lowpass(burst(d, 8000, 700, d * 0.6), 1800) * 1.4, burst(d, 7000, 2000, d * 0.7) * s.random_gate(d, 80, 0.6) * 0.6, thump(note("D2"), note("D1"), 0.4) * 0.7)
    elif shape == "thorns":
        d = 0.45
        out = mix(*[(blip(note("A5"), note("A4"), 0.07, 0.125, 0.025) * 0.5, i * 0.05) for i in range(5)], s.bandpass(burst(d, 6000, 2500), 400, 2400) * 0.5, (thump(note("G2"), note("G1"), 0.2) * 0.4, 0.05))
    elif shape == "clap":
        d = 0.4
        out = mix(burst(0.06, 12000, 7000, 0.02) * 1.0, (burst(0.3, 6000, 900, 0.1) * 0.8, 0.02), thump(note("G2"), note("G1"), 0.3) * 0.8, (burst(0.04, 12000, 7000, 0.015) * 0.6, 0.07))
    else:
        raise KeyError(shape)
    school = STRIKE_SCHOOL.get(shape)
    if school:
        return weighty(school, out, d, 1.0, 0.9)
    return s.finish(out, 0.9)


def ground(shape):
    if shape == "roots":
        d = 0.5
        out = mix(*[(triangle(glide(160 + 25 * i, 90, 0.12)) * decay(0.12, 0.05) * 0.7, i * 0.07) for i in range(5)], s.bandpass(burst(d, 5000, 1500), 300, 2200) * 0.5)
    elif shape == "fissure":
        d = 0.6
        out = mix(s.bitcrush(thump(note("E2"), note("E1"), d) * 1.0, 5), s.lowpass(burst(d, 5000, 400, d * 0.6), 1200) * 1.2, (burst(0.1, 9000, 3000, 0.04) * 0.6, 0.0))
    elif shape == "stampede":
        d = 0.6
        beats = [(thump(note("C2"), note("C1"), 0.14) * 1.0, k * 0.11) for k in range(5)]
        out = mix(*beats, s.lowpass(burst(d, 4000, 600, d * 0.6), 1000) * 0.7)
    elif shape == "crawl_rune":
        d = 0.5
        out = mix(pulse(glide(note("E3"), note("E4"), d), 0.25) * adsr(d, 0.02, 0.1, 0.5, 0.2) * 0.35 * s.gate(d, 24, 0.6), s.bitcrush(burst(d, 3500, 1200), 5) * 0.4)
    else:
        raise KeyError(shape)
    return s.finish(out, 0.85)


def area(shape):
    if shape == "shockwave":
        d = 0.45
        out = mix(thump(note("E2"), note("E1"), d) * 1.0, burst(0.3, 9000, 800, 0.12) * 0.9, pulse(glide(note("E5"), note("E3"), 0.3), 0.25) * decay(0.3, 0.1) * 0.3)
    elif shape == "quake":
        d = 0.8
        out = mix(s.bitcrush(triangle(s.vibrato(const(note("C1") * 1.5, d), 14, 4.0)) * adsr(d, 0.02, 0.1, 0.9, 0.3), 5) * 1.0,
                  s.lowpass(burst(d, 5000, 300, d * 0.7), 900) * 1.2, burst(d, 4000, 1500) * s.random_gate(d, 40, 0.4) * 0.4)
    elif shape == "spin":
        d = 0.5
        out = mix(whoosh(d, 9000, 3000, 0.5, 1.0) * s.gate(d, 16, 0.75), pulse(s.vibrato(glide(note("A4"), note("A5"), d), 16, 5.0), 0.125) * adsr(d, 0.03, 0.1, 0.5, 0.2) * 0.25)
    elif shape == "nova":
        d = 0.55
        out = mix(pulse(glide(note("C4"), note("C6"), d * 0.5, 0.8), 0.5) * adsr(d * 0.55, 0.01, 0.05, 0.8, 0.2) * 0.4,
                  (burst(0.4, 12000, 1500, 0.16) * 0.8, 0.22), (thump(note("C3"), note("C1"), 0.4) * 0.8, 0.2),
                  arp_up([note("C6"), note("G6"), note("C7"), note("E7")], 0.05, 0.25, 0.15) * 0.35)
    elif shape == "vortex":
        d = 0.7
        out = mix(pulse(s.vibrato(glide(note("D4"), note("D2"), d), 8, 4.0), 0.25) * adsr(d, 0.05, 0.1, 0.7, 0.2) * 0.4, whoosh(d, 8000, 1500, 0.4) * s.gate(d, 20, 0.7) * 0.7)
    elif shape == "frost":
        d = 0.6
        out = mix(arp_up([note(n_) for n_ in ("E7", "B6", "G6", "E6", "B5", "G5", "E5")], 0.055, 0.125, 0.12) * 0.6, s.highpass(burst(d, 14000, 6000, 0.2), 2000) * 0.7, thump(note("E2"), note("E1"), 0.25) * 0.4)
    elif shape == "flames":
        d = 0.65
        out = mix(s.lowpass(burst(d, 8000, 800, d * 0.6), 1800) * 1.3, burst(d, 7000, 2000, d * 0.7) * s.random_gate(d, 80, 0.55) * 0.6, thump(note("D2"), note("D1"), 0.45) * 0.8)
    elif shape == "thorns":
        d = 0.5
        out = mix(*[(blip(note("D6") * (1 + 0.1 * (i % 3)), note("D5"), 0.06, 0.125, 0.02) * 0.45, i * 0.04) for i in range(8)], s.bandpass(burst(d, 6000, 2500), 400, 2400) * 0.5, thump(note("G2"), note("G1"), 0.25) * 0.5)
    elif shape == "bloom":
        d = 0.6
        out = mix(arp_up([note(n_) for n_ in ("G4", "B4", "D5", "G5", "B5", "D6")], 0.07, 0.5, 0.2) * 0.6, triangle(glide(note("G2"), note("G3"), d)) * adsr(d, 0.05, 0.1, 0.5, 0.3) * 0.5)
    elif shape == "holy_light":
        d = 0.8
        out = mix(arp_up([note(n_) for n_ in ("C5", "E5", "G5", "C6", "E6", "G6", "C7")], 0.07, 0.5, 0.3) * 0.7, arp_up([note(n_) * 1.006 for n_ in ("C5", "E5", "G5", "C6", "E6")], 0.07, 0.25, 0.3) * 0.4, thump(note("C3"), note("C2"), 0.5) * 0.5)
    elif shape == "rune_ring":
        d = 0.65
        out = mix(arp_up([note(n_) for n_ in ("A4", "E5", "A5", "C6", "E6", "A5", "E5", "A4")], 0.06, 0.25, 0.15, 0.2) * 0.6, s.bitcrush(burst(d * 0.6, 6000, 2000), 5) * 0.35, thump(note("A2"), note("A1"), 0.4) * 0.6)
    elif shape == "sky_bolts":
        d = 0.7
        out = mix(*[(lightning_crack(0.18) * 0.7, i * 0.14) for i in range(4)])
    elif shape == "meteor_shower":
        d = 1.0
        out = mix(*[(mini_meteor(), i * 0.2) for i in range(5)])
    elif shape == "sky_lightning":
        d = 0.8
        out = mix(lightning_crack(0.4), (lightning_crack(0.3) * 0.8, 0.2), (thump(note("D2"), note("D1"), 0.5) * 0.7, 0.03))
    elif shape == "clock":
        d = 0.8
        ticks = [(blip(note("C7"), note("C6"), 0.03, 0.5, 0.015) * 0.7, 0.1 * i) for i in range(8)]
        out = mix(*ticks, pulse(glide(note("C5"), note("C3"), d, 1.5), 0.25) * adsr(d, 0.05, 0.1, 0.5, 0.3) * 0.3, arp_up([note("C5"), note("G4"), note("E4"), note("C4")], 0.1, 0.5, 0.3) * 0.35)
    elif shape == "roar":
        d = 0.6
        growl = pulse(s.vibrato(glide(note("G2"), note("D2"), d), 28, 3.0), 0.125) * adsr(d, 0.03, 0.1, 0.8, 0.25)
        out = mix(growl * 0.7, noise(glide(1800, 500, d)) * adsr(d, 0.02, 0.1, 0.7, 0.25) * 0.45, thump(note("G2"), note("G1"), 0.3) * 0.5)
    elif shape == "sweep":
        d = 0.35
        out = mix(whoosh(d, 10000, 2500, 0.5) * 0.9, thump(note("A2"), note("A1"), 0.2) * 0.4, blip(note("A5"), note("A4"), d, 0.125, d * 0.3) * 0.25)
    elif shape == "chi":
        d = 0.5
        out = mix(pulse(glide(note("G3"), note("G5"), d * 0.5, 0.7), 0.5) * adsr(d * 0.5, 0.01, 0.05, 0.8, 0.15) * 0.4,
                  (thump(note("G2"), note("G1"), 0.35) * 0.9, 0.2), (arp_up([note("G5"), note("D6"), note("G6")], 0.05, 0.5, 0.15) * 0.4, 0.22), burst(0.3, 9000, 1500, 0.1) * 0.5)
    elif shape == "gale":
        d = 0.65
        out = mix(whoosh(d, 7000, 3500, 0.5, 1.0) * 0.9, noise(glide(2500, 1500, d)) * adsr(d, 0.1, 0.1, 0.5, 0.3) * 0.4, pulse(s.vibrato(glide(note("D4"), note("D5"), d), 5, 2.0), 0.25) * adsr(d, 0.1, 0.1, 0.5, 0.3) * 0.15)
    else:
        raise KeyError(shape)
    return s.finish(out, 0.9)


def lightning_crack(d):
    zig = np.repeat(s._rng.uniform(300, 2600, int(d * 40) + 2), int(s.SR / 40))[:s.n_samples(d)]
    return mix(burst(d * 0.2, 16000, 9000, 0.02) * 1.0, (burst(d, 14000, 3000, d * 0.35) * 0.85, 0.02), pulse(zig, 0.125) * decay(d, d * 0.4) * 0.5)


def mini_meteor():
    return mix(whoosh(0.22, 3000, 9000, 0.9) * 0.4, (thump(note("E2"), note("E1"), 0.22) * 0.9, 0.2), (burst(0.2, 9000, 900, 0.08) * 0.7, 0.2))


# --- Buffs, healing, movement -----------------------------------------

def buff(kind):
    if kind == "power":
        out = mix(arp_up([note(n_) for n_ in ("C4", "E4", "G4", "C5")], 0.06, 0.25, 0.1), triangle(glide(note("C2"), note("C3"), 0.3)) * adsr(0.3, 0.02, 0.1, 0.6, 0.15) * 0.8, thump(note("C3"), note("C2"), 0.2) * 0.4)
    elif kind == "haste":
        out = mix(arp_up([note(n_) for n_ in ("E4", "G4", "B4", "E5", "G5", "B5")], 0.04, 0.125, 0.08) * 0.7, whoosh(0.25, 4000, 11000, 0.8) * 0.4)
    elif kind == "ward":
        out = mix(arp_up([note(n_) for n_ in ("G4", "D5", "G5", "B5")], 0.07, 0.5, 0.2), triangle(const(note("G3"), 0.35)) * adsr(0.35, 0.03, 0.1, 0.6, 0.2) * 0.6)
    elif kind == "nature":
        out = mix(arp_up([note(n_) for n_ in ("D4", "F#4", "A4", "D5")], 0.07, 0.5, 0.18), s.bandpass(burst(0.3, 6000, 2000), 500, 2500) * 0.4, triangle(glide(note("D3"), note("D4"), 0.3)) * adsr(0.3, 0.03, 0.1, 0.6, 0.15) * 0.5)
    elif kind == "arcane":
        out = mix(arp_up([note(n_) for n_ in ("A4", "E5", "C#5", "A5", "E6")], 0.055, 0.25, 0.12, 0.4), pulse(glide(note("A2"), note("A4"), 0.3), 0.25) * adsr(0.3, 0.02, 0.1, 0.5, 0.15) * 0.3)
    else:
        raise KeyError(kind)
    return s.finish(out, 0.8)


def heal():
    out = mix(arp_up([note(n_) for n_ in ("C5", "E5", "G5", "C6", "E6")], 0.075, 0.5, 0.25), arp_up([note(n_) for n_ in ("G4", "C5", "E5")], 0.1, 0.25, 0.3) * 0.35)
    return s.finish(out, 0.8)


def dash(kind):
    if kind == "dash":
        out = mix(whoosh(0.2, 11000, 2500, 0.25) * 0.9, triangle(glide(note("E3"), note("E2"), 0.18)) * decay(0.18, 0.08) * 0.5)
    elif kind == "blink":
        out = mix(pulse(glide(note("A4"), note("A6"), 0.08, 0.6), 0.25) * decay(0.08, 0.04) * 0.4, (pulse(glide(note("A6"), note("A4"), 0.1, 0.6), 0.25) * decay(0.1, 0.05) * 0.4, 0.1), s.highpass(burst(0.2, 12000, 6000, 0.06), 2000) * 0.4)
    else:
        out = mix(whoosh(0.3, 4000, 1500, 0.35) * 0.7, triangle(glide(note("A2"), note("A3"), 0.12)) * decay(0.12, 0.06) * 0.6, (thump(note("A2"), note("A1"), 0.16) * 0.8, 0.28))
    return s.finish(out, 0.8)


def power_up(big):
    """The flash when a Super (or, bigger, the Ultimate) is called."""
    d = 0.55 if big else 0.4
    notes = ["A3", "E4", "A4", "C#5", "E5", "A5"] + (["C#6", "E6", "A6"] if big else [])
    run = steps([note(n_) for n_ in notes], d / len(notes))
    out = mix(pulse(run, 0.25) * adsr(d, 0.005, 0.05, 0.8, 0.12) * 0.5, pulse(run * 1.004, 0.5) * adsr(d, 0.005, 0.05, 0.7, 0.12) * 0.3,
              whoosh(d, 3000, 12000, 0.9) * 0.4, (thump(note("A2"), note("A1"), 0.3) * 0.8, d * 0.55))
    if big:
        out = mix(out, (burst(0.4, 12000, 900, 0.18) * 0.7, d * 0.55), (arp_up([note("A6"), note("E7"), note("A7")], 0.07, 0.25, 0.2) * 0.35, d * 0.6))
    return s.finish(out, 0.9)


# --- Defense -----------------------------------------------------------

def guard_raise():
    """Leather and steel shifting into a guard."""
    return dk.level(dk.mix(dk.crunch(0.05, 500, 2200, 0.015), (dk.resonator(240, 0.15, drop=0.99) * 0.05, 0.01, 1),
                           (dk.thud(0.06, 450) * 0.4, 0, 1)), -18.0)


def parry_ok(look):
    """Steel on steel, a ring that falls as it dies. The improved parry rings
    a second, colder blade; the magic parry thumps a dark ward; the holy one
    sings low under the clang."""
    clang = dk.mix(dk.resonator(392, 0.45) * 0.55, (dk.crunch(0.03, 2000, dk.TOP + 1500, 0.006), 0, 0.7),
                   (dk.body(110, 60, 0.18) * 0.6, 0, 1))
    if look == "flash":
        clang = dk.mix(clang, (dk.resonator(587.3 * 0.94, 0.45, drop=0.97) * 0.3, 0.0, 1))
    elif look == "bubble":
        whomp = dk.lp(dk.noise(0.3), 500) * np.sin(np.pi * dk.t(0.3) / 0.3) * 1.2
        clang = dk.mix(clang * 0.6, whomp, (dk.resonator(196, 0.4, ratios=(1.0, 1.5, 2.2), taus=(0.4, 0.3, 0.2), drop=0.95) * 0.3, 0, 1))
    elif look == "holy":
        clang = dk.mix(clang * 0.8, (np.asarray(s32.choir(146.8, 0.25, 0.6))[:dk.n(0.4)] * 0.35, 0.02, 1))
    return dk.level(dk.punch(dk.room(clang, dk.RT * 0.35, dk.WET)), -15.0)


def parry_perfect():
    """The Perfect parry: two blades ringing a dark interval, a deep body, a
    crunch and a rumble rolling out into the hall."""
    x = dk.mix(dk.resonator(392, 1.1) * 0.5, (dk.resonator(587.3 * 0.94, 1.1, drop=0.97) * 0.3, 0, 1),
               (dk.body(200, 80, 0.6, dk.DRIVE + 1, tau=0.25), 0, 1.0), (dk.crunch(0.04, 2000, dk.TOP + 2000, 0.008), 0, 0.8),
               (dk.rumble(0.8, 140), 0.02, 0.8))
    return dk.level(dk.punch(dk.room(x, dk.RT * 0.7, dk.WET * 1.3)), -12.0)


def deflect():
    """A parried shot sent back: a hard glancing clang that drops away."""
    x = dk.mix(dk.resonator(520, 0.35, drop=0.9) * 0.5, (dk.crunch(0.03, 1800, dk.TOP + 1000, 0.006), 0, 0.8),
               (dk.swish(0.18, 2500, 600, 0.3) * 0.6, 0.02, 1))
    return dk.level(dk.punch(x), -16.0)


def block_ok(holy=False):
    """A blow taken on a shield: a driven body, a crunch and wood or steel
    ringing low. A holy block sings under it."""
    x = dk.mix(dk.body(220, 110, 0.22), (dk.crunch(0.04, 900, 3500, 0.01), 0, 0.8),
               (dk.thud(0.12, 800), 0, 0.9), (dk.resonator(260, 0.3, drop=0.99) * 0.15, 0, 1))
    if holy:
        x = dk.mix(x, (np.asarray(s32.choir(130.8, 0.2, 0.6))[:dk.n(0.35)] * 0.4, 0.02, 1))
    return dk.level(dk.punch(x), -14.0 if holy else -14.5)


def dodge():
    """A body rolling: cloth and air, low."""
    return dk.level(dk.mix(dk.swish(0.22, 1600, 300, 0.35), (dk.thud(0.08, 400) * 0.2, 0.14, 1)), -16.0)


def evade():
    """A blow slipping past: a short low rush of air."""
    return dk.level(dk.swish(0.14, 2200, 500, 0.3), -18.0)


def swap():
    """Weapons changing hands: leather and two dull clicks of steel."""
    x = dk.mix(dk.crunch(0.04, 400, 2000, 0.012), (dk.resonator(300, 0.12, drop=0.99) * 0.08, 0.0, 1),
               (dk.resonator(250, 0.12, drop=0.99) * 0.08, 0.06, 1), (dk.crunch(0.03, 500, 2200, 0.008), 0.06, 0.8))
    return dk.level(x, -18.0)


# --- Status, KO --------------------------------------------------------

def status(kind):
    if kind == "burn":
        out = mix(burst(0.3, 7000, 1500, 0.15) * s.random_gate(0.3, 70, 0.6) * 0.8, blip(note("A3"), note("A4"), 0.2, 0.25, 0.1) * 0.35)
    elif kind == "poison":
        out = mix(pulse(s.vibrato(glide(note("D4"), note("D3"), 0.35), 14, 2.0), 0.25) * adsr(0.35, 0.02, 0.1, 0.5, 0.2) * 0.45, triangle(glide(note("D3"), note("D2"), 0.3)) * decay(0.3, 0.12) * 0.5)
    elif kind == "bleed":
        out = mix(blip(note("E5"), note("E4"), 0.12, 0.125, 0.05) * 0.5, (thump(note("A2"), note("A1"), 0.15) * 0.7, 0.07), s.lowpass(burst(0.2, 5000, 1000, 0.08), 1500) * 0.6)
    elif kind == "slow":
        out = mix(pulse(glide(note("E4"), note("E3"), 0.4, 0.8), 0.5) * adsr(0.4, 0.02, 0.1, 0.6, 0.2) * 0.4, triangle(glide(note("E3"), note("E2"), 0.4)) * 0.5 * decay(0.4, 0.2))
    elif kind == "root":
        out = mix(*[(triangle(glide(150 + 20 * i, 80, 0.1)) * decay(0.1, 0.04) * 0.7, i * 0.05) for i in range(4)], s.bandpass(burst(0.3, 5000, 1500), 300, 2000) * 0.4)
    elif kind == "stun":
        out = mix(*[(blip(note("B5"), note("B4"), 0.06, 0.25, 0.03) * 0.5, i * 0.07) for i in range(3)], thump(note("A2"), note("A1"), 0.15) * 0.5)
    else:
        out = mix(pulse(glide(note("C5"), note("C4"), 0.18), 0.25) * decay(0.18, 0.08) * 0.5, thump(note("C3"), note("C2"), 0.12) * 0.4)
    return s.finish(out, 0.7)


def dot_tick():
    """A wound's tick: a small, wet, low pulse."""
    return dk.level(dk.mix(dk.thud(0.06, 420), (dk.body(160, 110, 0.05, 1.5) * 0.4, 0, 1)), -21.0)


def stagger():
    """A guard or a stance broken: a heavy body that buckles, armor rattling."""
    x = dk.mix(dk.body(180, 70, 0.25), (dk.crunch(0.05, 900, dk.TOP, 0.015), 0, 0.7),
               (dk.resonator(220, 0.25, drop=0.95) * 0.08, 0.01, 1), (dk.thud(0.1, 500), 0.08, 0.5))
    return dk.level(dk.punch(x), -18.0)


def barrier_hit():
    """A blow on a magic Barrier: a dull glassy knock, deep and cold."""
    x = dk.mix(dk.resonator(330, 0.2, ratios=(1.0, 1.73, 2.41, 3.6), taus=(0.3, 0.2, 0.12, 0.08), drop=0.97) * 0.4,
               (dk.thud(0.08, 500), 0, 0.6), (dk.crunch(0.02, 1200, dk.TOP, 0.004), 0, 0.4))
    return dk.level(dk.punch(x), -18.5)


def barrier_break():
    """A Barrier shattering: a burst of glassy shards falling through a
    crunch, a driven body under it."""
    shards = [(dk.resonator(400 * (1 - 0.08 * i), 0.18, ratios=(1.0, 1.73, 2.41), taus=(0.2, 0.12, 0.08), drop=0.93) * 0.2, i * 0.03, 1) for i in range(5)]
    x = dk.mix(dk.body(200, 80, 0.3), (dk.crunch(0.25, 900, dk.TOP, 0.08), 0, 0.8), *shards)
    return dk.level(dk.punch(dk.room(x, dk.RT * 0.5, dk.WET * 0.7)), -15.5)


def armor_clang():
    """A blow turned by plate: a dull, short ring of steel."""
    x = dk.mix(dk.resonator(311, 0.35, drop=0.99) * 0.45, (dk.crunch(0.03, 1500, 4500, 0.008), 0, 0.6),
               (dk.thud(0.1, 600), 0, 0.6))
    return dk.level(dk.punch(x), -19.0)


def thorns_hit():
    """Thorns biting back: a few dry pricks over a low thud."""
    pricks = [(dk.crunch(0.02, 1200, dk.TOP, 0.004), i * 0.025, 0.7) for i in range(3)]
    return dk.level(dk.mix(dk.thud(0.1, 500), *pricks), -19.5)


def ko():
    """A fighter going down: a driven body, flesh, a rumble, a crunch and
    the body landing after."""
    x = dk.mix(dk.body(190, 70, 0.8, tau=0.3), (dk.thud(0.4, 400), 0, 1.0), (dk.rumble(0.9), 0.05, 0.9),
               (dk.crunch(0.06, 1000, 3500, 0.015), 0, 0.6), (dk.thud(0.25, 350), 0.32, 0.7), (dk.sub(55, 36, 0.7), 0, 0.4))
    return dk.level(dk.punch(dk.room(x, dk.RT * 0.8, dk.WET)), -12.5)


# --- UI ----------------------------------------------------------------

def ui(kind):
    if kind == "move":
        out = blip(note("E5"), note("E5"), 0.035, 0.25, 0.02) * 0.7
    elif kind == "select":
        out = seq(pulse(const(note("E5"), 0.045), 0.25) * decay(0.045, 0.03) * 0.8, pulse(const(note("B5"), 0.09), 0.25) * decay(0.09, 0.05) * 0.8)
    elif kind == "back":
        out = seq(pulse(const(note("B4"), 0.045), 0.25) * decay(0.045, 0.03) * 0.8, pulse(const(note("E4"), 0.09), 0.25) * decay(0.09, 0.05) * 0.8)
    elif kind == "error":
        out = seq(pulse(const(note("D3"), 0.07), 0.5) * adsr(0.07, 0.003, 0.02, 0.8, 0.02) * 0.7, pulse(const(note("C#3"), 0.1), 0.5) * adsr(0.1, 0.003, 0.02, 0.8, 0.04) * 0.7)
    elif kind == "start":
        out = seq(*[pulse(const(note(n_), 0.06), 0.5) * adsr(0.06, 0.003, 0.02, 0.8, 0.02) * 0.7 for n_ in ("A4", "C#5", "E5")], pulse(const(note("A5"), 0.22), 0.5) * decay(0.22, 0.12) * 0.7)
    elif kind == "tab":
        out = blip(note("A5"), note("D6"), 0.05, 0.125, 0.03) * 0.6
    else:
        raise KeyError(kind)
    return s.finish(out, 0.55)


# --- Jingles -----------------------------------------------------------

def _melody(notes, step, duty=0.25, tau=None, bass=None, gain=0.6):
    """notes: list of (name, beats). Plays them as a lead (decaying), with an
    optional triangle bass of (name, beats) alongside."""
    out = []
    t_ = 0.0
    for name, beats in notes:
        d = beats * step
        if name not in ("-", "r"):
            out.append((pulse(const(note(name), d * 1.05), duty) * decay(d * 1.05, tau or d * 0.9) * gain, t_))
        t_ += d
    if bass:
        t_ = 0.0
        for name, beats in bass:
            d = beats * step
            if name not in ("-", "r"):
                out.append((triangle(const(note(name), d * 1.02)) * adsr(d * 1.02, 0.004, 0.02, 0.9, 0.03) * 0.8, t_))
            t_ += d
    return mix(*out)


def jingle(kind):
    if kind == "fight":
        out = _melody([("E4", 1), ("E4", 1), ("B4", 2), ("A4", 1), ("B4", 1), ("E5", 4)], 0.08, 0.25, 0.2, bass=[("E2", 2), ("B2", 2), ("E2", 4)])
        out = mix(out, (thump(note("E2"), note("E1"), 0.3) * 0.8, 0.0))
    elif kind == "victory":
        out = _melody([("C5", 1), ("E5", 1), ("G5", 1), ("C6", 3), ("G5", 1), ("C6", 1), ("E6", 6)], 0.11, 0.5, 0.35,
                      bass=[("C3", 3), ("G3", 3), ("C3", 2), ("G2", 2), ("C3", 4)])
        out = mix(out, _melody([("E5", 1), ("G5", 1), ("C6", 1), ("E6", 3), ("C6", 1), ("E6", 1), ("G6", 6)], 0.11, 0.25, 0.35, gain=0.35))
    elif kind == "defeat":
        out = _melody([("E4", 3), ("D#4", 3), ("D4", 3), ("C#4", 8)], 0.14, 0.5, 0.5, bass=[("A2", 3), ("G2", 3), ("F#2", 3), ("E2", 8)])
        out = mix(out, thump(note("A1"), note("A1") * 0.7, 0.6) * 0.5)
    elif kind == "round_win":
        out = _melody([("G4", 1), ("B4", 1), ("D5", 1), ("G5", 4)], 0.09, 0.5, 0.25, bass=[("G2", 3), ("G2", 4)])
    elif kind == "hard_wave":
        out = _melody([("E3", 2), ("E3", 1), ("F3", 1), ("E3", 2), ("B2", 4)], 0.11, 0.5, 0.4, bass=[("E2", 6), ("E1", 4)])
        out = mix(out, (thump(note("E2"), note("E1"), 0.45) * 0.9, 0.0), (s.lowpass(burst(0.5, 3000, 300, 0.2), 900) * 0.5, 0.0))
    elif kind == "levelup":
        out = _melody([("C5", 1), ("G4", 1), ("C5", 1), ("E5", 1), ("G5", 1), ("C6", 1), ("E6", 1), ("G6", 4)], 0.07, 0.25, 0.2, bass=[("C3", 4), ("G3", 4), ("C3", 4)])
    else:
        raise KeyError(kind)
    return s.finish(out, 0.85)


# --- Voices: the cry of a fighter hurt by a heavy hit, and its death cry ---

RACES = ["human", "goblin", "skeleton", "orc", "troll", "demon", "dragonkin"]


def voice(race, kind):
    """What a race sounds like when a heavy hit lands (pain) and when it
    falls (death). Humans grunt low and breathy; goblins screech high with a
    fast wobble; skeletons have no voice, only a dry clatter of bones and a
    hollow moan. A bigger body (a Champion, an Elite) plays it lower."""
    if race == "skeleton":
        return _skeleton_voice(kind)
    if race in ("orc", "troll", "demon", "dragonkin"):
        return _beast_voice(race, kind)
    if race == "human" and kind == "pain":
        d = 0.26
        cry = pulse(glide(note("A4"), note("E4"), d, 0.6), 0.25) * adsr(d, 0.01, 0.06, 0.7, 0.1)
        out = mix(cry * 0.8, pulse(glide(note("A3"), note("E3"), d), 0.5) * adsr(d, 0.01, 0.06, 0.7, 0.1) * 0.5,
                  s.lowpass(burst(0.1, 6000, 2500, 0.05), 4000) * 0.8)
    elif race == "human":
        d = 0.8
        wail = s.vibrato(glide(note("G4"), note("C3"), d, 0.7), 6, 0.8)
        out = mix(pulse(wail, 0.25) * adsr(d, 0.02, 0.15, 0.7, 0.3) * 0.8, pulse(wail * 0.5, 0.5) * adsr(d, 0.02, 0.15, 0.7, 0.3) * 0.4,
                  s.lowpass(burst(0.25, 6000, 1200, 0.1), 4000) * 0.7)
    elif kind == "pain":
        d = 0.22
        screech = s.vibrato(glide(note("E5"), note("A4"), d, 0.5), 28, 1.6)
        out = mix(pulse(screech, 0.125) * adsr(d, 0.005, 0.05, 0.6, 0.08) * 0.6, pulse(screech * 1.5, 0.25) * adsr(d, 0.005, 0.05, 0.5, 0.08) * 0.25,
                  burst(0.06, 9000, 4000, 0.025) * 0.5)
    else:
        d = 0.6
        shriek = s.vibrato(glide(note("B5"), note("D3"), d, 0.6), 22, 2.0)
        out = mix(s.bitcrush(pulse(shriek, 0.125), 5) * adsr(d, 0.005, 0.1, 0.6, 0.2) * 0.6, pulse(shriek * 0.5, 0.5) * adsr(d, 0.005, 0.1, 0.5, 0.2) * 0.3,
                  burst(0.2, 9000, 1500, 0.08) * 0.6)
    out = s.finish(out, 0.95)
    if kind == "death":
        # The cry comes just after the blow, so the impact doesn't cover it.
        out = seq(s.silence(0.14), out)
    return out


def _beast_voice(race, kind):
    """The big races' cries: orcs bark low and rough, trolls rumble, demons growl with a
    rasping double voice, dragonkin hiss and roar."""
    pain = kind == "pain"
    if race == "orc":
        d = 0.3 if pain else 0.75
        a, b = ("A3", "E3") if pain else ("E4", "A2")
        roar = s.bitcrush(pulse(s.vibrato(glide(note(a), note(b), d, 0.6), 14, 0.8), 0.3), 5) * adsr(d, 0.01, 0.08, 0.7, 0.2)
        out = mix(roar * 0.8, burst(0.12 if pain else 0.3, 5000, 1400, 0.08) * 0.6)
    elif race == "troll":
        d = 0.4 if pain else 1.0
        a, b = ("D3", "A2") if pain else ("A3", "D2")
        rumble = s.vibrato(glide(note(a), note(b), d, 0.7), 7, 0.5)
        out = mix(triangle(rumble) * adsr(d, 0.03, 0.1, 0.8, 0.3) * 0.8, pulse(rumble * 0.5, 0.5) * adsr(d, 0.03, 0.1, 0.7, 0.3) * 0.5,
                  s.lowpass(burst(0.3, 3000, 600, 0.12), 1800) * 0.7)
    elif race == "demon":
        d = 0.28 if pain else 0.85
        a, b = ("B3", "F3") if pain else ("F4", "B2")
        growl = s.vibrato(glide(note(a), note(b), d, 0.6), 30, 1.2)
        out = mix(s.bitcrush(pulse(growl, 0.125), 4) * adsr(d, 0.01, 0.1, 0.7, 0.25) * 0.6,
                  pulse(growl * 1.5, 0.25) * adsr(d, 0.01, 0.1, 0.5, 0.25) * 0.3, burst(0.15, 8000, 2000, 0.06) * 0.5)
    else:
        d = 0.3 if pain else 0.9
        hiss = s.bandpass(s.white(d), 2500, 7000) * adsr(d, 0.02, 0.1, 0.6, 0.3) * (0.5 if pain else 0.6)
        low = pulse(glide(note("G3"), note("C2"), d, 0.6), 0.5) * adsr(d, 0.02, 0.15, 0.7, 0.3)
        out = mix(hiss, low * 0.6, s.lowpass(burst(0.2, 4000, 1500, 0.1), 2500) * 0.5)
    out = s.finish(out, 0.95)
    if kind == "death":
        out = seq(s.silence(0.14), out)
    return out


def _clatter(dur, rate, lo, hi, tau, level=1.0):
    """Bones knocking: bandpassed noise chopped into fast clicks that die away."""
    clicks = s.bandpass(s.white(dur), lo, hi) * s.random_gate(dur, rate, 0.55) * decay(dur, tau, 0.002)
    return clicks * level * 3.0


def _skeleton_voice(kind):
    if kind == "pain":
        d = 0.24
        moan = triangle(glide(note("D4"), note("A3"), d, 0.7)) * adsr(d, 0.01, 0.05, 0.6, 0.1)
        out = mix(_clatter(d, 60, 1800, 5500, 0.09, 0.8), moan * 0.35, burst(0.03, 9000, 5000, 0.012) * 0.5)
    else:
        d = 0.9
        moan = s.vibrato(glide(note("A3"), note("D2"), d, 0.7), 5, 0.4)
        out = mix(_clatter(d, 46, 1500, 5200, 0.45, 0.9), triangle(moan) * adsr(d, 0.02, 0.2, 0.6, 0.4) * 0.45,
                  (thump(note("D2"), note("D1"), 0.3) * 0.5, 0.45))
    out = s.finish(out, 0.9)
    if kind == "death":
        out = seq(s.silence(0.14), out)
    return out


def bones_rise():
    """A pile of bones pulling itself together: a rising rattle, then a
    hollow knock as it stands."""
    d = 0.7
    rattle = _clatter(d, 52, 1400, 5200, 0.6, 0.8) * s.ramp(d, 0.3, 1.0)
    out = mix(rattle, triangle(glide(note("D2"), note("A2"), d, 1.5)) * adsr(d, 0.1, 0.1, 0.6, 0.2) * 0.3,
              (thump(note("A2"), note("D2"), 0.15) * 0.7, 0.55))
    return s.finish(out, 0.85)


def bones_broken():
    """The bones smashed for good: a dry crack and a spray of knocks."""
    out = mix(burst(0.12, 12000, 2500, 0.05) * 0.8, thump(note("G2"), note("G1"), 0.18) * 0.7,
              (_clatter(0.35, 40, 1800, 6000, 0.14, 0.8), 0.04))
    return s.finish(out, 0.9)


# --- Gold ---------------------------------------------------------------

def gold_pickup():
    """The coin blip: two quick rising notes (a classic 8-bit coin)."""
    out = seq(pulse(const(note("B5"), 0.06), 0.5) * adsr(0.06, 0.002, 0.01, 0.9, 0.01),
              pulse(const(note("E6"), 0.22), 0.5) * decay(0.22, 0.09))
    return s.finish(out * 0.8, 0.6)


def gold_drop():
    """A burst of coins spilling out and bouncing on stone: a metallic
    clatter of fast high pings, spaced closer as they settle."""
    pings = []
    t_ = 0.0
    gap = 0.075
    freqs = [note("E7"), note("B6"), note("G#7"), note("E7"), note("B7"), note("G#6"), note("E7"), note("B6")]
    for i, f in enumerate(freqs):
        pings.append((pulse(glide(f, f * 0.97, 0.09), 0.25) * decay(0.09, 0.03) * (0.9 - 0.07 * i), t_))
        pings.append((burst(0.02, 14000, 9000, 0.006) * 0.35, t_))
        t_ += gap
        gap *= 0.82
    out = mix(thump(note("A2"), note("A1"), 0.1) * 0.5, *pings)
    return s.finish(out, 0.7)


def potion_pickup():
    """Picking up a potion: a cork pop, then two soft rising glugs."""
    glug1 = triangle(glide(note("E4"), note("A4"), 0.09, 0.7)) * decay(0.09, 0.05)
    glug2 = triangle(glide(note("A4"), note("E5"), 0.12, 0.7)) * decay(0.12, 0.07)
    pop = burst(0.03, 6000, 2500, 0.01) * 0.3
    out = mix(pop, (glug1 * 0.7, 0.03), (glug2 * 0.7, 0.13))
    return s.finish(out, 0.6)


# --- The Gemsmith -------------------------------------------------------






def gem_upgrade():
    """A upgrade level gained: a hammer tap on the anvil, then a bright rising
    run ending in a held, shimmering chord."""
    tap = mix(burst(0.03, 8000, 3000, 0.01) * 0.5, thump(note("D3"), note("D2"), 0.08) * 0.6)
    run = arp_up([note(n_) for n_ in ("D5", "A5", "D6", "F#6", "A6")], 0.06, 0.25, 0.14)
    chord = mix(*[pulse(const(note(n_), 0.4), 0.25) * decay(0.4, 0.18) * 0.28 for n_ in ("D6", "F#6", "A6")])
    return s.finish(mix(tap, (run * 0.7, 0.04), (chord, 0.3)), 0.8)


def gem_upgrade_fail():
    """A try that fails: a dull tap, then a short falling pair of notes."""
    tap = mix(burst(0.03, 5000, 1500, 0.01) * 0.5, thump(note("D3"), note("D2"), 0.08) * 0.6)
    fall = triangle(glide(note("A4"), note("D4"), 0.22, 0.8)) * adsr(0.22, 0.02, 0.08, 0.6, 0.1) * 0.6
    low = pulse(glide(note("F3"), note("D3"), 0.25), 0.5) * decay(0.25, 0.12) * 0.35
    return s.finish(mix(tap, (fall, 0.06), (low, 0.1)), 0.75)


def gem_destroyed():
    """A piece destroyed by a Jewel of Chaos: a heavy crack, a long crumble
    and a low dying tone."""
    crack = mix(burst(0.12, 12000, 1500, 0.05) * 0.9, thump(note("E2"), note("E1"), 0.22) * 0.9)
    rumble = triangle(glide(note("A2"), note("A1"), 0.5)) * decay(0.5, 0.22) * 0.6
    return s.finish(mix(crack, (_clatter(0.45, 55, 1200, 4500, 0.18, 0.7), 0.05), (rumble, 0.06)), 0.9)


# --- Dungeon gates and chests ------------------------------------------


def gate_open():
    """A portcullis hauled up: a low grinding rumble with chain links
    clattering, then a thud as it locks at the top."""
    rumble = triangle(glide(note("A1"), note("E2"), 0.7)) * adsr(0.7, 0.05, 0.2, 0.7, 0.2) * 0.7
    chains = _clatter(0.7, 38, 1500, 6000, 0.35, 0.5)
    thud = mix(thump(note("E2"), note("E1"), 0.15) * 0.9, burst(0.03, 6000, 2000, 0.01) * 0.4)
    return s.finish(mix(rumble, (chains, 0.02), (thud, 0.68)), 0.85)


def chest_open():
    """A chest broken open: a wooden crack, a rush of coins and a rising
    chime."""
    crack = mix(burst(0.08, 10000, 2500, 0.03) * 0.8, thump(note("F2"), note("F1"), 0.14) * 0.8)
    coins = [(pulse(glide(f, f * 0.97, 0.09), 0.25) * decay(0.09, 0.03) * 0.5, 0.1 + 0.06 * k)
             for k, f in enumerate((note("E7"), note("B6"), note("G#7"), note("B7")))]
    chime = arp_up([note(n_) for n_ in ("C6", "E6", "G6", "C7")], 0.08, 0.3, 0.25)
    return s.finish(mix(crack, *coins, (chime * 0.7, 0.32)), 0.85)



# --- The registry ------------------------------------------------------

def recipes():
    """name -> zero-argument function returning float samples."""
    r = {}
    for kind in SWING_KINDS:
        for t in TIERS:
            r["swing_%s_%s" % (kind, t)] = lambda k=kind, t=t: swing(k, t)
    for kind in ELEMENT_SWINGS:
        for t in TIERS:
            r["swing_%s_%s" % (kind, t)] = lambda k=kind, t=t: swing(k, t)
    for kind in TYPES:
        for t in TIERS:
            r["hit_%s_%s" % (kind, t)] = lambda k=kind, t=t: hit(k, t)
        r["cast_%s" % kind] = lambda k=kind: cast(k)
    r["hit_super"] = hit_super
    r["super_start"] = lambda: power_up(False)
    r["ultimate_start"] = lambda: power_up(True)
    for shape in PROJECTILE_SHAPES:
        r["shot_%s" % shape] = lambda sh=shape: shot(sh)
    for shape in STRIKE_SHAPES:
        r["strike_%s" % shape] = lambda sh=shape: strike(sh)
    for shape in GROUND_SHAPES:
        r["ground_%s" % shape] = lambda sh=shape: ground(sh)
    for shape in AREA_SHAPES:
        r["area_%s" % shape] = lambda sh=shape: area(sh)
    for kind in BUFFS:
        r["buff_%s" % kind] = lambda k=kind: buff(k)
    r["heal"] = heal
    for kind in ("dash", "blink", "leap"):
        r[kind] = lambda k=kind: dash(k)
    r["guard_raise"] = guard_raise
    for look in DEFENSE_LOOKS:
        r["parry_ok_%s" % look] = lambda lk=look: parry_ok(lk)
    r["block_ok"] = lambda: block_ok(False)
    r["block_holy"] = lambda: block_ok(True)
    r["dodge"] = dodge
    r["evade"] = evade
    r["parry_perfect"] = parry_perfect
    r["deflect"] = deflect
    r["swap"] = swap
    for kind in STATUSES:
        r["status_%s" % kind] = lambda k=kind: status(k)
    for race in RACES:
        for kind in ("pain", "death"):
            r["%s_%s" % (kind, race)] = lambda rc=race, k=kind: voice(rc, k)
    r["gold_pickup"] = gold_pickup
    r["gold_drop"] = gold_drop
    r["potion_pickup"] = potion_pickup
    r["gate_open"] = gate_open
    r["chest_open"] = chest_open
    for name, fn in (("upgrade", gem_upgrade), ("upgrade_fail", gem_upgrade_fail), ("destroyed", gem_destroyed)):
        r["gem_%s" % name] = fn
    r["dot_tick"] = dot_tick
    r["stagger"] = stagger
    r["ko"] = ko
    r["barrier_hit"] = barrier_hit
    r["barrier_break"] = barrier_break
    r["armor_clang"] = armor_clang
    r["thorns_hit"] = thorns_hit
    r["bones_rise"] = bones_rise
    r["bones_broken"] = bones_broken
    for kind in UI:
        r["ui_%s" % kind] = lambda k=kind: ui(k)
    for kind in JINGLES:
        r["jingle_%s" % kind] = lambda k=kind: sfx32.jingle(k)
    return r


def build(name, fn):
    """Render one sound, with its noise seeded by its name so every run gives
    the same bytes."""
    s._rng = np.random.default_rng(zlib.crc32(name.encode()))
    return s.to_int16(sfx32.polish(name, fn()))


def build_all():
    return {name: build(name, fn) for name, fn in recipes().items()}
