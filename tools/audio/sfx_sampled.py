"""Every combat sound made from recordings (the rollout, 2026-11-12).

Ricardo, of the synthesized combat sounds: "Sounds i 100% dislike. Please re do them completely". After two
synthesized rounds the lead decided every combat sound is rebuilt from real CC0 recordings
(tools/audio/samples/, listed in SOURCES.md) through the sample layer's blocks (sampled.py). This module
holds the recipes; sfx_lib.recipes() takes these ids from here instead of from its synthesized recipes,
and gen_audio.py renders them into audio/sfx.bank with the rest.

The direction (A "Raw steel and bone" or B "Heavy cinema") is one switch: sampled.DIRECTION. Its
parameters (saturation, the octave copy, the booms, the room, the low shelf) are sampled.PROFILES.

Each id keeps its name, its takes (`<sound>_<k>`), about its length and its loudness: TARGETS
(sampled_targets.json) holds every id's length and blow loudness (the RMS of its first 250 ms, the
number the game's mix tables in scripts/game/sound_director.gd were tuned on), frozen from the bank
before the rollout. A sound may run up to profile()["length"] times its old length and is brought to its
old blow loudness, so the mix holds.

  python3 tools/audio/sfx_sampled.py --freeze     rewrite sampled_targets.json from today's bank (only
                                                  before a rollout: it would freeze the new sounds)
  python3 tools/audio/sfx_sampled.py --list       the ids this module makes

Rules (the sound bible): dark and heavy, nothing pitched up for brightness; nothing rings (metal is
damped to -30 dB within METAL_DEC30); the weight is in 150 to 600 Hz; an impact's crack is in its first
10 ms; swings are air (their own recordings, a whoosh with a swing's shape) and sit under the hits; the
elements are told apart by what they are made of (fire a roar and a whump, ice glass and a cold snap,
lightning a snap and thunder, holy a low struck choir, arcane a dark warp, nature wood and wet, ki
pressed air).
"""
import json
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import sampled as sm  # noqa: E402

TARGETS_PATH = os.path.join(HERE, "sampled_targets.json")

TYPES = ["blunt", "slash", "pierce", "arcane", "holy", "fire", "nature", "ice", "sacred", "lightning", "ki"]
TIERS = ["l", "m", "h"]
PHYSICAL = ["blunt", "slash", "pierce"]
HIT_TAKES = {"l": 3, "m": 3, "h": 2}
BLOCK_TAKES = 3
SWING_KINDS = ["slash", "blunt", "pierce", "fist", "kick", "whip"]
ELEMENT_SWINGS = ["arcane", "holy", "fire", "nature", "ice", "sacred", "lightning", "ki"]
PROJECTILES = ["arrow", "throw", "axe", "spin", "spear", "chain", "boulder", "beam", "tornado", "crescent", "ki",
               "roar", "missile"]
STRIKES = ["pillar", "rune", "arrow_rain", "meteor", "lightning", "flames", "thorns", "clap"]
GROUNDS = ["roots", "fissure", "stampede", "crawl_rune"]
AREAS = ["shockwave", "quake", "spin", "nova", "vortex", "frost", "flames", "thorns", "bloom", "holy_light",
         "rune_ring", "sky_bolts", "meteor_shower", "sky_lightning", "clock", "roar", "sweep", "chi", "gale"]
DEFENSE_LOOKS = ["plain", "flash", "bubble", "holy"]

## Metal falls 30 dB within this (seconds): a clash cracks and stops, it never rings like a bell.
METAL_DEC30 = 0.30
## Clashes and cuts roll off over this (Hz): the metal stays a crack, not a fizz.
TOP = 6500.0
## A swing's air: its texture is high passed here (Hz) and the swing's woomp under it here, so the swing
## is mostly air (centroid well over 1 kHz) with a little body.
AIR_HP = 700.0
WOOMP_HP = 200.0
## The air is rolled off over this (Hz): a swing is a breath of air, not a hiss.
AIR_TOP = 4200.0
## Sounds that carry the crack (sound_audit DULL) and the ones exempt from it there.
CRACKED = ("hit_", "block_", "parry_", "blast_", "ko", "kill_")
UNCRACKED = ("blast_boom", "hit_taken")
## Other blows that must hit at once (sound_audit SOFT): their front is lifted too.
STRUCK = ("strike_", "deflect", "armor_clang", "barrier_break", "bones_broken", "stagger")
## Ids on rungs 3 to 5 (Skills, Supers, the KO): the profile's room.
ROOMED = ("blast_", "hit_super", "ko", "strike_", "area_", "ground_", "parry_perfect", "kill_")
## Exact lengths the game times by (SoundDirector.START_MS): the cut must land where the director believes.
EXACT = ("super_start", "ultimate_start")


def P():
    return sm.profile()


def L(name):
    return sm.load(name)


def pick(seq, take):
    return seq[(take - 1) % len(seq)]


def _r(name, sec, start=None, fade=0.25):
    return sm.trim(L(name), sec, start=start, fade=fade)


# --- Blocks ------------------------------------------------------------

def body(name, sec, hp=85.0, start=None):
    """A punch or a knock as the weight of a blow: its sub cut, its body band lifted, driven."""
    x = sm.highpass(_r(name, sec, start), hp)
    x = sm.lowshelf(x, 130, -5.0)
    x = sm.peak(x, 280, 4.0, 0.8)
    return sm.sat(x, P()["drive"])


def metal(name, sec=0.3, hp=900.0, dec=METAL_DEC30):
    """A clash, damped so it cracks and stops, its fizz over TOP rolled off."""
    x = sm.highpass(_r(name, sec), hp)
    return sm.lowpass(sm.damp(x, min(dec, sec * 0.9)), TOP)


def blade(name, sec, hp=1200.0, dec=0.12):
    return sm.lowpass(sm.damp(sm.highpass(_r(name, sec), hp), dec), TOP)


def band(name, sec, lo=None, hi=None, start=None, fade=0.25, semis=0.0, rev=False):
    """A recording cut, pitched, reversed and band limited: an element's or a debris layer."""
    x = _r(name, sec, start, fade)
    if semis:
        x = sm.pitch(x, semis)
    if rev:
        x = sm.reverse(x)
    if lo:
        x = sm.highpass(x, lo)
    if hi:
        x = sm.lowpass(x, hi)
    return x


def driven(name, sec, hp=70.0, start=None, semis=0.0):
    """An explosion or a boom recording, high passed out of the sub and driven."""
    x = _r(name, sec, start)
    if semis:
        x = sm.pitch(x, semis)
    return sm.sat(sm.highpass(x, hp), P()["drive"])


def decay(x, sec30, hold=0.01):
    return sm.damp(x, sec30, hold)


