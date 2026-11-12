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
# Every sound is made of the dark blocks in dark.py (imported as dk) since
# 2026-11-07; the chip blocks (thump, burst, blip, arp_up, whoosh, flavor,
# weighty) are gone. New sounds use dk and the element layers below.


# --- Magic schools ------------------------------------------------------

MAGIC = ["arcane", "holy", "fire", "nature", "ice", "sacred", "lightning"]




# --- Impacts (dark, "Grit and dread", 2026-11-07) ----------------------
# Every hit is a driven body (the weight, in the band small speakers play), a
# crunch rolled off at dark.TOP and a flesh thud; the element adds a layer of
# its own on top, never a chime or a sparkle. Loudness by tier: HIT_DB.

HIT_SHAPE = {"l": (280, 0.16), "m": (240, 0.22), "h": (210, 0.34)}
HIT_DB = {"l": -16.0, "m": -14.5, "h": -13.0}


## Takes (2026-11-10, the pipeline review): the impacts heard most (steel and fists on flesh, a blow on a
## shield) are rendered several times, each a different blow: the body a little lower or higher, the crunch
## longer or shorter, the thud duller or harder, and noise of its own (the seed is the sound's name).
## The game plays a different take each time (SoundPlayer.play). Take 1 is the sound as it always was;
## take k is named `<sound>_<k>`. Each row: body pitch, crunch length, thud pitch, body gain.
TAKES = [(1.0, 1.0, 1.0, 1.0), (0.92, 1.25, 0.85, 1.06), (1.08, 0.8, 1.2, 0.94)]
## How many takes each tier of a physical hit gets (the heavy ones are long: two keep the bank small).
HIT_TAKES = {"l": 3, "m": 3, "h": 2}
PHYSICAL_HITS = ["blunt", "slash", "pierce"]
BLOCK_TAKES = 3
_take = TAKES[0]


def _hit_core(tier, body_gain=1.0, crunch_lo=1300, crunch_hi=None, crunch_tau=0.012, crunch_len=0.05, thud_hz=500):
    f0, d = HIT_SHAPE[tier]
    f0 *= _take[0]
    x = dk.mix(dk.body(f0, f0 * 0.42, d) * body_gain * _take[3],
               (dk.crunch(crunch_len * _take[1], crunch_lo, crunch_hi, crunch_tau * _take[1]), 0, 0.9),
               (dk.thud(d * 0.7, thud_hz * _take[2]), 0, 0.8))
    if tier == "h":
        x = dk.mix(x, (dk.rumble(0.5), 0.004, 0.38), (dk.sub(58, 40, 0.4), 0, 0.3))
    return x, d


def hit(kind, tier, take=1):
    global _take
    _take = TAKES[take - 1]
    try:
        return _hit(kind, tier)
    finally:
        _take = TAKES[0]


def _hit(kind, tier):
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
        x = dk.mix(x, (drone * 0.3, 0, 1), (dk.bp(dk.noise(sec), 600, 2400) * dk.env_dec(sec, sec * 0.2) * 0.4, 0, 1))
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


# --- Dark element layers (2026-11-07) -----------------------------------
# What each school of magic (and each kind of thrown thing) sounds like, from
# the dark blocks: fire roars and crackles, holy and sacred are low choirs
# (a minor second, a bare fifth) over a cold shimmer or a toll, arcane is a
# detuned drone with a hiss, nature is creaking wood and leaves, ice is glass
# and a cold wind, lightning crackles over a low buzz, ki is pressed air.

def _swell(d, at=0.5):
    tt = dk.t(d) / d
    return np.where(tt < at, (tt / at) ** 1.5, ((1 - tt) / (1 - at)) ** 1.2)


def _choir(roots, d, gain=0.6):
    sec = max(d, 0.2)
    out = np.zeros(dk.n(sec + 0.4))
    for f in roots:
        v = np.asarray(s32.choir(f, sec, gain))[:len(out)]
        out[:len(v)] += v
    return out


def element(kind, d):
    """A dark layer of `kind` lasting about `d` seconds, swelling and dying."""
    tt = dk.t(d)
    if kind == "fire":
        roar = dk.bp(dk.noise(d), 150, 1800) * _swell(d, 0.3) * 2.0
        crackle = dk.bp(dk.noise(d), 1200, dk.TOP) * (s._rng.random(dk.n(d)) > 0.93) * _swell(d, 0.4) * 1.8
        return roar + crackle
    if kind == "holy":
        return dk.mix(_choir((146.8, 155.6), d) * 0.5, (dk.resonator(1180, d, ratios=(1.0, 1.41, 2.13, 2.97), taus=(0.4, 0.3, 0.2, 0.1), drop=0.96) * 0.06, 0, 1))
    if kind == "sacred":
        return dk.mix(_choir((98.0, 146.8), d) * 0.5, (dk.resonator(196, d + 0.3, drop=0.99) * 0.2, 0, 1))
    if kind == "arcane":
        drone = sum(np.sin(2 * np.pi * f * tt + i) for i, f in enumerate((146.8, 155.6, 220.0 * 0.996)))
        drone = dk.lp(dk.sat(drone * 0.5, 2.0), 900) * _swell(d, 0.45)
        return drone * 0.7 + dk.bp(dk.noise(d), 600, 2400) * _swell(d, 0.6) * 0.5
    if kind == "nature":
        creaks = [(dk.resonator(150 + 30 * i, 0.12, ratios=(1.0, 2.3, 4.1), taus=(0.12, 0.08, 0.05), drop=0.88) * 0.4, i * d / 5, 1) for i in range(4)]
        leaves = dk.bp(dk.noise(d), 300, 1400) * (0.5 + 0.5 * np.sin(2 * np.pi * 19 * tt)) * _swell(d) * 0.8
        return dk.mix(leaves, *creaks)
    if kind == "ice":
        glass = [(dk.resonator(700 - 60 * i, 0.25, ratios=(1.0, 2.31, 3.89, 5.71), taus=(0.25, 0.18, 0.12, 0.08), drop=0.99) * 0.12, i * d / 5, 1) for i in range(4)]
        wind = dk.lp(dk.hp(dk.noise(d), 900), 2600) * _swell(d) * 0.6
        return dk.mix(wind, *glass)
    if kind == "lightning":
        zap = dk.lp(dk.bp(dk.noise(d), 500, 2400) * (s._rng.random(dk.n(d)) > 0.9), 2000) * _swell(d, 0.2) * 1.2
        buzz = dk.lp(np.sign(np.sin(2 * np.pi * 147 * tt)), 900) * _swell(d, 0.3) * 0.4
        return zap + buzz
    if kind == "ki":
        return dk.lp(dk.noise(d), 450) * _swell(d, 0.3) * 1.4 + dk.body(130, 90, d, 1.5, tau=d * 0.5) * 0.3
    # Thrown steel and stone: air.
    return dk.swish(d, 1800, 400, 0.4)