def struck(x, sec30=0.5, attack=0.004):
    """A held sound (a choir, a drone) made into a struck one: a hard start and a fall to -30 dB."""
    x = np.asarray(x, float).copy()
    a = sm.n(attack)
    x[:a] *= np.linspace(0, 1, a)
    t = np.arange(len(x)) / sm.SR
    return x * np.exp(-t * np.log(10 ** 1.5) / sec30)


def swell(x, power=2.0):
    """A sound faded in along its length (a wind up, an inhale): loudest at its end, no pitch."""
    x = np.asarray(x, float)
    return x * np.linspace(0, 1, len(x)) ** power


def under(x, tier, hp=70.0, db_extra=0.0):
    """B's copy an octave (or so) down, high passed and driven so its weight lands in the body band;
    empty in A."""
    u = P()["under"]
    if not u:
        return np.zeros(1), 0.0, -120.0
    semis, db = u[tier]
    y = sm.lowpass(sm.sat(sm.highpass(sm.pitch(x, semis), hp), 6.0), 1500)
    return y, 0.0, db + db_extra


def boom(name, semis=-3, sec=0.6, db=-8.0, at=0.0):
    """A real low boom under a heavy blow, a Skill or a Super; left out in A."""
    b = P()["boom"]
    if b is None:
        return np.zeros(1), 0.0, -120.0
    y = sm.highpass(sm.pitch(_r(name, sec), semis), 50)
    return sm.sat(y, 4.0), at, db + b


def air(texture, shape, sec, semis=0.0, hp=AIR_HP, woomp_db=-5.0, start=None):
    """A swing: the air of a whoosh recording (`texture`) given the motion of a stick swish (`shape`):
    the texture's level follows the swish's envelope, with the swish itself, high passed, under it."""
    w = sm.highpass(_r(shape, sec), WOOMP_HP)
    if semis:
        w = sm.pitch(w, semis)
    t = sm.lowpass(sm.highpass(_r(texture, max(sec, len(w) / sm.SR) + 0.02, start=start, fade=0.1), hp), AIR_TOP)
    t = t[:len(w)]
    if len(t) < len(w):
        t = np.concatenate([t, np.zeros(len(w) - len(t))])
    env = sm.envelope(w, 6.0)
    env /= env.max() or 1.0
    tex = t / (sm.envelope(t, 12.0) + 1e-4) * env
    tex /= np.abs(tex).max() or 1.0
    return sm.layer(tex, (w / (np.abs(w).max() or 1.0), 0.0, woomp_db))


def early(x):
    """sound_audit's early_high: the share of the first 20 ms over 2.5 kHz (imported lazily)."""
    sys.path.insert(0, os.path.dirname(HERE))
    import sound_audit as sa
    return sa.early_high(x, sm.SR)


def crack(x, share, src="m_skc15"):
    """Lays a recorded crack (the first 12 ms of a clash or a cut, 2.5 to 6.5 kHz) on the blow's front so
    its first 20 ms hold `share` of their energy over 2.5 kHz. Never lowers what is there."""
    if early(x) >= share:
        return x
    c = sm.lowpass(sm.highpass(sm.trim(L(src), 0.012, fade=0.6), 2500), TOP)
    on = sm.onset(x)
    lo, hi = 0.0, 4.0
    for _ in range(16):
        g = (lo + hi) / 2
        y = x.copy()
        y[on:on + len(c)] += c[:len(y) - on] * g * np.abs(x).max()
        if early(y) < share:
            lo = g
        else:
            hi = g
    y = x.copy()
    y[on:on + len(c)] += c[:len(y) - on] * hi * np.abs(x).max()
    return y


def dark_tail(x, hz=2400.0, after=0.015, fade=0.012):
    """The crack keeps the first `after` seconds bright; from there the blow fades into its low passed
    self (no hiss in a tail)."""
    on = sm.onset(x)
    t = (np.arange(len(x)) - on) / sm.SR
    k = np.clip((t - after) / fade, 0.0, 1.0)
    return x * (1 - k) + sm.lowpass(sm.lowpass(x, hz), hz) * k


def front(x, boost=0.8, tau=0.012):
    """The first milliseconds from the onset lifted, so the blow is the peak."""
    on = sm.onset(x)
    t = np.maximum(np.arange(len(x)) - on, 0) / sm.SR
    return x * (1 + boost * np.exp(-t / tau))


# --- Element layers ----------------------------------------------------
# What each element is made of, at a length (seconds): the layer laid over a blow's body.

def element(kind, sec, tier="h"):
    """The element's own layer. Every one is a recording of the thing itself, darkened."""
    s = max(sec, 0.08)
    if kind == "fire":
        return sm.layer((driven("e_flame", min(s, 0.42), 60), 0.0, -2.0),
                        (band("e_fire04", s, 300, 5200), 0.01, -5.0),
                        (band("e_fire03", s, 1500, 6000, start=0.15), 0.04, -14.0))
    if kind == "ice":
        return sm.layer((decay(band(pick(["i_shat1", "i_glass"], 1 if tier == "h" else 2), min(s, 0.5), 1200, 7000), 0.22), 0.0, -3.0),
                        (band("i_ice", s, 600, 5000, start=0.05), 0.02, -10.0),
                        (band("i_snap", min(s, 0.6), 400, 4000), 0.0, -12.0))
    if kind == "lightning":
        return sm.layer((decay(band("l_zap", min(s, 0.28), 900, 7000), 0.14), 0.0, -2.0),
                        (band("l_buzz", s, 200, 3500), 0.01, -12.0),
                        (band("l_thunder", s, 70, 2500, start=0.1), 0.0, -4.0 if tier == "h" else -9.0))
    if kind in ("holy", "sacred"):
        voice = "h_chant17" if kind == "holy" else "h_chant22"
        semis = -5 if kind == "holy" else -3
        return sm.layer((struck(band(voice, s + 0.1, 90, 2600, semis=semis), max(0.25, s * 0.8)), 0.0, 0.0),
                        (struck(band("h_ooh", min(s, 0.4), 90, 2200, semis=semis - 7), 0.3), 0.0, -6.0),
                        (decay(band("s_imp7", 0.3, 150, 3000), 0.18), 0.0, -8.0))
    if kind == "arcane":
        return sm.layer((band("q_fout", s, 120, 4500, semis=-5), 0.0, -2.0),
                        (band("q_drain", s, 80, 2500, semis=-3), 0.0, -6.0),
                        (driven("q_grav", min(s, 0.6), 60), 0.0, -8.0))
    if kind == "nature":
        return sm.layer((decay(band("n_wcrack", 0.24, 600, 6000), 0.15), 0.0, -2.0),
                        (band("c_wood15", min(s, 0.35), 200, 5000), 0.003, -6.0),
                        (band("n_plant", s, 150, 4000), 0.02, -8.0),
                        (band("n_slime", min(s, 0.5), 150, 3500), 0.01, -12.0))
    if kind == "ki":
        return sm.layer((band("a_air02", min(s, 0.5), 300, 5000), 0.0, -4.0),
                        (body("p_towel05", min(s, 0.35)), 0.0, -2.0),
                        (band("a_air03", min(s, 0.27), 500, 6000, semis=-4), 0.0, -8.0))
    if kind == "poison":
        return sm.layer((band("n_splash", s, 150, 4500), 0.0, -2.0), (band("n_slime", min(s, 0.55), 120, 3500), 0.02, -4.0))
    return np.zeros(sm.n(s))


# --- Hits ----------------------------------------------------------------

def hit_physical(kind, tier, k):
    if kind == "blunt":
        if tier == "l":
            x = sm.layer(body(pick(["p_hit15", "p_hit18", "p_hit31"], k), 0.14),
                         (body(pick(["p_towel05", "p_kmed", "p_towel05"], k), 0.12, 120), 0, -4),
                         (body(pick(["k_bfh01", "k_wood01", "k_bfh02"], k), 0.12), 0, -6))
        elif tier == "m":
            x = sm.layer(body(pick(["p_hit12", "p_hit14", "p_hit01"], k), 0.2),
                         (body(pick(["p_towel26", "p_towel27", "p_towel05"], k), 0.2, 120), 0, -3),
                         (body(pick(["k_wood02", "k_hit06", "k_wood01"], k), 0.18), 0, -4),
                         (band("c_wood15", 0.08, 400), 0.002, -12))
        else:
            x = sm.layer(body(pick(["p_hit05", "p_hit16"], k), 0.45),
                         (body("k_hit06", 0.35), 0, -3),
                         (body(pick(["p_towel27", "p_towel26"], k), 0.35, 110), 0, -4),
                         (body("t_floor10", 0.3), 0.004, -7),
                         (band(pick(["c_crack09", "c_crunch4"], k), 0.25, 300), 0.003, -8))
    elif kind == "slash":
        if tier == "l":
            x = sm.layer((blade(pick(["b_sword3", "b_sword4", "b_sword6"], k), 0.12, 1500, 0.08), 0, -13),
                         (body(pick(["f_splat04", "f_splat03", "f_splat05"], k), 0.12, 120), 0.002, 0),
                         (body(pick(["p_towel27", "p_hit01", "p_towel26"], k), 0.12, 120), 0, -3))
        elif tier == "m":
            x = sm.layer((blade(pick(["b_slice", "b_sword4", "b_sword6"], k), 0.18, 1300, 0.11), 0, -6 if k < 3 else -10),
                         (body(pick(["f_splat03", "f_splat04", "f_splat05"], k), 0.2, 120), 0.004, -1),
                         (body(pick(["p_towel26", "p_hit12", "p_towel27"], k), 0.18, 120), 0, -4))
        else:
            x = sm.layer((blade(pick(["b_sword3", "b_slice"], k), 0.3, 1100, 0.16), 0, -4),
                         (blade(pick(["b_slice", "b_sword6"], k), 0.2, 1500, 0.1), 0.025, -6),
                         (body(pick(["f_splat05", "f_splat03"], k), 0.4, 110), 0.001, 0),
                         (body(pick(["p_hit16", "p_hit05"], k), 0.35), 0, -3),
                         (band("c_wet2", 0.3, 300, 5000), 0.006, -9))
    else:  # pierce: a point punched through
        if tier == "l":
            x = sm.layer((body("b_chop", 0.12, 200), 0, -2),
                         (body(pick(["f_splat07", "f_splat04", "f_splat03"], k), 0.12, 120), 0.004, -1),
                         (body(pick(["p_towel05", "p_hit18", "p_kmed"], k), 0.1, 120), 0, -5))
        elif tier == "m":
            x = sm.layer((body("b_chop", 0.16, 200), 0, 0),
                         (blade(pick(["b_slice", "b_sword4", "b_sword3"], k), 0.1, 1800, 0.07), 0, -9),
                         (body(pick(["f_splat03", "f_splat05", "f_splat04"], k), 0.18, 110), 0.008, -1),
                         (body(pick(["p_towel26", "p_hit14", "p_towel27"], k), 0.16, 120), 0, -5))
        else:
            x = sm.layer(body("b_chop", 0.2, 200),
                         (blade(pick(["b_slice", "b_sword4"], k), 0.12, 1800, 0.07), 0, -6),
                         (body(pick(["f_splat03", "f_splat05"], k), 0.35, 110), 0.01, -1),
                         (body(pick(["p_hit21", "p_hit16"], k), 0.35), 0, -3),
                         (band("c_wet4", 0.3, 400, 5000), 0.012, -10))
    u, at, db = under(x, tier)
    x = sm.layer(x, (u, at, db - (3 if kind != "blunt" else 0)))
    if tier == "h":
        x = sm.layer(x, boom("x_bang03", -3, 0.4, -11))
    return x


## Each element's blow body by tier: a punch (rung 1 and 2 are still a weapon or a fist landing).
HIT_BODY = {"l": (["p_hit15", "p_towel05"], 0.12), "m": (["p_hit12", "p_towel26"], 0.18), "h": (["p_hit05", "k_hit06"], 0.4)}
## How long the element's own layer runs after the blow, by tier (Combo hits are short and dry).
ELEMENT_LEN = {"l": 0.14, "m": 0.24, "h": 0.5}
## The element layer against the body (dB) by tier: more of the element the heavier the blow.
ELEMENT_DB = {"l": -5.0, "m": -3.0, "h": -1.0}


def hit_element(kind, tier, k):
    names, sec = HIT_BODY[tier]
    x = sm.layer(body(names[0], sec), (body(names[1], sec, 120), 0, -4),
                 (element(kind, ELEMENT_LEN[tier], tier), 0.002, ELEMENT_DB[tier]))
    x = sm.layer(x, under(x, "skill" if tier == "h" else tier))
    if tier == "h":
        x = sm.layer(x, boom({"fire": "x_expl", "lightning": "x_bang10", "holy": "x_bang10", "sacred": "x_bang10"}.get(kind, "x_bang03"),
                             -5, 0.45, -10))
    return x


def hit(kind, tier, k=1):
    return hit_physical(kind, tier, k) if kind in PHYSICAL else hit_element(kind, tier, k)


def hit_super():
    x = sm.layer(body("p_hit21", 0.5), (body("p_hit05", 0.5), 0.006, -2),
                 (body("k_hit06", 0.35), 0, -3),
                 (band("c_crunch4", 0.3, 300), 0.004, -6),
                 (body("f_splat04", 0.4, 110), 0.01, -6),
                 (driven("x_bang10", 0.5, 60), 0.0, -6),
                 (driven("x_bang03", 0.6, 60), 0.004, -4),
                 (driven("x_cannon02", 0.7, 60), 0.01, -3),
                 (driven("x_crunch", 0.7, 70), 0.012, -5),
                 (body("t_floor10", 0.5), 0.03, -5),
                 (sm.lowpass(driven("x_crunch", 0.7, 90, start=0.05), 900), 0.05, -2))
    x = sm.layer(x, under(x, "skill"), boom("x_bang03", -4, 0.55, -5))
    # The top rung carries the most weight of all (sound_audit LADDER: heavier than every blast).
    return sm.peak(x, 260, 5.0, 0.7)