# --- Projectile launches ----------------------------------------------

def cast(kind):
    """A projectile leaving: a push of air and the school's dark layer."""
    d = 0.4 if kind in MAGIC else 0.3
    x = dk.mix(dk.swish(d * 0.7, 1600, 350, 0.3) * 0.6, (element(kind, d), 0.02, 0.9),
               (dk.body(150, 90, 0.12, 1.5, tau=0.04) * 0.3, 0, 1))
    if kind in MAGIC:
        x = dk.room(x, dk.RT * 0.4, dk.WET * 0.6)
    return dk.level(x, -14.0)


def shot(shape):
    if shape == "arrow":
        twang = dk.mix(dk.body(180, 120, 0.1, 2.0, tau=0.03) * 0.6, (dk.crunch(0.02, 600, 2200, 0.004), 0, 0.7))
        x = dk.mix(twang, (dk.swish(0.2, 2400, 700, 0.2) * 0.6, 0.01, 1))
    elif shape == "throw":
        x = dk.swish(0.2, 2600, 600, 0.3)
    elif shape == "axe":
        x = dk.swish(0.32, 1800, 400, 0.5) * (0.55 + 0.45 * np.sin(2 * np.pi * 18 * dk.t(0.32)))
    elif shape == "spin":
        x = dk.mix(dk.swish(0.32, 2200, 600, 0.4) * (0.55 + 0.45 * np.sin(2 * np.pi * 24 * dk.t(0.32))),
                   (dk.resonator(620, 0.3, drop=0.97) * 0.04, 0, 1))
    elif shape == "spear":
        x = dk.mix(dk.swish(0.26, 2000, 450, 0.25), (dk.thud(0.08, 500) * 0.5, 0, 1))
    elif shape == "chain":
        links = [(dk.resonator(560 + 40 * (i % 3), 0.06, drop=0.99) * 0.15, i * 0.045 + (0.01 if i % 2 else 0), 1) for i in range(6)]
        x = dk.mix(dk.swish(0.32, 1600, 400, 0.4) * 0.6, *links)
    elif shape == "boulder":
        x = dk.mix(dk.body(140, 60, 0.35, tau=0.15), (dk.rumble(0.4), 0, 0.8), (dk.swish(0.35, 900, 200, 0.5) * 0.7, 0, 1))
    elif shape == "beam":
        d = 0.45
        x = dk.mix(element("arcane", d), (dk.bp(dk.noise(d), 300, 1500) * _swell(d, 0.2) * 0.6, 0, 1))
    elif shape == "tornado":
        d = 0.5
        x = dk.swish(d, 1400, 300, 0.5, q=0.3) * (0.6 + 0.4 * np.sin(2 * np.pi * 9 * dk.t(d)))
    elif shape == "crescent":
        x = dk.mix(dk.swish(0.32, 2600, 500, 0.35), (dk.resonator(700, 0.3, drop=0.95) * 0.05, 0, 1))
    elif shape == "ki":
        x = element("ki", 0.38)
    elif shape == "roar":
        x = dk.mix(dk.throat(85, 60, 0.55, ((450, 900), (380, 760)), rasp=0.55, drive=3.0), (dk.rumble(0.5) * 0.4, 0, 1))
        x = dk.lp(x, 2000)
    elif shape == "missile":
        x = dk.mix(element("arcane", 0.32) * 0.7, (dk.swish(0.32, 1800, 400, 0.4) * 0.6, 0, 1))
    else:
        raise KeyError(shape)
    return dk.level(x, -13.0)


# The magic school a spell strike is built on (the others are blows, not spells).
STRIKE_SCHOOL = {"pillar": "holy", "rune": "arcane", "meteor": "fire", "lightning": "lightning", "flames": "fire", "thorns": "nature"}


def _impact(scale=1.0, at=0.0):
    """A big blow landing on the ground: body, crunch, rumble."""
    return [(dk.body(200 * scale, 70 * scale, 0.45, tau=0.18), at, 1.0), (dk.crunch(0.06, 900, dk.TOP, 0.02), at, 0.7),
            (dk.rumble(0.7), at, 0.7), (dk.thud(0.2, 420), at, 0.6)]