def hit_taken():
    """The blow on the player's own chest (under the hit itself): a deep flesh thud and the air knocked out."""
    x = sm.layer(body("p_kmed", 0.42, 70), (body("t_floor05", 0.39), 0.004, -4),
                 (body("p_hit05", 0.45), 0, -3), (band("v_breath", 0.3, 300, 3000, start=0.04), 0.03, -14))
    return sm.layer(x, under(x, "m"))


# --- Skill landings: blasts, aftermath, kills --------------------------

BLAST_BASE = {
    "blunt": lambda: sm.layer(body("p_hit05", 0.5), (driven("x_bang03", 0.5), 0, -3), (band("r_rock02", 0.4, 120, 4000), 0.02, -6)),
    "slash": lambda: sm.layer((blade("b_sword3", 0.3, 1000, 0.18), 0, -2), (blade("b_slice", 0.3, 1200, 0.16), 0.03, -4),
                              (body("f_splat05", 0.4, 110), 0.005, 0), (driven("x_bang10", 0.4), 0, -5)),
    "pierce": lambda: sm.layer((body("b_chop", 0.24, 180), 0, 0), (body("p_hit21", 0.3), 0, 0), (blade("b_slice", 0.2, 1500, 0.1), 0, -6),
                               (body("f_splat03", 0.33, 110), 0.002, -1), (driven("x_expl4", 0.35), 0, -10)),
    "fire": lambda: sm.layer(driven("e_whump", 0.6, 60), (driven("x_bang03", 0.55, 70), 0.005, -2),
                             (band("e_fire04", 0.6, 250, 5200), 0.02, -3), (driven("x_expl", 0.5), 0, -7)),
    "ice": lambda: sm.layer((decay(band("i_shat4", 0.55, 900, 7000), 0.3), 0, 0), (decay(band("i_shat1", 0.4, 1200, 7000), 0.2), 0.03, -4),
                            (body("k_hit06", 0.35), 0, -3), (driven("x_bang10", 0.45), 0, -6), (band("i_ice", 0.55, 500, 4500), 0.05, -10)),
    "lightning": lambda: sm.layer((decay(band("l_zap", 0.28, 800, 7000), 0.16), 0, 0), (band("l_thunder", 0.5, 150, 3000), 0.0, -8),
                                  (band("l_strike", 0.5, 700, 5000), 0.0, -6), (driven("x_bang10", 0.4), 0, -6)),
    "arcane": lambda: sm.layer((band("q_fout", 0.55, 120, 4500, semis=-6), 0, -1), (driven("q_grav", 0.6, 55), 0, -2),
                               (driven("x_expl8", 0.5), 0, -5), (band("q_drain", 0.5, 80, 2500, semis=-5), 0.05, -8)),
    "holy": lambda: sm.layer((struck(band("h_chant17", 0.7, 90, 2600, semis=-5), 0.5), 0, 0),
                             (struck(band("h_chant22", 0.6, 90, 2400, semis=-10), 0.45), 0.0, -5),
                             (driven("x_bang10", 0.45), 0, -4), (decay(band("s_imp7", 0.35, 150, 3000), 0.25), 0, -6)),
    "sacred": lambda: sm.layer((struck(band("h_chant22", 0.7, 90, 2600, semis=-3), 0.5), 0, 0),
                               (struck(band("h_chant17", 0.6, 90, 2400, semis=-8), 0.45), 0.0, -5),
                               (driven("x_bang03", 0.45), 0, -4), (decay(band("s_imp3", 0.35, 150, 3000), 0.25), 0, -6)),
    "nature": lambda: sm.layer((decay(band("n_wcrack", 0.24, 500, 6000), 0.18), 0, 0), (band("c_crack09", 0.35, 200), 0.004, -3),
                               (band("n_plant", 0.6, 120, 4000), 0.02, -4), (body("k_hit06", 0.35), 0, -4),
                               (band("n_slime", 0.4, 120, 3500), 0.03, -10)),
    "ki": lambda: sm.layer((band("a_air02", 0.45, 200, 5000), 0, -2), (body("p_kmed", 0.4, 80), 0, 0),
                           (body("p_hit21", 0.4), 0.004, -2), (driven("x_bang10", 0.4), 0, -6)),
}


def blast(kind):
    x = BLAST_BASE[kind]()
    return sm.layer(x, under(x, "skill"), boom("x_cannon02", -5, 0.6, -6))


def blast_boom():
    x = sm.layer(driven("x_bang03", 0.8, 50), (driven("x_cannon02", 0.8, 60), 0.005, -4), (driven("x_crunch", 0.8, 60), 0.01, -6))
    return sm.layer(x, under(x, "skill", 55), boom("x_bang10", -7, 0.7, -6))


def aftermath(kind):
    if kind == "debris":
        x = sm.layer(band("r_stones01", 0.5, 150, 1800), (band("r_rock02", 0.4, 150, 1800), 0.06, 0))
    elif kind == "embers":
        x = sm.layer(band("e_fire03", 0.7, 400, 2600, start=0.25), (band("e_fire04", 0.6, 200, 1500, start=0.4), 0.02, -6))
    else:
        x = sm.layer(decay(band("i_shat4", 0.5, 800, 2600, start=0.12), 0.35), (band("i_glass", 0.3, 800, 2400, start=0.08), 0.1, -6))
    return x


def kill(kind):
    if kind == "flesh":
        x = sm.layer(body("f_splat04", 0.3, 110), (body("p_towel27", 0.25, 110), 0, -3),
                     (band("c_wet2", 0.25, 250, 5000), 0.003, -6))
    else:
        x = sm.layer(band("c_deep6", 0.25, 120, 5000), (band("c_crunch4", 0.16, 200, 6000), 0.0, -3),
                     (band("c_bones", 0.2, 500, 5000), 0.02, -10))
    return sm.layer(x, under(x, "m"))


def ko():
    x = sm.layer(body("p_hit05", 0.5), (body("p_hit16", 0.4), 0.004, -4),
                 (band("c_deep1", 0.4, 120, 5000), 0.003, -5),
                 (body("t_floor10", 0.6, 70), 0.2, -2),
                 (body("t_floor05", 0.39, 70), 0.33, -8),
                 (band("r_rock02", 0.4, 150, 4000), 0.24, -14))
    return sm.layer(x, under(x, "skill"), boom("x_bang03", -5, 0.5, -9, 0.19))


# --- Swings --------------------------------------------------------------
# A swing is air, never a hit: its texture is a whoosh recording, shaped by a stick swish.

SWING_SHAPE = {"l": (["w_swish3", "w_swish6", "w_swish9"], 0.14), "m": (["w_swosh11", "w_swosh14", "w_swosh11"], 0.22),
               "h": (["w_swosh20", "w_swosh14", "w_swosh11"], 0.4)}
SWING_AIR = {"slash": ("a_slice", 0, 700), "blunt": ("a_whoosh", -3, 500), "pierce": ("a_air03", -2, 800),
             "fist": ("a_air02", -3, 600), "kick": ("a_whoosh", -2, 500), "whip": ("a_air03", -1, 900)}


def swing(kind, tier):
    shapes, sec = SWING_SHAPE[tier]
    shape = shapes[{"slash": 0, "blunt": 1, "pierce": 2, "fist": 0, "kick": 1, "whip": 2}.get(kind, 0)]
    if kind in ("fist", "pierce", "whip"):
        sec *= 0.75
    tex, semis, hp = SWING_AIR.get(kind, ("a_whoosh", 0, 900))
    x = air(tex, shape, sec, semis=semis, hp=hp, woomp_db=-4.0 if kind in ("blunt", "kick") else -5.0)
    if kind in ("fist", "kick"):
        x = sm.layer(x, (band("a_cloth", min(sec, 0.3), 250, 4000), 0.0, -8.0))
    if kind == "whip":
        x = sm.layer(x, (decay(band("l_zap", 0.08, 1500, 6000), 0.04), sec * 0.7, -10.0))
    if tier == "h" and P()["under"]:
        x = sm.layer(x, (sm.highpass(sm.pitch(x, -6), 120), 0.0, -9.0))
    return x


## The element's tint under an elemental swing (dB under the air).
SWING_TINT = {"fire": ("e_fire04", 300, 5000, -6.0), "ice": ("i_ice", 600, 5000, -9.0), "lightning": ("l_buzz", 300, 4000, -10.0),
              "holy": ("h_chant17", 150, 2600, -10.0), "sacred": ("h_chant22", 150, 2600, -10.0),
              "arcane": ("q_fout", 200, 4500, -8.0), "nature": ("a_cloth", 200, 4000, -6.0), "ki": ("a_air02", 300, 5000, -5.0)}


def element_swing(kind, tier):
    x = swing("slash" if kind not in ("ki", "nature") else ("fist" if kind == "ki" else "blunt"), tier)
    name, lo, hi, db = SWING_TINT[kind]
    semis = -5 if kind in ("holy", "sacred") else 0
    t = band(name, len(x) / sm.SR, lo, hi, semis=semis)
    env = sm.envelope(x, 8.0)
    t = t[:len(x)] * (env[:len(t)] / (env.max() or 1.0))
    return sm.layer(x, (t / (np.abs(t).max() or 1.0) * np.abs(x).max(), 0.0, db))


# --- Defense ---------------------------------------------------------------

def block_ok(k=1, holy=False):
    x = sm.layer(body(pick(["s_imp6", "s_imp7", "s_imp8"], k), 0.3, 110),
                 (metal(pick(["m_skc15", "m_clash5", "m_skc20"], k), 0.18), 0, -7),
                 (body(pick(["k_wood01", "k_bfh02", "k_wood02"], k), 0.2), 0, -5),
                 (body("k_hit06", 0.3), 0.002, -4))
    if holy:
        x = sm.layer(x, (element("holy", 0.35), 0.0, -4))
    return sm.layer(x, under(x, "m"))


PARRY_TINT = {"plain": None, "flash": ("lightning", -8.0), "bubble": ("arcane", -6.0), "holy": ("holy", -5.0)}


def parry_ok(look):
    x = sm.layer((metal("m_clash8", 0.34), 0, -5), (body("s_imp3", 0.35, 110), 0, 0), (body("k_wood02", 0.2), 0, -6))
    tint = PARRY_TINT[look]
    if tint:
        x = sm.layer(x, (element(tint[0], 0.35), 0.0, tint[1]))
    return sm.layer(x, under(x, "m"))


def parry_perfect():
    """A bright, short double clash with a punch under it and a rush of air after (never a bell)."""
    x = sm.layer((metal("m_clash5", 0.33, 1200), 0, -4), (metal("m_skc14", 0.3, 1500), 0.006, -8),
                 (body("p_hit21", 0.3), 0, 0),
                 (band("a_air02", 0.25, 600, 6000), 0.035, -9),
                 (driven("x_bang10", 0.3, 80), 0, -12))
    return sm.layer(x, under(x, "m"))


def deflect():
    """A blow turned aside: a short glancing scrape of steel and the air it leaves on."""
    return sm.layer((metal("m_skc14", 0.25, 1000, 0.2), 0, -2), (body("s_imp8", 0.25, 120), 0, -3),
                    (band("a_air03", 0.27, 900, 6000, semis=-2), 0.03, -8))


def armor_clang():
    return sm.layer((decay(band("m_slam", 0.4, 150, 5000), METAL_DEC30), 0, 0), (body("m_thud", 0.35, 110), 0, -2),
                    (body("k_hit06", 0.25), 0, -6))


def barrier_break():
    return sm.layer((decay(band("i_glass", 0.36, 700, 6500), 0.25), 0, -2), (band("q_fout", 0.3, 150, 4000, semis=-7), 0, -4),
                    (body("s_imp6", 0.3, 110), 0, 0), (body("k_hit06", 0.3), 0, -2))


def stagger():
    """A guard or poise broken: a heavy jolt of the body, a crunch of armor and the breath knocked out."""
    return sm.layer(body("m_thud", 0.26, 110), (body("p_kmed", 0.26, 90), 0, -2), (band("c_crunch4", 0.2, 300, 5000), 0, -8),
                    (band("v_breath", 0.2, 400, 3000, start=0.04), 0.02, -16))


def bones_rise():
    """A pile of bones pulling itself back together: a dry rattle gathering into a knock."""
    x = band("c_bones", 0.6, 300, 4000)
    return sm.layer(swell(x, 1.5), (body("k_bfh01", 0.15), 0.56, 2.0), (band("c_crunch4", 0.12, 300, 5000), 0.56, -4.0))


def bones_broken():
    return sm.layer(band("c_deep1", 0.39, 100, 5000), (band("c_crunch4", 0.3, 200, 6000), 0, -2),
                    (band("c_bones", 0.35, 300, 5000), 0.03, -6), (body("k_wood02", 0.2), 0, -6))


# --- Skills: casts, shots, strikes, ground, areas ---------------------------