def strike(shape):
    if shape == "pillar":
        x = dk.mix(*_impact(), (element("holy", 0.5), 0.02, 1))
    elif shape == "rune":
        x = dk.mix(*_impact(0.9), (element("arcane", 0.5), 0.02, 1))
    elif shape == "arrow_rain":
        pat = [0.0, 0.07, 0.12, 0.2, 0.26, 0.33, 0.4, 0.47]
        x = dk.mix(*[(dk.mix(dk.crunch(0.03, 700, 2600, 0.008), (dk.thud(0.06, 500) * 0.6, 0, 1)), p_, 1.0 - 0.06 * i) for i, p_ in enumerate(pat)],
                   (dk.swish(0.35, 2000, 500, 0.3) * 0.4, 0, 1))
    elif shape == "meteor":
        x = dk.mix(*_impact(0.8), (element("fire", 0.5) * 0.6, 0.02, 1))
    elif shape == "lightning":
        x = dk.mix(*_impact(1.0), (dk.crunch(0.08, 900, dk.TOP + 1000, 0.03), 0, 1), (element("lightning", 0.4) * 0.6, 0.02, 1))
    elif shape == "flames":
        x = dk.mix(*_impact(0.9), (element("fire", 0.6), 0.01, 1))
    elif shape == "thorns":
        x = dk.mix(dk.crunch(0.04, 500, 2200, 0.01), (dk.body(170, 90, 0.15, tau=0.05) * 0.6, 0, 1), (element("nature", 0.45), 0.01, 1), (dk.rumble(0.4) * 0.5, 0, 1))
    elif shape == "clap":
        x = dk.mix(dk.crunch(0.06, 800, dk.TOP, 0.02), (dk.crunch(0.05, 800, dk.TOP, 0.015), 0.07, 0.6), *_impact(1.1))
    else:
        raise KeyError(shape)
    return dk.level(dk.punch(dk.room(x, dk.RT * 0.6, dk.WET * 0.8)), -13.5)


def ground(shape):
    if shape == "roots":
        x = dk.mix(element("nature", 0.5), (dk.rumble(0.5, 220) * 0.6, 0, 1))
    elif shape == "fissure":
        x = dk.mix(dk.bp(dk.noise(0.6), 120, 600) * dk.env_dec(0.6, 0.3, 0.01) * 2.0, *_impact(0.9), (dk.crunch(0.3, 500, 2000, 0.12), 0.05, 0.6))
    elif shape == "stampede":
        x = dk.mix(*[(dk.mix(dk.body(160, 70, 0.14, tau=0.05), (dk.thud(0.1, 400), 0, 0.8)), k * 0.11, 1) for k in range(5)],
                   (dk.rumble(0.65) * 0.7, 0, 1))
    elif shape == "crawl_rune":
        x = dk.mix(element("arcane", 0.5) * (0.6 + 0.4 * np.sin(2 * np.pi * 12 * dk.t(0.5))), (dk.rumble(0.5) * 0.5, 0, 1))
    else:
        raise KeyError(shape)
    return dk.level(x, -14.0)


AREA_DB = {"thorns": -16.0, "frost": -14.0}


def area(shape):
    if shape == "shockwave":
        x = dk.mix(*_impact(1.0), (dk.swish(0.4, 1400, 250, 0.2) * 0.8, 0, 1))
    elif shape == "quake":
        x = dk.mix(dk.body(160, 60, 1.1, tau=0.5), (dk.rumble(1.2, 300), 0, 1.0),
                   *[(dk.thud(0.12, 400) * 0.6, 0.1 + 0.13 * i, 1) for i in range(6)], (dk.crunch(0.08, 900, 3000, 0.02), 0, 0.7))
    elif shape == "spin":
        x = dk.swish(0.5, 1800, 400, 0.5) * (0.55 + 0.45 * np.sin(2 * np.pi * 14 * dk.t(0.5)))
    elif shape == "nova":
        x = dk.mix(element("arcane", 0.3) * 0.6, *_impact(1.0, 0.2), (dk.swish(0.4, 1200, 250, 0.2) * 0.7, 0.2, 1))
    elif shape == "vortex":
        d = 0.75
        x = dk.mix(dk.swish(d, 1500, 250, 0.5, q=0.3) * (0.6 + 0.4 * np.sin(2 * np.pi * 7 * dk.t(d))), (element("arcane", d) * 0.4, 0, 1))
    elif shape == "frost":
        x = dk.mix(element("ice", 0.6), (dk.crunch(0.1, 900, dk.TOP, 0.03), 0, 0.6), (dk.body(180, 90, 0.2, tau=0.06) * 0.5, 0, 1))
    elif shape == "flames":
        x = dk.mix(element("fire", 0.7), (dk.body(170, 70, 0.4, tau=0.15) * 0.6, 0, 1))
    elif shape == "thorns":
        x = dk.mix(element("nature", 0.5), *[(dk.crunch(0.02, 900, 2600, 0.005), 0.04 * i, 0.5) for i in range(8)])
    elif shape == "bloom":
        x = dk.mix(element("nature", 0.6) * 0.6, (_choir((130.8, 196.0), 0.5) * 0.4, 0.05, 1))
    elif shape == "holy_light":
        x = dk.mix(_choir((146.8, 174.6, 220.0), 0.7) * 0.5, (element("holy", 0.7) * 0.5, 0, 1), (dk.body(190, 110, 0.4, tau=0.15) * 0.9, 0, 1))
    elif shape == "rune_ring":
        x = dk.mix(element("arcane", 0.6), (dk.resonator(220, 0.6, drop=0.98) * 0.12, 0, 1), (dk.body(160, 80, 0.3, tau=0.1) * 0.5, 0, 1))
    elif shape == "sky_bolts":
        x = dk.mix(*[(lightning_crack(0.2), i * 0.14, 0.8) for i in range(4)])
    elif shape == "meteor_shower":
        x = dk.mix(*[(mini_meteor(), i * 0.2, 1) for i in range(5)])
    elif shape == "sky_lightning":
        x = dk.mix(lightning_crack(0.4), (lightning_crack(0.3), 0.2, 0.8), *_impact(1.0, 0.03))
    elif shape == "clock":
        ticks = [(dk.resonator(200, 0.1, ratios=(1.0, 2.76, 5.4), taus=(0.2, 0.1, 0.05), drop=0.995) * 0.3, 0.1 * i, 1) for i in range(8)]
        x = dk.mix(*ticks, (element("arcane", 0.85) * 0.5, 0, 1))
    elif shape == "roar":
        x = dk.lp(dk.mix(dk.throat(95, 65, 0.65, ((450, 900), (380, 760)), rasp=0.55, drive=3.0), (dk.rumble(0.6) * 0.5, 0, 1)), 2000)
    elif shape == "sweep":
        x = dk.mix(dk.swish(0.38, 1800, 350, 0.5), (dk.body(140, 80, 0.2, tau=0.08) * 0.4, 0.05, 1))
    elif shape == "chi":
        x = dk.mix(element("ki", 0.4), *_impact(1.0, 0.18))
    elif shape == "gale":
        d = 0.7
        x = dk.swish(d, 1400, 400, 0.5, q=0.3) * (0.7 + 0.3 * np.sin(2 * np.pi * 5 * dk.t(d)))
    else:
        raise KeyError(shape)
    return dk.level(dk.room(x, dk.RT * 0.5, dk.WET * 0.7), AREA_DB.get(shape, -13.0))