CAST = {
    "blunt": lambda: sm.layer(band("a_cloth", 0.3, 200, 4000), (band("a_air03", 0.27, 600, 5000, semis=-3), 0.03, -4)),
    "slash": lambda: sm.layer(band("a_cloth", 0.3, 200, 4000), (band("a_slice", 0.28, 900, 6000), 0.02, -6)),
    "pierce": lambda: sm.layer(band("a_cloth", 0.3, 200, 4000), (band("a_feather", 0.23, 900, 6000), 0.03, -6)),
    "fire": lambda: sm.layer(band("e_fire03", 0.4, 300, 5000), (driven("e_flame", 0.35, 70), 0.02, -6)),
    "ice": lambda: sm.layer(band("i_snap", 0.5, 400, 5000), (band("i_ice", 0.5, 600, 4500, start=0.2), 0.0, -8)),
    "lightning": lambda: sm.layer(band("l_buzz", 0.4, 200, 4000), (decay(band("l_zap", 0.2, 900, 6000), 0.12), 0.25, -6)),
    "holy": lambda: swell(band("h_chant17", 0.7, 100, 2400, semis=-5), 1.2),
    "sacred": lambda: swell(band("h_chant22", 0.74, 100, 2400, semis=-3), 1.2),
    "arcane": lambda: sm.layer(band("q_drain", 0.43, 80, 3000, semis=-3), (band("q_fout", 0.4, 200, 4000, semis=-6), 0.0, -4)),
    "nature": lambda: sm.layer(band("a_cloth", 0.3, 200, 4000), (decay(band("n_wcrack", 0.2, 500, 5000), 0.12), 0.05, -4),
                               (band("n_plant", 0.4, 150, 4000), 0.0, -8)),
    "ki": lambda: sm.layer(band("v_breath", 0.32, 200, 3500, start=0.03), (band("a_air02", 0.3, 300, 5000), 0.05, -6)),
}


def cast(kind):
    return CAST[kind]()


SHOT = {
    "arrow": lambda: sm.layer(band("a_feather", 0.2, 600, 6500), (body("k_thwack", 0.12, 150), 0, -6), (band("a_air03", 0.2, 800, 6000), 0.02, -8)),
    "throw": lambda: sm.layer(band("a_cloth", 0.2, 250, 4000), (band("a_air03", 0.19, 700, 6000), 0.02, -2)),
    "axe": lambda: sm.layer(air("a_whoosh", "w_swosh11", 0.3, semis=-2, hp=700), (band("a_cloth", 0.2, 250, 4000), 0, -8)),
    "spin": lambda: sm.layer(air("a_whoosh", "w_swosh14", 0.3, hp=800), (air("a_whoosh", "w_swosh11", 0.2, hp=800, start=0.3), 0.12, -4)),
    "spear": lambda: sm.layer(band("a_slice", 0.25, 700, 6000), (band("a_feather", 0.2, 700, 6000), 0.02, -4), (band("a_cloth", 0.2, 250, 4000), 0, -8)),
    "chain": lambda: sm.layer((metal("m_skc20", 0.25, 1200, 0.2), 0, -4), (metal("m_skc14", 0.2, 1200, 0.18), 0.08, -6),
                              (air("a_slice", "w_swosh11", 0.31, hp=900), 0, 0)),
    "boulder": lambda: sm.layer(band("r_rock02", 0.4, 100, 3000), (air("a_whoosh", "w_swosh20", 0.4, semis=-5, hp=500), 0, -2),
                                (body("k_hit06", 0.3), 0, -6)),
    "beam": lambda: sm.layer(band("l_buzz", 0.44, 150, 3500), (band("q_fout", 0.44, 200, 4500, semis=-6), 0, -4), (driven("q_grav", 0.4, 60), 0, -8)),
    "tornado": lambda: sm.layer(band("a_air02", 0.48, 300, 5000), (air("a_whoosh", "w_swosh20", 0.45, hp=500), 0, -3)),
    "crescent": lambda: sm.layer(air("a_slice", "w_swosh14", 0.3, hp=900), (blade("b_sword6", 0.2, 1500, 0.12), 0.02, -10)),
    "ki": lambda: sm.layer(band("a_air02", 0.38, 250, 5000), (body("p_kmed", 0.3, 80), 0, -4), (band("v_breath", 0.3, 300, 3500), 0, -10)),
    "roar": lambda: sm.layer(driven("x_crunch", 0.55, 60, semis=-3), (band("a_air02", 0.5, 200, 4000, semis=-4), 0, -4),
                             (band("h_ooh", 0.4, 80, 1500, semis=-12), 0, -6)),
    "missile": lambda: sm.layer(band("e_fire04", 0.31, 300, 5000), (band("a_air03", 0.27, 700, 6000), 0, -4), (driven("e_flame", 0.3, 70), 0, -6)),
}


def shot(shape):
    return SHOT[shape]()


STRIKE = {
    "pillar": lambda: sm.layer(blast("holy"), (driven("x_cannon02", 0.8, 60), 0.0, -4)),
    "rune": lambda: sm.layer(blast("arcane"), (band("r_stones01", 0.4, 150, 3000), 0.05, -10)),
    "arrow_rain": lambda: sm.layer(*[(sm.layer(body("k_thwack", 0.15, 150), (body("b_chop", 0.12, 200), 0.0, -4),
                                                (band("a_feather", 0.2, 700, 6000), 0.01, -12)), 0.07 * i, -2.5 * i)
                                     for i in range(7)]),
    "meteor": lambda: sm.layer(blast("fire"), (driven("x_cannon02", 0.7, 50), 0.0, -2), (band("r_cavein", 0.6, 120, 4000), 0.05, -6)),
    "lightning": lambda: sm.layer(blast("lightning"), (band("l_thunder", 0.6, 80, 2500, start=0.05), 0.08, -9)),
    "flames": lambda: sm.layer(blast("fire"), (band("e_fire04", 0.7, 250, 5000, start=0.1), 0.05, -4)),
    "thorns": lambda: sm.layer(blast("nature"), (band("n_wcrack", 0.24, 500, 6000), 0.08, -4), (band("n_wcrack", 0.24, 500, 6000, semis=-3), 0.18, -6)),
    "clap": lambda: sm.layer(driven("x_bang10", 0.6, 60), (driven("x_bang03", 0.6, 60), 0, -2), (band("a_air02", 0.5, 300, 5000), 0.0, -6),
                             (body("p_kmed", 0.4, 80), 0, -4)),
}


def strike(shape):
    return STRIKE[shape]()