def lightning_crack(d):
    """A bolt: a hard crack, crackling zaps and a body under them."""
    return dk.mix(dk.crunch(0.05, 900, dk.TOP + 1000, 0.015), (element("lightning", d), 0.01, 1),
                  (dk.body(190, 80, d * 0.6, tau=d * 0.25) * 0.6, 0, 1))


def mini_meteor():
    return dk.mix(dk.swish(0.22, 400, 1500, 0.9) * 0.5, (dk.body(180, 70, 0.25, tau=0.09), 0.2, 1),
                  (dk.crunch(0.05, 800, dk.TOP, 0.015), 0.2, 0.6), (dk.rumble(0.3) * 0.5, 0.2, 1))


# --- Buffs, healing, movement -----------------------------------------

def buff(kind):
    """A buff taken: a low swell of its kind, no arpeggios."""
    if kind == "power":
        x = dk.mix(np.asarray(s32.horn(73.4, 0.35, 0.9))[:dk.n(0.6)] * 0.6, (dk.body(140, 90, 0.3, 2.0, tau=0.12) * 0.4, 0, 1))
    elif kind == "haste":
        x = dk.mix(dk.swish(0.4, 600, 1600, 0.7, q=0.2) * 0.7, (element("ki", 0.3) * 0.4, 0, 1))
    elif kind == "ward":
        x = dk.mix(_choir((98.0, 146.8), 0.45) * 0.5, (dk.resonator(196, 0.5, drop=0.995) * 0.12, 0, 1))
    elif kind == "nature":
        x = dk.mix(element("nature", 0.45) * 0.7, (_choir((110.0, 164.8), 0.35) * 0.3, 0, 1))
    elif kind == "arcane":
        x = element("arcane", 0.5)
    else:
        raise KeyError(kind)
    return dk.level(dk.room(x, dk.RT * 0.4, dk.WET * 0.6), -14.0)


def heal():
    """Healing: a warm low choir (D minor to F, a modal lift, not a major
    arpeggio) and a soft shimmer."""
    x = dk.mix(_choir((146.8, 174.6, 220.0), 0.3) * 0.5, (_choir((174.6, 220.0, 261.6), 0.35) * 0.5, 0.2, 1),
               (dk.resonator(880, 0.6, ratios=(1.0, 1.5, 2.0), taus=(0.4, 0.3, 0.2), drop=1.0) * 0.03, 0.15, 1))
    return dk.level(dk.room(x, dk.RT * 0.4, dk.WET * 0.6), -13.0)


def dash(kind):
    if kind == "dash":
        x = dk.mix(dk.swish(0.22, 1800, 400, 0.25), (dk.thud(0.08, 450) * 0.3, 0, 1))
        db = -13.0
    elif kind == "blink":
        hiss = dk.bp(dk.noise(0.25), 500, 2200) * _swell(0.25, 0.8) * 0.8
        x = dk.mix(hiss, (element("arcane", 0.15) * 0.4, 0.15, 1), (dk.body(160, 100, 0.08, 1.5, tau=0.03) * 0.4, 0.22, 1))
        db = -16.0
    else:
        x = dk.mix(dk.swish(0.32, 1400, 350, 0.35), (dk.body(170, 70, 0.2, tau=0.07), 0.28, 1), (dk.thud(0.12, 420) * 0.8, 0.28, 1))
        db = -12.0
    return dk.level(x, db)


def windup(length):
    """A telegraphed blow winding up (a boss's slow, heavy move): air drawn
    in, a low drone and creaking weight thickening to the moment it lands.
    It rises in tension, not in pitch: the drone holds and grows."""
    d = {"s": 0.3, "m": 0.6, "l": 1.0}[length]
    tt = dk.t(d)
    build = (tt / d) ** 1.6
    drawn = dk.swish(d, 300, 1100, 0.92, q=0.2) * 0.8
    drone = sum(np.sin(2 * np.pi * f * tt + i) for i, f in enumerate((146.8, 155.6, 220.0)))
    drone = dk.lp(dk.sat(drone * 0.4 * (0.3 + build), 2.5), 900) * build
    creak = dk.mix(*[(dk.resonator(150 + 15 * i, 0.12, ratios=(1.0, 2.3, 4.1), taus=(0.12, 0.08, 0.05), drop=0.95) * 0.12 * (0.4 + i / 4), d * (0.2 + 0.18 * i), 1) for i in range(4)])
    x = drawn + drone * 0.8
    x[:min(len(x), len(creak))] += creak[:len(x)]
    # It stops dead as the blow lands (the hit is its own sound).
    x[-dk.n(0.02):] *= np.linspace(1, 0, dk.n(0.02))
    return dk.level(x, -14.0)


def power_up(big):
    """A Super (bigger: a 3-bar one) called: a dark choir and drone swelling
    out of the ground, then a driven blow."""
    d = 0.6 if big else 0.42
    x = dk.mix(_choir((73.4, 110.0, 155.6) if big else (73.4, 110.0), d) * 0.45, (element("arcane", d) * 0.4, 0, 1),
               (dk.swish(d, 300, 1200, 0.9, q=0.2) * 0.6, 0, 1), *_impact(0.9, d * 0.8))
    if big:
        x = dk.mix(x, (dk.rumble(0.9) * 0.6, d * 0.8, 1))
    return dk.level(dk.room(x, dk.RT * 0.6, dk.WET), -13.0)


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
    """The Perfect parry: two blades struck on a dark interval and choked at once (no long
    ring: Ricardo, 2026-11-11, "too much like a bell"), a deep body, a crunch and a rumble."""
    x = dk.mix(dk.resonator(392, 0.5, taus=(0.16, 0.12, 0.09, 0.06, 0.04)) * 0.5,
               (dk.resonator(587.3 * 0.94, 0.5, taus=(0.14, 0.1, 0.08, 0.05, 0.03), drop=0.97) * 0.3, 0, 1),
               (dk.body(200, 80, 0.6, dk.DRIVE + 1, tau=0.25), 0, 1.0), (dk.crunch(0.04, 2000, dk.TOP + 2000, 0.008), 0, 0.8),
               (dk.rumble(0.8, 140), 0.02, 0.8))
    return dk.level(dk.punch(dk.room(x, dk.RT * 0.7, dk.WET * 1.3)), -12.0)


## The tuned ring of a Perfect parry (2026-11-11): a blade singing one true note. The game plays it with
## the Perfect parry, bent to a note of the scale of the music playing, a step higher with each Perfect
## parry of a streak (SoundPlayer.tuned). Two takes an octave apart, so no note is bent more than a
## tritone from its take. PARRY_TONE_MIDI is the low take's note (SoundPlayer.TONE_MIDI must match).
PARRY_TONE_MIDI = 57


def parry_tone(octave=0):
    """An energetic burst, not a bell (Ricardo, 2026-11-11: "too much like a bell ... more energetic"):
    a crack, a bright driven tone that whips up into its note in 30 ms and is gone in a quarter second,
    a rising rush of air and a short punch under it. Still one true note, so it sits in the key."""
    f = 440.0 * 2 ** ((PARRY_TONE_MIDI - 69) / 12.0) * 2 ** octave
    sec = 0.3
    ph = dk.glide_phase(f * 0.5, f, 0.03, 1.0)
    ph = np.concatenate([ph, ph[-1] + 2 * np.pi * f * (np.arange(dk.n(sec - 0.03)) + 1) / s.SR])[:dk.n(sec)]
    tone = sum(np.sin(ph * k) / k ** 0.6 for k in range(1, 21) if f * k < 9000)
    tone = dk.sat(tone * dk.env_dec(sec, 0.07, 0.002), 2.5)
    twin = np.sin(ph * 2 * 1.006) * dk.env_dec(sec, 0.11, 0.004)
    rush = dk.hp(dk.swish(0.16, 1200, 7000, 0.7), 900)
    x = dk.mix(tone * 0.6, (twin * 0.25, 0, 1), (rush * 0.8, 0, 1),
               (dk.crunch(0.02, 2500, dk.TOP + 3000, 0.005), 0, 0.7), (dk.body(260, 120, 0.09), 0, 0.5))
    return dk.level(dk.punch(dk.room(x, dk.RT * 0.25, dk.WET * 0.5)), -14.0)


def deflect():
    """A parried shot sent back: a hard glancing clang that drops away."""
    x = dk.mix(dk.resonator(520, 0.35, drop=0.9) * 0.5, (dk.crunch(0.03, 1800, dk.TOP + 1000, 0.006), 0, 0.8),
               (dk.swish(0.18, 2500, 600, 0.3) * 0.6, 0.02, 1))
    return dk.level(dk.punch(x), -16.0)