GROUND = {
    "roots": lambda: sm.layer(*[(decay(band("n_wcrack", 0.24, 400, 5000, semis=-2 * (i % 2)), 0.15), 0.08 * i, -3 * (i % 2))
                                for i in range(5)], (band("n_plant", 0.5, 120, 3500), 0.0, -2), (body("k_hit06", 0.3), 0, -4)),
    "fissure": lambda: sm.layer(band("r_earth", 0.65, 80, 4000), (band("r_rockbrk", 0.6, 150, 4500), 0.02, -3), (driven("x_crunch", 0.6, 60), 0, -4)),
    "stampede": lambda: sm.layer(*[(body(pick(["t_floor10", "t_floor05", "t_floor02"], i + 1), 0.25, 80), 0.09 * i, -2 * (i % 2))
                                   for i in range(6)], (band("r_rock02", 0.5, 120, 3000), 0.05, -6)),
    "crawl_rune": lambda: sm.layer(band("q_drain", 0.5, 80, 3000, semis=-4), (band("r_stones01", 0.5, 150, 3000), 0.02, -6),
                                   (driven("q_grav", 0.4, 60), 0.0, -4)),
}


def ground(shape):
    return GROUND[shape]()


AREA = {
    "shockwave": lambda: sm.layer(driven("x_bang03", 0.6, 60), (air("a_whoosh", "w_swosh20", 0.6, semis=-4, hp=400), 0.02, -3),
                                  (body("p_kmed", 0.4, 80), 0, -4)),
    "quake": lambda: sm.layer(band("r_earth", 1.1, 70, 4000), (band("r_cavein", 1.0, 100, 4000), 0.05, -4), (driven("x_crunch", 1.0, 55), 0, -2)),
    "spin": lambda: sm.layer(air("a_slice", "w_swosh14", 0.3), (air("a_whoosh", "w_swosh11", 0.3, start=0.2), 0.15, -2),
                             (body("w_swosh20", 0.4, 150), 0.0, -2)),
    "nova": lambda: sm.layer(driven("x_expl", 0.85, 60), (band("q_fout", 0.8, 150, 4500, semis=-5), 0, -4), (driven("x_bang10", 0.5, 60), 0, -4)),
    "vortex": lambda: sm.layer(swell(band("a_air02", 0.74, 200, 4500, rev=True), 0.7), (band("q_drain", 0.74, 80, 2500, semis=-4), 0, -4)),
    "frost": lambda: sm.layer(band("i_ice", 0.6, 300, 5000), (band("i_snap", 0.6, 300, 4500), 0, -3), (body("k_hit06", 0.3), 0, -6),
                              (decay(band("i_shat4", 0.5, 800, 6000), 0.3), 0.04, -6)),
    "flames": lambda: sm.layer(driven("e_whump", 0.65, 60), (band("e_fire04", 0.68, 250, 5000), 0.0, -2), (band("e_fire03", 0.6, 600, 5000), 0.1, -8)),
    "thorns": lambda: GROUND["roots"](),
    "bloom": lambda: sm.layer(band("n_plant", 0.8, 120, 3500), (struck(band("h_chant22", 0.8, 100, 2200, semis=-3), 0.6), 0.0, -8),
                              (band("n_slime", 0.5, 120, 3000), 0.05, -8)),
    "holy_light": lambda: sm.layer(struck(band("h_chant17", 1.0, 90, 2600, semis=-5), 0.9, attack=0.02),
                                   (struck(band("h_chant22", 1.0, 90, 2400, semis=-12), 0.9, attack=0.02), 0.0, -4),
                                   (driven("x_bang10", 0.5, 60), 0, -4)),
    "rune_ring": lambda: sm.layer(band("q_fout", 0.6, 150, 4500, semis=-4), (driven("q_grav", 0.6, 130), 0, -2), (body("k_hit06", 0.35), 0, -2), (band("r_stones01", 0.4, 150, 3000), 0.05, -10)),
    "sky_bolts": lambda: sm.layer(*[(decay(band("l_zap", 0.2, 800, 6500), 0.12), 0.12 * i, -2 * i) for i in range(3)],
                                  (band("l_thunder", 0.6, 60, 2500), 0.0, -2)),
    "meteor_shower": lambda: sm.layer(*[(driven(pick(["x_expl8", "x_expl4", "x_bang03"], i + 1), 0.4, 60), 0.28 * i, -2 * (i % 2)) for i in range(4)],
                                      (band("e_fire04", 1.2, 250, 4500), 0.0, -6)),
    "sky_lightning": lambda: sm.layer(band("l_thunder", 0.62, 60, 3000), (decay(band("l_zap", 0.28, 800, 7000), 0.16), 0, -2),
                                      (band("l_strike", 0.6, 80, 5000), 0, -6)),
    "clock": lambda: sm.layer(*[(body("m_thud", 0.12, 150), 0.2 * i, -3) for i in range(4)], (band("q_drain", 0.8, 80, 2500, semis=-5), 0, -2)),
    "roar": lambda: sm.layer(driven("x_crunch", 0.7, 55, semis=-4), (band("h_ooh", 0.4, 70, 1400, semis=-14), 0.0, -2),
                             (air("a_whoosh", "w_swosh20", 0.6, semis=-5, hp=300), 0.03, -4)),
    "sweep": lambda: sm.layer(air("a_slice", "w_swosh20", 0.37), (air("a_whoosh", "w_swosh14", 0.3, semis=-3, hp=500), 0.03, -4),
                              (body("w_swosh20", 0.37, 150), 0.0, -2)),
    "chi": lambda: sm.layer(band("a_air02", 0.8, 250, 5000), (body("p_kmed", 0.4, 80), 0, -2), (band("v_breath", 0.4, 300, 3500), 0, -8)),
    "gale": lambda: sm.layer(band("a_air02", 0.68, 200, 3500), (air("a_whoosh", "w_swosh20", 0.6, hp=400), 0, -2),
                             (body("w_swosh28", 0.68, 120), 0.0, 0)),
}


def area(shape):
    return AREA[shape]()


# --- Warnings and the Super's breath -----------------------------------

def windup(length):
    """Danger heard before it lands: a gathering rumble and air pulled in, louder to its end; no pitch."""
    sec = {"s": 0.3, "m": 0.6, "l": 1.0}[length]
    rumble = band("x_crunch", sec, 60, 1500, rev=True)
    breath = band("a_air02", sec, 300, 4000, rev=True)
    return swell(sm.layer(rumble, (breath, 0.0, -6), (band("q_drain", sec, 80, 1500, semis=-6), 0.0, -8)), 1.4)


def super_start():
    """Air pulled in (a breath and a whoosh backwards), cut dead. No pitch: it rises in loudness only."""
    sec = 0.479
    inhale = band("v_breath", 0.5, 250, 4500, rev=True)
    x = sm.layer(band("a_air02", sec, 400, 5000, rev=True), (inhale, max(0.0, sec - len(inhale) / sm.SR), -2),
                 (band("w_swosh14", sec, 160, 3000, rev=True, semis=-2.5), 0.0, 3),
                 (band("x_crunch", sec, 120, 900, rev=True), 0.0, -2))
    if P()["boom"] is not None:
        y = band("q_drain", 0.3, 70, 1500, semis=-9, rev=True)
        x = sm.layer(x, (y, max(0.0, sec - len(y) / sm.SR), -10))
    return swell(x, 1.3)