def block_ok(holy=False, take=1):
    """A blow taken on a shield: a driven body, a crunch and wood or steel
    ringing low. A holy block sings under it."""
    v = TAKES[take - 1]
    x = dk.mix(dk.body(220 * v[0], 110 * v[0], 0.22) * v[3], (dk.crunch(0.04 * v[1], 900, 3500, 0.01 * v[1]), 0, 0.8),
               (dk.thud(0.12, 800 * v[2]), 0, 0.9), (dk.resonator(260 * v[0], 0.3, drop=0.99) * 0.15, 0, 1))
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
    """A status taking hold, each from the dark blocks: burning catches,
    poison bubbles and sinks, a wound opens wet, slow drags down with cold,
    roots creak shut, a stun rings dull in the skull."""
    if kind == "burn":
        x, db = dk.mix(element("fire", 0.32), (dk.body(160, 100, 0.1, 1.5, tau=0.04) * 0.4, 0, 1)), -15.0
    elif kind == "poison":
        d = 0.38
        bubbles = dk.bp(dk.noise(d), 200, 900) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 11 * dk.t(d)))) * _swell(d, 0.3)
        x, db = dk.mix(bubbles, (dk.body(150, 70, d, 1.5, tau=0.15) * 0.4, 0, 1)), -16.0
    elif kind == "bleed":
        x, db = dk.mix(dk.crunch(0.04, 600, 2200, 0.01), (dk.thud(0.14, 450), 0.02, 1), (dk.bp(dk.noise(0.2), 250, 900) * dk.env_dec(0.2, 0.06) * 0.8, 0.05, 1)), -16.0
    elif kind == "slow":
        x, db = dk.mix(dk.body(150, 60, 0.4, 1.5, tau=0.2) * 0.7, (element("ice", 0.4) * 0.5, 0, 1)), -14.0
    elif kind == "root":
        x, db = dk.mix(element("nature", 0.32), (dk.thud(0.1, 400) * 0.5, 0, 1)), -15.0
    elif kind == "stun":
        ring = dk.resonator(240, 0.4, ratios=(1.0, 1.06, 2.76), taus=(0.4, 0.4, 0.15), drop=0.99) * 0.3
        x, db = dk.mix(dk.body(170, 90, 0.12, tau=0.04), (ring, 0, 1), (dk.thud(0.08, 400) * 0.5, 0.12, 1)), -16.0
    else:
        x, db = dk.mix(dk.body(160, 90, 0.15, 1.5, tau=0.05), (dk.thud(0.1, 450) * 0.5, 0, 1)), -17.0
    return dk.level(dk.punch(x), db)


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
    """The menus: wood and stone, felt more than heard. Moves are a soft
    knock, select a firmer one, back a lower one, error two dull clashing
    knocks, start a deep toll, a tab a page turning."""
    if kind == "move":
        x, db = dk.mix(dk.body(300, 240, 0.04, 1.3, tau=0.012) * 0.7, (dk.crunch(0.015, 900, 2500, 0.003), 0, 0.25)), -19.0
    elif kind == "select":
        x, db = dk.mix(dk.body(240, 180, 0.07, 1.4, tau=0.02) * 0.8, (dk.crunch(0.02, 1200, 3500, 0.004), 0, 0.35)), -16.0
    elif kind == "back":
        x, db = dk.mix(dk.body(200, 140, 0.07, 1.4, tau=0.02) * 0.8, (dk.crunch(0.02, 900, 2800, 0.004), 0, 0.3)), -17.0
    elif kind == "error":
        knock = lambda f: dk.mix(dk.body(f, f * 0.8, 0.08, 1.6, tau=0.025), (dk.resonator(f * 1.5, 0.12, ratios=(1.0, 1.06), taus=(0.12, 0.12), drop=0.99) * 0.2, 0, 1))
        x, db = dk.mix(knock(150), (knock(141), 0.09, 1)), -14.0
    elif kind == "start":
        x, db = dk.room(dk.mix(dk.resonator(110, 0.9, drop=0.995) * 0.5, (dk.body(150, 80, 0.3, tau=0.1) * 0.8, 0, 1)), dk.RT * 0.5, dk.WET), -13.0
    elif kind == "tab":
        x, db = dk.swish(0.07, 2200, 700, 0.3), -21.0
    else:
        raise KeyError(kind)
    return dk.level(x, db)


# --- Jingles -----------------------------------------------------------



# --- Voices: the cry of a fighter hurt by a heavy hit, and its death cry ---

RACES = ["human", "goblin", "skeleton", "orc", "troll", "demon", "dragonkin"]


# Cries (dark, 2026-11-07): throats, not pulse waves. Each race is a buzzing
# source through two moving formants (dark.throat): (start Hz, end Hz, length,
# (vowel from, vowel to), rasp, drive, loudness dB). Pitch always falls.
VOICES = {
    ("human", "pain"): (130, 95, 0.32, ((520, 1100), (700, 1150)), 0.25, 1.8, -12.0),
    ("human", "death"): (150, 70, 0.85, ((700, 1150), (450, 850)), 0.3, 2.0, -13.0),
    ("goblin", "pain"): (260, 180, 0.26, ((650, 1700), (500, 1200)), 0.45, 2.5, -14.0),
    ("goblin", "death"): (330, 120, 0.75, ((650, 1700), (450, 900)), 0.45, 2.5, -15.0),
    ("orc", "pain"): (100, 78, 0.36, ((550, 950), (620, 1000)), 0.5, 3.0, -11.0),
    ("orc", "death"): (115, 52, 0.95, ((620, 1000), (420, 800)), 0.5, 3.0, -12.0),
    ("troll", "pain"): (72, 56, 0.45, ((420, 800), (500, 850)), 0.45, 2.6, -11.0),
    ("troll", "death"): (80, 38, 1.1, ((500, 850), (350, 700)), 0.5, 2.8, -11.5),
    ("demon", "pain"): (140, 100, 0.32, ((480, 1300), (380, 1000)), 0.65, 3.5, -13.0),
    ("demon", "death"): (160, 55, 0.95, ((480, 1300), (330, 800)), 0.7, 3.5, -14.0),
    ("dragonkin", "pain"): (90, 70, 0.36, ((450, 900), (520, 1000)), 0.55, 3.0, -10.0),
    ("dragonkin", "death"): (100, 40, 1.05, ((520, 1000), (380, 760)), 0.6, 3.0, -11.0),
}


VOICE_TOP = {"orc": 2200, "troll": 1500, "dragonkin": 2000, "demon": 2600}


def voice(race, kind):
    """What a race sounds like when a heavy hit lands (pain) and when it
    falls (death). Humans grunt; goblins rasp and shriek; orcs bark; trolls
    groan deep; demons growl in two voices at once; dragonkin hiss and roar;
    skeletons have no voice, only bones and a hollow wind. A bigger body (a
    Champion, an Elite) plays it lower."""
    if race == "skeleton":
        return _skeleton_voice(kind)
    f0, f1, d, vowels, rasp, drive, db = VOICES[(race, kind)]
    x = dk.throat(f0, f1, d, vowels, rasp=rasp, breath=0.3, drive=drive)
    # The bigger the race, the darker its throat.
    x = dk.lp(x, VOICE_TOP.get(race, dk.TOP + 1000))
    if race == "demon":
        # The second, lower voice under the first.
        x = dk.mix(x, (dk.throat(f0 * 0.5, f1 * 0.5, d, ((380, 900), (300, 700)), rasp=0.6, drive=drive) * 0.7, 0.01, 1))
    elif race == "dragonkin":
        hiss = dk.bp(dk.noise(d * 0.6), 1200, dk.TOP) * dk.env_dec(d * 0.6, d * 0.3, 0.02) * 0.6
        x = dk.mix(hiss, (x, d * 0.12, 1))
    if race in ("troll", "orc", "dragonkin") or kind == "death":
        x = dk.mix(x, (dk.rumble(d * 0.8, 160) * 0.3, 0, 1))
    x = dk.level(x, db)
    if kind == "death":
        # The cry comes just after the blow, so the impact doesn't cover it.
        x = dk.room(np.concatenate([np.zeros(dk.n(0.14)), x]), dk.RT * 0.5, dk.WET * 0.5)
        x = dk.level(x, db - 1.0)
    return x


def _clatter(dur, rate, lo, hi, tau, level=1.0):
    """Bones knocking: dry, low-cut clicks that die away (no hiss over
    dark.TOP)."""
    clicks = dk.bp(dk.noise(dur), lo, hi) * (s._rng.random(dk.n(dur)) < rate / s.SR * 12) * dk.env_dec(dur, tau, 0.002)
    clicks = dk.lp(clicks, hi)
    return clicks * level * 6.0


def _hollow(d, f0=320, f1=220):
    """Wind through an empty skull: a slow band of noise falling."""
    return dk.swish(d, f0 * 3, f1, 0.4, q=0.2) * 1.4


def _skeleton_voice(kind):
    if kind == "pain":
        d = 0.26
        x = dk.mix(_clatter(d, 70, 700, 2600, 0.09), (_hollow(d) * 0.5, 0, 1), (dk.thud(0.06, 500) * 0.4, 0, 1))
        return dk.level(x, -16.0)
    d = 0.95
    x = dk.mix(_clatter(d, 50, 600, 2600, 0.45), (_hollow(d, 280, 140) * 0.6, 0, 1),
               (dk.thud(0.2, 420) * 0.8, 0.45, 1), (dk.body(160, 70, 0.25, tau=0.08) * 0.4, 0.45, 1))
    x = dk.room(np.concatenate([np.zeros(dk.n(0.14)), x]), dk.RT * 0.5, dk.WET * 0.5)
    return dk.level(x, -15.5)


def bones_rise():
    """A pile of bones pulling itself together: a rattle that gathers, then
    a hollow knock as it stands."""
    d = 0.7
    rattle = _clatter(d, 55, 600, 2600, 0.6) * np.linspace(0.3, 1.0, dk.n(d))
    x = dk.mix(rattle, (_hollow(d, 200, 300) * 0.4, 0, 1), (dk.body(150, 90, 0.15, tau=0.05) * 0.7, 0.55, 1),
               (dk.thud(0.1, 450) * 0.6, 0.55, 1))
    return dk.level(x, -15.0)


def bones_broken():
    """The bones smashed for good: a dry crack, a body and a spray of knocks."""
    x = dk.mix(dk.crunch(0.1, 800, dk.TOP, 0.03), (dk.body(200, 80, 0.2, tau=0.06) * 0.8, 0, 1),
               (_clatter(0.35, 45, 700, 2800, 0.14), 0.04, 1))
    return dk.level(dk.punch(x), -15.0)


# --- Gold ---------------------------------------------------------------

def gold_pickup():
    """A heavy old coin taken: a dull clink and a soft thud in the purse."""
    clink = dk.resonator(1020, 0.18, ratios=(1.0, 2.31, 3.6), taus=(0.18, 0.1, 0.06), drop=0.998) * 0.3
    x = dk.mix(clink, (dk.resonator(1150, 0.14, ratios=(1.0, 2.31), taus=(0.14, 0.08), drop=0.998) * 0.2, 0.05, 1),
               (dk.thud(0.06, 600) * 0.5, 0.05, 1))
    return dk.level(x, -15.0)


def gold_drop():
    """Coins spilling out on stone: dull clinks spaced closer as they settle,
    over the thud of the purse."""
    pings, t_, gap = [], 0.0, 0.075
    for i, f in enumerate((1020, 880, 1150, 960, 1080, 820, 990, 900)):
        pings.append((dk.resonator(f, 0.1, ratios=(1.0, 2.31, 3.6), taus=(0.1, 0.06, 0.04), drop=0.995) * (0.22 - 0.015 * i), t_, 1))
        pings.append((dk.crunch(0.012, 900, dk.TOP, 0.003) * 0.3, t_, 1))
        t_ += gap
        gap *= 0.82
    return dk.level(dk.mix(dk.body(180, 120, 0.1, 1.5, tau=0.03) * 0.5, *pings), -17.0)