def ultimate_start():
    """The big Super's longer breath: a first short pull, a second long one, the cut and near silence."""
    first = swell(sm.layer(band("v_breath", 0.5, 250, 4500, rev=True), (band("w_swosh14", 0.5, 160, 3000, rev=True), 0.0, 2)), 1.5)[:sm.n(0.22)]
    second = swell(sm.layer(band("a_air02", 0.45, 300, 5000, rev=True), (band("v_breath", 0.45, 200, 4500, rev=True), 0.0, -1),
                            (band("x_crunch", 0.45, 120, 900, rev=True), 0.0, 0),
                            (band("w_swosh20", 0.45, 160, 3000, rev=True, semis=-3), 0.0, 3)), 1.4)
    return sm.layer((first, 0.0, -4), (second, 0.3, 0))


# --- The registry ----------------------------------------------------------

def recipes():
    """id -> zero-argument function returning the raw (unleveled) sound."""
    r = {}
    for kind in TYPES:
        for t in TIERS:
            r["hit_%s_%s" % (kind, t)] = lambda k=kind, t=t: hit(k, t, 1)
        r["cast_%s" % kind] = lambda k=kind: cast(k)
        r["blast_%s" % kind] = lambda k=kind: blast(k)
    for kind in PHYSICAL:
        for t in TIERS:
            for take in range(2, HIT_TAKES[t] + 1):
                r["hit_%s_%s_%d" % (kind, t, take)] = lambda k=kind, t=t, n=take: hit(k, t, n)
    r["hit_super"] = hit_super
    r["hit_taken"] = hit_taken
    r["blast_boom"] = blast_boom
    for kind in ("debris", "embers", "shards"):
        r["aftermath_%s" % kind] = lambda k=kind: aftermath(k)
    for kind in ("flesh", "bone"):
        r["kill_%s" % kind] = lambda k=kind: kill(k)
    r["ko"] = ko
    for kind in SWING_KINDS:
        for t in TIERS:
            r["swing_%s_%s" % (kind, t)] = lambda k=kind, t=t: swing(k, t)
    for kind in ELEMENT_SWINGS:
        for t in TIERS:
            r["swing_%s_%s" % (kind, t)] = lambda k=kind, t=t: element_swing(k, t)
    r["block_ok"] = lambda: block_ok(1)
    for take in range(2, BLOCK_TAKES + 1):
        r["block_ok_%d" % take] = lambda n=take: block_ok(n)
    r["block_holy"] = lambda: block_ok(1, True)
    for look in DEFENSE_LOOKS:
        r["parry_ok_%s" % look] = lambda lk=look: parry_ok(lk)
    r["parry_perfect"] = parry_perfect
    r["deflect"] = deflect
    r["armor_clang"] = armor_clang
    r["barrier_break"] = barrier_break
    r["stagger"] = stagger
    r["bones_rise"] = bones_rise
    r["bones_broken"] = bones_broken
    for shape in PROJECTILES:
        r["shot_%s" % shape] = lambda s=shape: shot(s)
    for shape in STRIKES:
        r["strike_%s" % shape] = lambda s=shape: strike(s)
    for shape in GROUNDS:
        r["ground_%s" % shape] = lambda s=shape: ground(s)
    for shape in AREAS:
        r["area_%s" % shape] = lambda s=shape: area(s)
    for length in ("s", "m", "l"):
        r["windup_%s" % length] = lambda ln=length: windup(ln)
    r["super_start"] = super_start
    r["ultimate_start"] = ultimate_start
    return r


def _targets():
    with open(TARGETS_PATH) as f:
        return json.load(f)


def base_of(name):
    return name.rsplit("_", 1)[0] if name[-1].isdigit() and name[-2] == "_" else name


## Sounds played turned over (polarity flipped: inaudible alone). The director lays rung 4 and 5 blows from
## several sounds a few ms apart (tests/test_impact_sound.gd test_mix_climbs), and their low ends added up
## out of phase: the boom against the hit and blast, and lightning's thunder against the boom. Turned over
## they add in phase, and the climb rung 3 -> 4 -> 5 holds for every element (min 1.2 / 0.9 dB, measured on B).
FLIPPED = ("blast_boom", "blast_lightning")


def finish(name, x, target):
    """The finish every sampled sound gets: its room, crack, dark tail, low shelf, length and loudness."""
    length, db = target
    p = P()
    base = base_of(name)
    x = np.asarray(x, float)
    if p["room"] and base.startswith(ROOMED):
        x = sm.room(x, p["room"][0], p["room"][1], seed=name)
    if p["shelf"][1] and not base.startswith("swing_") and not base.endswith("_l") and not base.endswith("_m"):
        x = sm.lowshelf(x, p["shelf"][0], p["shelf"][1])
    cracked = base.startswith(CRACKED) and not base.startswith(UNCRACKED)
    if cracked:
        src = "b_sword3" if ("slash" in base or "pierce" in base) else "m_skc15"
        x = crack(x, p["crack"], src)
    if cracked or base == "blast_boom":
        x = front(dark_tail(x))
    elif base.startswith(STRUCK):
        x = front(x, 1.2)
    if name in EXACT:
        size = sm.n(length)
        x = x[-size:] if len(x) >= size else np.concatenate([np.zeros(size - len(x)), x])
        x = x.copy()
        x[:sm.n(0.004)] *= np.linspace(0, 1, sm.n(0.004))
        x[-sm.n(0.002):] *= np.linspace(1, 0, sm.n(0.002))
    else:
        x = sm.cut_tail(x, -42.0)
        cap = sm.n(length * p["length"])
        if len(x) > cap:
            x = sm.trim(x, cap / sm.SR, start=0.0, fade=0.2)
    x = sm.blow_level(x, db)
    return -x if name in FLIPPED else x


def render(name, fn=None):
    fn = fn or recipes()[name]
    return finish(name, fn(), _targets()[name])


def freeze():
    """Writes every id's length and blow loudness from today's bank (run once, before a rollout)."""
    sys.path.insert(0, os.path.dirname(HERE))
    import sound_audit as sa
    bank, rate = sa.read_bank()
    out = {}
    for name in sorted(recipes()):
        x = bank[name]
        out[name] = [round(len(x) / rate, 4), round(sa.blow_db(x, rate), 2)]
    with open(TARGETS_PATH, "w") as f:
        f.write("{\n" + ",\n".join('  "%s": [%s, %s]' % (k, v[0], v[1]) for k, v in sorted(out.items())) + "\n}\n")
    print("%d ids frozen into %s" % (len(out), TARGETS_PATH))


if __name__ == "__main__":
    if "--freeze" in sys.argv:
        freeze()
    else:
        print("\n".join(sorted(recipes())))