def potion_pickup():
    """A potion taken: a cork, a glass knock and a gulp."""
    gulp = dk.bp(dk.noise(0.16), 180, 700) * (0.5 + 0.5 * np.sin(2 * np.pi * 14 * dk.t(0.16))) * _swell(0.16, 0.4)
    x = dk.mix(dk.crunch(0.02, 500, 1800, 0.005) * 0.6, (dk.resonator(820, 0.12, ratios=(1.0, 2.6), taus=(0.12, 0.06), drop=0.998) * 0.15, 0.02, 1),
               (gulp, 0.07, 1))
    return dk.level(x, -16.0)


# --- The Gemsmith -------------------------------------------------------






def gem_upgrade():
    """An upgrade level gained: a hammer on the anvil, then a low choir that
    lifts from minor to a bare, hard-won major third."""
    tap = dk.mix(dk.resonator(392, 0.4, ratios=(1.0, 2.31, 4.1, 6.7), taus=(0.35, 0.22, 0.14, 0.08), drop=0.995) * 0.3,
                 (dk.body(200, 120, 0.1, tau=0.03) * 0.6, 0, 1), (dk.crunch(0.02, 900, dk.TOP, 0.004) * 0.6, 0, 1))
    x = dk.mix(tap, (_choir((146.8, 174.6), 0.25) * 0.45, 0.12, 1), (_choir((146.8, 185.0, 220.0), 0.35) * 0.45, 0.32, 1))
    return dk.level(dk.room(x, dk.RT * 0.4, dk.WET * 0.6), -15.0)


def gem_upgrade_fail():
    """A try that fails: a dull anvil knock and a body that sags."""
    x = dk.mix(dk.resonator(330, 0.25, ratios=(1.0, 2.31, 4.1), taus=(0.2, 0.12, 0.08), drop=0.97) * 0.25,
               (dk.body(190, 70, 0.35, tau=0.15), 0, 1), (dk.crunch(0.02, 700, 2200, 0.004) * 0.5, 0, 1))
    return dk.level(x, -15.0)


def gem_destroyed():
    """A piece destroyed by a Jewel of Chaos: a heavy crack, a body, metal
    breaking apart and a long low rumble."""
    shards = [(dk.resonator(500 - 40 * i, 0.15, ratios=(1.0, 2.31, 3.6), taus=(0.15, 0.08, 0.05), drop=0.9) * 0.15, 0.05 + 0.04 * i, 1) for i in range(5)]
    x = dk.mix(dk.crunch(0.12, 700, dk.TOP, 0.04), (dk.body(200, 60, 0.5, dk.DRIVE + 1, tau=0.2), 0, 1), *shards,
               (dk.rumble(0.8), 0.04, 0.8))
    return dk.level(dk.room(x, dk.RT * 0.6, dk.WET), -14.0)


# --- Dungeon gates and chests ------------------------------------------


def gate_open():
    """A portcullis hauled up: a grinding rumble, chains clattering, then a
    heavy thud as it locks at the top."""
    grind = dk.bp(dk.noise(0.7), 90, 450) * (0.6 + 0.4 * np.sin(2 * np.pi * 13 * dk.t(0.7))) * _swell(0.7, 0.3) * 1.5
    chains = [(dk.resonator(560 + 50 * (i % 3), 0.06, drop=0.99) * 0.1, 0.03 + 0.06 * i, 1) for i in range(10)]
    x = dk.mix(grind, *chains, (dk.body(170, 70, 0.25, tau=0.08), 0.68, 1), (dk.thud(0.12, 420) * 0.8, 0.68, 1))
    return dk.level(dk.room(x, dk.RT * 0.6, dk.WET * 0.8), -16.0)


def chest_open():
    """A chest broken open: wood cracking, coins spilling and a low choir
    lifting (a reward, but a grim one)."""
    crack = dk.mix(dk.crunch(0.08, 500, 2400, 0.025), (dk.body(180, 90, 0.18, tau=0.06), 0, 1), (dk.resonator(170, 0.15, ratios=(1.0, 2.3, 4.1), taus=(0.12, 0.08, 0.05), drop=0.9) * 0.3, 0, 1))
    coins = [(dk.resonator(f, 0.1, ratios=(1.0, 2.31, 3.6), taus=(0.1, 0.06, 0.04), drop=0.995) * 0.15, 0.1 + 0.06 * k, 1)
             for k, f in enumerate((1020, 880, 1150, 960))]
    x = dk.mix(crack, *coins, (_choir((146.8, 185.0, 220.0), 0.5) * 0.4, 0.3, 1))
    return dk.level(dk.room(x, dk.RT * 0.5, dk.WET * 0.7), -14.0)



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
    for kind in PHYSICAL_HITS:
        for t in TIERS:
            for take in range(2, HIT_TAKES[t] + 1):
                r["hit_%s_%s_%d" % (kind, t, take)] = lambda k=kind, t=t, n=take: hit(k, t, n)
    for take in range(2, BLOCK_TAKES + 1):
        r["block_ok_%d" % take] = lambda n=take: block_ok(False, n)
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
    for length in ("s", "m", "l"):
        r["windup_%s" % length] = lambda ln=length: windup(ln)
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
    r["parry_tone"] = parry_tone
    r["parry_tone_hi"] = lambda: parry_tone(1)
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
    import sfx_world
    r.update(sfx_world.recipes())
    import sfx_siege
    r.update(sfx_siege.recipes())
    return r


def build(name, fn):
    """Render one sound, with its noise seeded by its name so every run gives
    the same bytes."""
    s._rng = np.random.default_rng(zlib.crc32(name.encode()))
    return s.to_int16(sfx32.polish(name, fn()))


def build_all():
    return {name: build(name, fn) for name, fn in recipes().items()}
