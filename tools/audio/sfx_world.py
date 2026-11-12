"""The sounds of the systems that were silent, the mechanics' warnings and the
world's small one-shots (2026-11-07, "Grit and dread" like the rest, built
from the blocks in dark.py):

  sting_<rarity>        the loot summary arriving: a toll, then more of a dark choir the rarer the best piece
  quest_done, skill_learned, weapon_equip, book_open, book_page, quartermaster,
  bounty_take, bounty_paid, jewel_shuffle, tombstone_fall, tombstone_hit, tombstone_revive
  hit_taken             the thud under a hit on the player you play (the body takes it)
  cue_<mechanic>        a warning a boss's own mechanic gives before it lands (earth, bell, breath,
                        drum, flame, snuff, gavel, timber, plate), and the Barrowfields' own (BARROW:
                        the Choir's four songs and its wrong note, Knell's graves, Marrow's plume, the
                        Cartographer's ink, Morwen's five phases)
  castle_build_<family> a building raised at the castle table (the castle, 2026-11-12): wood (pegs hammered, a
                        beam set down), stone (a block ground into its bed, a heavy seat, a trowel), iron (bands
                        struck dead, a chain run out, a gate dropped); each settles on a low choir's bare fifth
  castle_goods          a cart of goods unloaded at the stores: wheels, sacks and logs dropped, a stone set down
  castle_oath           a fighter sworn on the roll: one low sung note, like a word, and a seal pressed in wax
  castle_door           the keep's great oak door: the latch, a low groan of the hinge, the door shutting
  amb_<thing>           one-shots of things already drawn: torch, forge, crow, frog, rat, drip, and a camp's work (stir, dice, drum, chant, fuse, pig, howl, dig) and the other lands (ember, bones, wyrm)

sfx_lib.recipes() adds them. Nothing here is a chip voice; none rises in pitch.
"""
import numpy as np

import synth as s
import synth32 as s32
import dark as dk
import sfx_lib as lib

STING_RARITIES = ["normal", "uncommon", "rare", "unique"]
CUES = ["earth", "bell", "breath", "drum", "flame", "snuff", "gavel", "timber", "plate"]
AMBIENT = ["torch", "forge", "crow", "frog", "rat", "drip", "stir", "dice", "drum", "chant", "fuse", "pig", "howl", "dig", "ember", "bones", "wyrm"]


def _toll(f, sec=1.0, gain=1.0):
    """A bell struck once: inharmonic partials that fall a little, a body under them."""
    return dk.mix(dk.resonator(f, sec, ratios=(1.0, 2.0, 2.76, 5.4), taus=(0.7, 0.4, 0.3, 0.15), drop=0.998) * 0.35 * gain,
                  (dk.body(f / 2, f / 3, 0.25, tau=0.08) * 0.6 * gain, 0, 1),
                  (dk.crunch(0.02, 800, dk.TOP, 0.004) * 0.4 * gain, 0, 1))


def _timp(f, sec=0.8, vel=1.0):
    return np.asarray(s32.timpani(f, sec, vel))


def _clink(f, sec=0.12, gain=0.2):
    return dk.resonator(f, sec, ratios=(1.0, 2.31, 3.6), taus=(sec, sec * 0.6, sec * 0.4), drop=0.998) * gain


# --- The loot summary's stings ------------------------------------------

def sting(rarity):
    """A toll for what was won, and the rarer the best piece, the more dark
    choir and drum come after it. The boss unique is the biggest sound in
    the game outside a fight: a deep double toll, a wide choir, a drum and a
    long hall."""
    if rarity == "normal":
        x, db = dk.mix(_toll(196, 0.7, 0.8), (_clink(1020), 0.1, 1), (_clink(880), 0.17, 1)), -16.0
    elif rarity == "uncommon":
        x, db = dk.room(dk.mix(_toll(174.6, 1.0), (lib._choir((146.8, 174.6), 0.5) * 0.4, 0.12, 1), (_clink(1150), 0.2, 1)), dk.RT * 0.4, dk.WET * 0.6), -15.0
    elif rarity == "rare":
        x = dk.mix(_toll(146.8, 1.4), (_timp(73.4, 0.7, 0.9) * 0.6, 0.0, 1), (lib._choir((110.0, 146.8, 174.6, 220.0), 0.9) * 0.5, 0.15, 1),
                   (_clink(1020), 0.3, 1), (_clink(1230), 0.4, 1))
        x, db = dk.room(x, dk.RT * 0.7, dk.WET), -14.0
    elif rarity == "unique":
        x = dk.mix(_toll(98.0, 2.0), (_toll(98.0 * 1.5, 1.6, 0.8), 0.7, 1),
                   (_timp(55.0, 1.0, 1.0) * 0.8, 0.0, 1), (_timp(55.0, 1.0, 1.0) * 0.8, 0.7, 1),
                   (lib._choir((73.4, 110.0, 146.8, 185.0, 220.0, 293.7), 1.8) * 0.6, 0.3, 1),
                   (dk.rumble(1.6) * 0.5, 0.0, 1), (dk.body(110, 40, 0.6, dk.DRIVE + 1, tau=0.25), 0.7, 0.9),
                   (_clink(1020), 1.1, 1), (_clink(1230), 1.2, 1), (_clink(1380), 1.32, 1))
        x, db = dk.room(x, dk.RT * 1.6, dk.WET * 1.3), -12.5
    else:
        raise KeyError(rarity)
    return dk.level(x, db)


# --- Systems --------------------------------------------------------------

def quest_done():
    """A seal pressed into wax, a bell, and a bare, hard-won third in the choir."""
    stamp = dk.mix(dk.body(150, 80, 0.14, tau=0.04), (dk.crunch(0.03, 700, 2800, 0.006) * 0.7, 0, 1), (dk.thud(0.08, 380) * 0.6, 0, 1))
    x = dk.mix(stamp, (_toll(220, 0.9, 0.7), 0.12, 1), (lib._choir((146.8, 185.0), 0.7) * 0.4, 0.3, 1))
    return dk.level(dk.room(x, dk.RT * 0.5, dk.WET * 0.7), -15.0)


def skill_learned():
    """A rune taking hold: an arcane drone swelling, a struck iron ring and a
    low choir. It settles, it does not climb."""
    x = dk.mix(lib.element("arcane", 1.0) * 0.6, (dk.resonator(330, 1.0, ratios=(1.0, 1.41, 2.13, 2.97), taus=(0.6, 0.4, 0.25, 0.15), drop=0.97) * 0.12, 0.35, 1),
               (lib._choir((110.0, 164.8), 0.7) * 0.4, 0.4, 1), (dk.body(160, 70, 0.3, tau=0.1) * 0.7, 0.45, 1))
    return dk.level(dk.room(x, dk.RT * 0.6, dk.WET * 0.8), -15.0)


def weapon_equip():
    """A weapon taken off the rack: a steel scrape, a ring, wood knocked."""
    x = dk.mix(dk.swish(0.14, 2200, 900, 0.5) * 0.7, (_clink(420, 0.25, 0.25), 0.1, 1), (dk.body(220, 130, 0.08, 1.4, tau=0.025) * 0.7, 0.12, 1),
               (dk.thud(0.06, 450) * 0.5, 0.12, 1))
    return dk.level(x, -16.0)


def book_open():
    """The big book's cover coming open: leather and wood thudding, a long
    page, a breath of dust."""
    x = dk.mix(dk.body(130, 70, 0.22, tau=0.07), (dk.thud(0.14, 400) * 0.8, 0, 1), (dk.swish(0.35, 1500, 500, 0.4) * 0.5, 0.1, 1),
               (dk.crunch(0.03, 600, 2000, 0.006) * 0.5, 0.42, 1))
    return dk.level(x, -16.0)


def book_page():
    return dk.level(dk.mix(dk.swish(0.1, 2400, 800, 0.4), (dk.thud(0.03, 450) * 0.3, 0.07, 1)), -21.0)


def quartermaster():
    """A satchel opened and restocked: leather rustling, glass knocked
    against glass, a couple of coins."""
    rustle = dk.bp(dk.noise(0.3), 300, 1800) * (0.5 + 0.5 * np.sin(2 * np.pi * 11 * dk.t(0.3))) * lib._swell(0.3, 0.4) * 1.2
    x = dk.mix(rustle, (_clink(820, 0.14, 0.2), 0.2, 1), (_clink(760, 0.14, 0.2), 0.3, 1), (_clink(1020, 0.12, 0.15), 0.4, 1),
               (_clink(900, 0.12, 0.15), 0.46, 1), (dk.thud(0.06, 350) * 0.4, 0.2, 1))
    return dk.level(x, -16.0)


def bounty_take():
    """A notice pulled off the board: paper crushed and a nail's thunk."""
    x = dk.mix(dk.crunch(0.1, 900, 3000, 0.04) * 0.8, (dk.body(210, 130, 0.07, tau=0.02) * 0.8, 0.08, 1), (dk.thud(0.05, 420) * 0.5, 0.08, 1))
    return dk.level(x, -17.0)


def bounty_paid():
    """A job paid: the stamp, then coins spilled into a palm."""
    coins = [(_clink(f, 0.1, 0.18), 0.14 + 0.06 * k, 1) for k, f in enumerate((1150, 1080, 1020, 960, 880))]
    x = dk.mix(dk.body(150, 80, 0.12, tau=0.04) * 0.8, (dk.crunch(0.03, 700, 2800, 0.006) * 0.6, 0, 1), *coins, (_toll(165, 0.7, 0.5), 0.0, 1))
    return dk.level(dk.room(x, dk.RT * 0.4, dk.WET * 0.6), -15.0)


def jewel_shuffle():
    """Stones tumbled in a cup and dropped on the anvil."""
    rng = np.random.default_rng(7)
    stones = [(_clink(float(rng.integers(1300, 2300)), 0.06, 0.16), 0.03 * k + float(rng.random()) * 0.012, 1) for k in range(10)]
    x = dk.mix(dk.bp(dk.noise(0.3), 400, 2600) * lib._swell(0.3, 0.5) * 0.5, *stones, (dk.body(200, 120, 0.12, tau=0.04) * 0.7, 0.3, 1))
    return dk.level(x, -17.0)


def tombstone_fall():
    """A slab of stone settling over a fallen fighter: a deep thud, a grinding
    rumble, then bones shifting under it."""
    bones = [(dk.resonator(900 + 80 * (k % 3), 0.05, ratios=(1.0, 2.2), taus=(0.05, 0.03), drop=0.97) * 0.1, 0.35 + 0.05 * k, 1) for k in range(5)]
    x = dk.mix(dk.body(110, 45, 0.7, dk.DRIVE + 1, tau=0.25), (dk.crunch(0.07, 600, 2600, 0.02), 0, 0.7), (dk.rumble(1.0), 0.02, 0.8),
               (dk.thud(0.4, 320), 0, 0.7), *bones)
    return dk.level(dk.room(x, dk.RT * 0.7, dk.WET), -13.0)


def tombstone_hit():
    """A chip of stone: a crack and a short low knock."""
    x = dk.mix(dk.crunch(0.06, 800, 3500, 0.012), (dk.body(170, 90, 0.14, tau=0.04), 0, 1), (dk.resonator(260, 0.2, ratios=(1.0, 2.3, 4.1), taus=(0.2, 0.1, 0.05), drop=0.98) * 0.12, 0, 1))
    return dk.level(x, -15.0)


def tombstone_revive():
    """A fighter pulled back: the slab breaking, a choir lifting out of the
    rumble, the bones' clatter."""
    x = dk.mix(dk.crunch(0.1, 600, 3000, 0.03), (dk.body(160, 60, 0.4, tau=0.15), 0, 1), (dk.rumble(0.8), 0, 0.7),
               (lib._choir((110.0, 146.8, 185.0), 0.8) * 0.5, 0.25, 1))
    return dk.level(dk.room(x, dk.RT * 0.6, dk.WET), -14.0)


def hit_taken():
    """What the player you play feels when hit: the blow lands in the chest,
    a low thud, a short rumble and a breath out. Played with the hit's own
    sound, louder the bigger the share of Health."""
    breath = dk.lp(dk.noise(0.25), 700) * dk.env_dec(0.25, 0.08, 0.02) * 0.5
    x = dk.mix(dk.body(210, 80, 0.4, dk.DRIVE, tau=0.1), (dk.thud(0.25, 420), 0, 1.0), (dk.crunch(0.04, 700, 2600, 0.008), 0, 0.7),
               (dk.rumble(0.5, 200), 0, 0.5), (breath, 0.05, 1), (dk.sub(70, 40, 0.35), 0, 0.15))
    return dk.level(dk.punch(x), -12.0)


# --- Warnings: what a boss's own mechanic sounds like before it lands ------

def cue(kind):
    """Each is 1 to 1.5 seconds of rising tension, and, like windup(), does
    not climb in pitch. They are mixed over the music, so they live in the
    body band."""
    if kind == "earth":
        # The ground swelling: a rumble thickening, cracks, a drone under it.
        d = 1.3
        tt = dk.t(d)
        rum = dk.bp(dk.noise(d), 40, 170) * (tt / d) ** 1.5 * 3.0
        drone = dk.sat(np.sin(2 * np.pi * 49 * tt) + 0.5 * np.sin(2 * np.pi * 73.5 * tt), 2.0) * (tt / d) ** 1.3 * 0.5
        cracks = [(dk.crunch(0.05, 500, 2400, 0.01) * 0.6, 0.45 + 0.22 * k, 1) for k in range(4)]
        x, db = dk.mix(rum, drone, *cracks), -13.0
    elif kind == "bell":
        x, db = dk.room(dk.mix(_toll(98.0, 1.6), (_toll(98.0, 1.2, 0.5), 0.8, 1)), dk.RT * 0.6, dk.WET), -13.0
    elif kind == "breath":
        d = 1.0
        tt = dk.t(d)
        drawn = dk.swish(d, 300, 1100, 0.9, q=0.2) * 0.9
        growl = dk.throat(78, 62, d, ((400, 750), (480, 800)), 0.5, 0.15, 2.0) * (tt / d) ** 1.4 * 0.7
        x, db = drawn + growl, -13.0
    elif kind == "drum":
        hits = [(dk.mix(dk.body(f, f * 0.55, 0.3, dk.DRIVE, tau=0.1) * g, (dk.crunch(0.03, 600, 2200, 0.006) * 0.4, 0, 1)), t0, 1)
                for f, g, t0 in ((105, 0.7, 0.0), (100, 0.85, 0.28), (95, 1.0, 0.56))]
        x, db = dk.room(dk.mix(*hits, (dk.rumble(0.9) * 0.4, 0.5, 1)), dk.RT * 0.5, dk.WET), -12.0
    elif kind == "flame":
        d = 1.0
        x, db = dk.mix(lib.element("fire", d) * 0.9, dk.swish(d, 500, 1600, 0.85, q=0.2) * 0.5, (dk.body(90, 55, 0.4, tau=0.15) * 0.5, 0.55, 1)), -13.0
    elif kind == "snuff":
        # A flame guttering out: a hiss falling away and a soft thump of air.
        d = 0.9
        hiss = dk.lp(dk.hp(dk.noise(d), 1800), 5000) * dk.env_dec(d, 0.25, 0.01) * 1.2
        x, db = dk.mix(hiss, (dk.body(120, 70, 0.25, tau=0.08) * 0.8, 0, 1), (dk.thud(0.12, 350) * 0.5, 0, 1)), -15.0
    elif kind == "gavel":
        knock = lambda: dk.mix(dk.body(260, 150, 0.1, 1.6, tau=0.03), (dk.crunch(0.03, 900, 3000, 0.006) * 0.7, 0, 1))
        x, db = dk.room(dk.mix(knock(), (knock(), 0.16, 1), (_toll(110, 1.0, 0.8), 0.34, 1)), dk.RT * 0.5, dk.WET), -13.0
    elif kind == "timber":
        # A heavy wooden throne straining: groans swelling, wheels, a crack.
        d = 1.4
        tt = dk.t(d)
        groans = [(dk.resonator(90 + 14 * k, 0.4, ratios=(1.0, 2.3, 3.7), taus=(0.4, 0.25, 0.15), drop=0.9) * 0.3, 0.1 + 0.28 * k, 1) for k in range(4)]
        creak = dk.bp(dk.noise(d), 200, 1400) * (0.5 + 0.5 * np.sin(2 * np.pi * 9 * tt)) * (tt / d) ** 1.4 * 0.9
        x, db = dk.mix(creak, *groans, (dk.rumble(1.0, 120) * 0.5, 0.3, 1)), -13.0
    elif kind == "plate":
        x, db = dk.mix(dk.crunch(0.012, 1200, 3500, 0.003), (_clink(700, 0.12, 0.3), 0.01, 1), (dk.body(260, 200, 0.05, 1.3, tau=0.015) * 0.7, 0, 1)), -16.0
    else:
        raise KeyError(kind)
    x = np.asarray(x, float)
    # A warning stops dead as the blow comes (the blow is its own sound), except the bell, which rings on.
    if kind not in ("bell", "gavel", "snuff", "plate", "drum"):
        x[-dk.n(0.02):] *= np.linspace(1, 0, dk.n(0.02))
    return dk.level(x, db)


# --- The Barrowfields' own cues (2026-11-11, polish round 6) ----------------
#
# Each field boss and each of Morwen's phases has a sound of its own, tuned to
# the land's key (F#: the graveyard's phrygian, Morwen's aeolian) and in the
# family of its signature, the grave glass (wet glass, two tones beating,
# swelling out of nothing). Short and dry, no room: a warning stops dead,
# nothing rings like a bell, no long tolls (Ricardo, 2026-11-11). Voices are
# throats (formant-weighted harmonics and breath), never oscillators.

F2, G2, A2, C3, D3, F3, G3, A3, C4 = 92.5, 98.0, 110.0, 138.6, 146.8, 185.0, 196.0, 220.0, 277.2   # F# phrygian: F#, G, A, C#, D

# Vowels as (first formant, second formant), Hz.
VOWEL_A = (700, 1150)
VOWEL_EE = (300, 2100)
VOWEL_OO = (320, 780)
VOWEL_OH = (460, 820)
VOWEL_UH = (560, 1000)


def _sung(f0, f1, sec, vowel, attack=0.02, release=0.08, rasp=0.15, breath=0.25, drive=1.4):
    """A sung or barked syllable: true harmonics of a falling (never rising)
    note weighted by two formants, breath on top, a fast attack and a dead
    stop. The voice of the Hollow Choir and the Queen."""
    assert f1 <= f0, "harm falls, never rises"
    tt = dk.t(sec)
    ph = dk.glide_phase(f0, f1, sec, 1.0)
    fa, fb = vowel
    out = 0.0
    for k in range(1, 30):
        hz = f0 * k
        if hz > 3600:
            break
        w = np.exp(-((hz - fa) / (fa * 0.35)) ** 2) + 0.6 * np.exp(-((hz - fb) / (fb * 0.25)) ** 2) + 0.5 / k ** 1.5
        out = out + w * np.sin(k * ph + 0.7 * k)
    out = out * (1 - rasp) + dk.bp(dk.noise(sec), fa * 0.7, fb * 1.2) * rasp * 2.0
    out = out + dk.bp(dk.noise(sec), 1200, dk.TOP) * breath * 0.6
    shape = np.minimum(1.0, tt / max(attack, 1e-4)) * np.minimum(1.0, (sec - tt) / max(release, 1e-4))
    return dk.sat(out * shape * 0.5, drive)


def _glass(f, sec, beat=1.0022, swell=0.25):
    """The grave glass, cut short: two tones a hair apart swelling out of
    nothing, true harmonics only (in tune, never a bell)."""
    tt = dk.t(sec)
    out = 0.0
    for k, g in ((1, 1.0), (2, 0.42), (3, 0.2), (4, 0.09)):
        out = out + g * (np.sin(2 * np.pi * f * k * tt + 0.13 * k) + np.sin(2 * np.pi * f * k * beat * tt + 0.41 * k)) * 0.5
    rub = dk.bp(dk.noise(sec), 1400, dk.TOP) * 0.04
    shape = np.minimum(1.0, tt / max(swell, 1e-3)) ** 1.5
    return dk.lp(out + rub, 2600) * shape


def _dead_stop(x, sec=0.015):
    x = np.asarray(x, float).copy()
    k = min(len(x), dk.n(sec))
    x[-k:] *= np.linspace(1, 0, k)
    return x


def _knock(f, sec=0.12, gain=1.0):
    """A dry knock of wood or bone: a short driven body and a crunch, no ring."""
    return dk.mix(dk.body(f, f * 0.6, sec, 1.8, tau=sec * 0.25) * gain, (dk.crunch(0.025, 700, 2600, 0.005) * 0.6 * gain, 0, 1))


def _bones(count, span, lo=900, hi=2800, gain=0.5, seed_gap=None):
    """Bones clattering: short band-limited cracks with small bone bodies, spread over `span` seconds."""
    parts = []
    for k in range(count):
        at = span * (k / max(count - 1, 1)) ** 0.8
        g = gain * (0.55 + 0.45 * float(s._rng.random()))
        parts.append((dk.mix(dk.crunch(0.02, lo, hi, 0.004), (dk.body(330 + 40 * (k % 4), 230, 0.04, 1.4, tau=0.01) * 0.35, 0, 1)) * g, at, 1))
    return dk.mix(*parts)


BARROW = ["song_melee", "song_ranged", "song_magic", "song_holy", "song_wrong",
          "grave_open", "grave_stir", "grave_rise", "grave_filled",
          "plume_arm", "plume_riposte", "ink_light", "ink_burn",
          "morwen_clock", "morwen_court", "morwen_veil", "morwen_weep", "morwen_crown"]


def barrow(kind):
    """One Barrowfields cue (`cue_<kind>`); see docs/design/audio.md, the
    Barrowfields' cues, for when each plays."""
    # --- The Hollow Choir: the song about to be sung names the kind of hit that hurts. Four shapes an ear
    #     tells apart: two barks (Melee), a hiss and a thin cry (Ranged), a held hum over glass (Magic), an open chord (Holy).
    if kind == "song_melee":
        bark = lambda f: dk.mix(_sung(f, f * 0.94, 0.16, VOWEL_A, 0.006, 0.04, rasp=0.3, drive=2.2),
                                (dk.body(F3, G2 * 1.2, 0.14, dk.DRIVE, tau=0.05) * 1.1, 0, 1), (dk.crunch(0.02, 600, 2200, 0.005) * 0.4, 0, 1))
        x, db = dk.mix(bark(F2 * 2), (bark(F2 * 2 * 0.94), 0.2, 1)), -13.0
    elif kind == "song_ranged":
        hiss = dk.bp(dk.noise(0.12), 1800, dk.TOP) * dk.env_dec(0.12, 0.05, 0.002) * 1.4
        cry = _sung(C3 * 2, C3 * 2 * 0.94, 0.3, VOWEL_EE, 0.012, 0.05, rasp=0.2, breath=0.35)
        x, db = dk.mix(hiss, (cry, 0.07, 1), (dk.body(170, 120, 0.06, 1.5, tau=0.015) * 0.4, 0.07, 1)), -14.0
    elif kind == "song_magic":
        hum = _sung(A2, A2 * 0.98, 0.5, VOWEL_OO, 0.06, 0.04, rasp=0.08, breath=0.1)
        glass = _glass(A3, 0.5, beat=1.006, swell=0.3) * 0.5
        x, db = dk.mix(hum, glass, (dk.rumble(0.4, 160) * 0.25, 0, 1)), -14.0
    elif kind == "song_holy":
        sec = 0.48
        chord = dk.mix(*[(_sung(f, f, sec, VOWEL_OH, 0.03, 0.04, rasp=0.06, breath=0.12) * g, 0, 1)
                         for f, g in ((F2, 1.0), (C3, 0.8), (F3, 0.55))])
        x, db = dk.mix(chord, (_knock(120, 0.1, 0.5), 0, 1)), -14.0
    elif kind == "song_wrong":
        # Sung back: a sour minor second sliding down, the Choir drinking the hit.
        sec = 0.4
        sour = dk.mix(_sung(F3, F3 * 0.94, sec, VOWEL_UH, 0.01, 0.06, rasp=0.25),
                      (_sung(G3, G3 * 0.94, sec, VOWEL_UH, 0.01, 0.06, rasp=0.25) * 0.8, 0, 1))
        x, db = dk.mix(sour, (dk.swish(sec, 1400, 300, 0.2, q=0.2) * 0.4, 0, 1)), -15.0
    # --- Knell: a grave opens, the dead stir under it, a Champion rises; or the party fills it.
    elif kind == "grave_open":
        bite = dk.mix(dk.crunch(0.06, 300, 1800, 0.014) * 1.0, (dk.body(220, 140, 0.1, 1.8, tau=0.03) * 0.8, 0, 1))
        sec = 0.45
        tt = dk.t(sec)
        scrape = dk.bp(dk.noise(sec), 180, 900) * (0.6 + 0.4 * np.sin(2 * np.pi * 13 * tt)) * dk.env_dec(sec, 0.2, 0.02) * 1.6
        x, db = dk.mix(bite, (scrape, 0.08, 1), (dk.body(F3, C3, 0.3, 2.0, tau=0.1) * 0.6, 0.1, 1)), -13.0
    elif kind == "grave_stir":
        # Bones scrabbling under the earth, quicker and nearer: the warning before the rise.
        sec = 0.65
        tt = dk.t(sec)
        rum = dk.bp(dk.noise(sec), 120, 420) * (tt / sec) ** 1.4 * 1.6
        taps = [(dk.lp(dk.crunch(0.02, 400, 1600, 0.004), 1400) * (0.3 + 0.7 * (k / 9)), 0.6 * (k / 9) ** 0.7, 1) for k in range(10)]
        x, db = _dead_stop(dk.mix(rum, *taps, (dk.body(F3, F3 * 0.8, sec, 1.6, tau=sec) * (tt / sec) * 0.4, 0, 1))), -13.0
    elif kind == "grave_rise":
        x = dk.mix(dk.thud(0.25, 500), (dk.crunch(0.05, 400, 2400, 0.012), 0, 1), (dk.body(200, 95, 0.3, dk.DRIVE, tau=0.08), 0, 1),
                   (_bones(6, 0.22, gain=0.45), 0.04, 1), (dk.throat(80, 62, 0.35, ((420, 760), (380, 700)), 0.5, 0.2, 2.0) * 0.5, 0.06, 1))
        x, db = dk.punch(x), -12.0
    elif kind == "grave_filled":
        # Done: packed earth slammed shut and one short bright, driven note (a reward, under a third of a second).
        note = dk.sat(_glass(F3 * 2, 0.18, swell=0.004) * dk.env_dec(0.18, 0.06, 0.002) * 3.0, 2.5)
        x = dk.mix(dk.thud(0.14, 450), (dk.crunch(0.02, 1200, dk.TOP, 0.004) * 0.8, 0, 1), (note * 0.7, 0, 1))
        x, db = dk.punch(x), -14.0
    # --- Sir Marrow-and-Wren: the plume settles on the kind you used (now a repeat is punished), then the riposte.
    elif kind == "plume_arm":
        flick = dk.swish(0.16, 2600, 700, 0.3, q=0.3) * 1.2
        sec = 0.22
        draw = dk.bp(dk.noise(sec), 1500, dk.TOP) * dk.env_dec(sec, 0.08, 0.01) * 0.5
        x, db = dk.mix(flick, (draw, 0.1, 1), (_knock(D3 * 2, 0.06, 0.4), 0.12, 1)), -16.0
    elif kind == "plume_riposte":
        x = dk.mix(dk.crunch(0.03, 1500, dk.TOP, 0.006) * 1.2, (dk.swish(0.12, 2400, 900, 0.15, q=0.3) * 0.6, 0.02, 1),
                   (dk.body(230, 110, 0.2, dk.DRIVE, tau=0.05), 0.035, 1), (dk.thud(0.12, 420) * 0.8, 0.035, 1),
                   (dk.crunch(0.02, 900, 2600, 0.004) * 0.6, 0.035, 1))
        x, db = dk.punch(x), -12.0
    # --- The Bone Cartographer: the next map is inked (a quill racing over a glass minor second), then it burns.
    elif kind == "ink_light":
        sec = 0.6
        tt = dk.t(sec)
        quill = dk.bp(dk.noise(sec), 1100, dk.TOP) * (np.sin(2 * np.pi * 17 * tt) > 0.2) * dk.env_dec(sec, 0.5, 0.02) * 0.6
        glass = dk.mix(_glass(F3, sec, swell=0.5), (_glass(G3, sec, swell=0.5) * 0.7, 0, 1))
        x, db = _dead_stop(dk.mix(quill, glass * 0.7, (dk.body(F2, F2, sec, 1.4, tau=sec) * (tt / sec) * 0.35, 0, 1))), -14.0
    elif kind == "ink_burn":
        sec = 0.45
        whoomph = dk.bp(dk.noise(sec), 140, 800) * dk.env_dec(sec, 0.12, 0.012) * 2.2
        x = dk.mix(whoomph, (dk.body(190, 100, 0.3, dk.DRIVE, tau=0.08), 0, 1), (lib.element("fire", 0.4) * 0.35, 0.02, 1),
                   (dk.crunch(0.03, 800, 2600, 0.006) * 0.6, 0, 1))
        x, db = dk.punch(x), -13.0
    # --- Morwen, the Hollow Queen: one cue a phase, at its start and whenever its own mechanic is called.
    elif kind == "morwen_clock":
        # The clock hand steps an hour: tick, the bone teeth of its wheel, tock; the glass under it.
        x = dk.mix(_knock(D3 * 2, 0.12, 1.4), (_bones(5, 0.18, 600, 2000, 0.3), 0.08, 1), (_knock(A2 * 2, 0.16, 1.6), 0.3, 1),
                   (_glass(F2 * 2, 0.46, swell=0.3) * 0.15, 0, 1))
        x, db = _dead_stop(x), -13.0
    elif kind == "morwen_court":
        # The Court rises: bones snapping together and a low closed hum, one stamp.
        hum = dk.mix(*[(_sung(f, f, 0.42, VOWEL_OO, 0.06, 0.05, rasp=0.1, breath=0.1) * g, 0.15, 1) for f, g in ((F2, 1.0), (C3, 0.7))])
        x = dk.mix(_bones(9, 0.22, gain=0.6), hum, (_knock(130, 0.2, 1.4), 0.24, 1))
        x, db = _dead_stop(x), -13.0
    elif kind == "morwen_veil":
        # The Black Veil: a breath drawn through teeth, cloth falling heavy, the glass snuffed.
        sec = 0.45
        tt = dk.t(sec)
        inhale = dk.bp(dk.noise(0.3), 900, dk.TOP) * (dk.t(0.3) / 0.3) ** 2 * 0.8
        snuffed = _glass(C3 * 2, sec, swell=0.05) * np.exp(-tt / 0.12) * 0.6
        x = dk.mix(inhale, (dk.swish(0.3, 1200, 160, 0.25, q=0.4) * 1.2, 0.22, 1), (dk.body(F3, G2 * 1.2, 0.3, 2.0, tau=0.1) * 0.8, 0.26, 1),
                   (snuffed, 0.26, 1))
        x, db = _dead_stop(x), -14.0
    elif kind == "morwen_weep":
        # The Weeping: a sob falling, ash hissing down after it.
        sob = dk.mix(_sung(C4, A3 * 0.98, 0.22, VOWEL_OH, 0.015, 0.03, rasp=0.35, breath=0.4),
                     (_sung(A3, F3, 0.3, VOWEL_UH, 0.02, 0.06, rasp=0.35, breath=0.4), 0.2, 1))
        ash = dk.swish(0.4, 2400, 400, 0.4, q=0.2) * 0.5
        x, db = _dead_stop(dk.mix(sob, (ash, 0.15, 1), (dk.body(F2 * 2, F2, 0.2, 1.6, tau=0.06) * 0.4, 0.2, 1))), -14.0
    elif kind == "morwen_crown":
        # The Hollow Crown: a skull cracked, then the Court's minor chord sung once and the glass, cut dead.
        sec = 0.55
        chord = dk.mix(*[(_sung(f, f, sec, VOWEL_OH, 0.02, 0.04, rasp=0.1, breath=0.15) * g, 0, 1)
                         for f, g in ((F2, 1.0), (A2, 0.75), (C3, 0.7), (F3, 0.4))])
        x = dk.mix(dk.crunch(0.05, 500, 2800, 0.01), (dk.body(160, 80, 0.35, dk.DRIVE, tau=0.12), 0, 1), (dk.thud(0.2, 450), 0, 1),
                   (chord, 0.08, 1), (_glass(F3, sec, swell=0.2) * 0.3, 0.08, 1))
        x, db = _dead_stop(dk.punch(x)), -12.5
    else:
        raise KeyError(kind)
    return dk.level(x, db)


# --- One-shots from things already drawn ---------------------------------

def ambient(kind):
    """Small sounds of the world, quiet by themselves; the scene places and
    distance-fades them (AmbienceEmitters)."""
    if kind == "torch":
        rng = np.random.default_rng(3)
        pops = [(dk.crunch(0.015, 1500, 4000, 0.003) * float(0.3 + 0.7 * rng.random()), float(rng.random()) * 0.4, 1) for _ in range(5)]
        x, db = dk.mix(dk.bp(dk.noise(0.5), 200, 1200) * dk.env_dec(0.5, 0.18, 0.03) * 0.5, *pops), -24.0
    elif kind == "forge":
        # A hammer on an anvil far off, then the quench's hiss.
        x, db = dk.mix(dk.body(200, 130, 0.1, 1.5, tau=0.03) * 0.8, (_clink(520, 0.5, 0.35), 0, 1), (dk.crunch(0.02, 900, 3200, 0.004) * 0.6, 0, 1),
                       (dk.lp(dk.hp(dk.noise(0.5), 2000), 5000) * dk.env_dec(0.5, 0.15, 0.1) * 0.5, 0.25, 1)), -20.0
    elif kind == "crow":
        caw = lambda f0, d: dk.throat(f0, f0 * 0.75, d, ((650, 1250), (520, 1000)), 0.55, 0.3, 2.2)
        x, db = dk.mix(caw(330, 0.28), (caw(310, 0.3), 0.36, 1)), -21.0
    elif kind == "frog":
        croak = lambda: dk.throat(135, 100, 0.12, ((420, 900), (380, 800)), 0.3, 0.1, 2.0)
        x, db = dk.mix(croak(), (croak(), 0.17, 1)), -23.0
    elif kind == "rat":
        x, db = dk.mix(*[(dk.crunch(0.012, 2500, 5500, 0.003) * (0.4 + 0.15 * (k % 3)), 0.035 * k, 1) for k in range(8)]), -26.0
    elif kind == "drip":
        x, db = dk.room(dk.mix(_clink(1250, 0.2, 0.3), (dk.body(300, 200, 0.04, 1.3, tau=0.01) * 0.3, 0, 1)), dk.RT * 0.8, dk.WET * 1.2), -24.0
    elif kind == "stir":
        # A ladle knocking an iron pot, a slow bubble under it.
        bub = [(dk.body(150 + 40 * k, 90, 0.07, 1.2, tau=0.02) * 0.35, 0.12 + 0.19 * k, 1) for k in range(3)]
        x, db = dk.mix((_clink(430, 0.25, 0.3), 0, 1), *bub), -24.0
    elif kind == "dice":
        rng = np.random.default_rng(5)
        x, db = dk.mix(*[(dk.crunch(0.02, 900, 3500, 0.004) * float(0.3 + 0.6 * rng.random()), 0.06 * k ** 1.4, 1) for k in range(6)]), -24.0
    elif kind == "drum":
        x, db = dk.mix(dk.body(75, 48, 0.5, 1.4, tau=0.12) * 0.9, (dk.crunch(0.02, 200, 900, 0.005) * 0.4, 0, 1)), -21.0
    elif kind == "chant":
        x, db = lib._choir([98.0, 147.0], 1.6, 0.7), -27.0
    elif kind == "fuse":
        x, db = dk.lp(dk.hp(dk.noise(0.7), 1500), 6500) * dk.env_dec(0.7, 0.4, 0.15) * 0.5, -26.0
    elif kind == "pig":
        gr = lambda f0, d: dk.throat(f0, f0 * 0.8, d, ((300, 800), (260, 700)), 0.5, 0.3, 2.0)
        x, db = dk.mix(gr(110, 0.22), (gr(120, 0.18), 0.28, 1)), -22.0
    elif kind == "howl":
        x, db = dk.throat(260, 340, 1.4, ((500, 1100), (450, 900)), 0.45, 0.35, 1.6) * dk.env_dec(1.4, 0.9, 0.3), -26.0
    elif kind == "dig":
        x, db = dk.mix(dk.crunch(0.06, 300, 1800, 0.012) * 0.8, (dk.body(110, 70, 0.08, 1.3, tau=0.02) * 0.5, 0.02, 1)), -24.0
    elif kind == "ember":
        rng = np.random.default_rng(7)
        x, db = dk.mix(*[(dk.crunch(0.01, 1200, 3800, 0.003) * float(0.3 + 0.7 * rng.random()), float(rng.random()) * 0.3, 1) for _ in range(3)],
                       (dk.lp(dk.noise(0.5), 500) * dk.env_dec(0.5, 0.2, 0.05) * 0.3, 0, 1)), -25.0
    elif kind == "bones":
        x, db = dk.mix(*[(_clink(900 + 260 * k, 0.07, 0.3), 0.045 * k, 1) for k in range(5)]), -26.0
    elif kind == "wyrm":
        x, db = dk.throat(70, 55, 1.6, ((220, 600), (180, 500)), 0.6, 0.3, 1.4) * dk.env_dec(1.6, 1.0, 0.4), -26.0
    else:
        raise KeyError(kind)
    return dk.level(x, db)


def boss_warn():
    """The Deep's sand clock running out (dungeon.gd plays it once; it had no recipe): two low war-drum
    blows, the second heavier, and the ground answering. Short and dry so the bank can afford it."""
    hits = [(dk.mix(dk.body(f, f * 0.55, 0.26, dk.DRIVE, tau=0.08) * g, (dk.crunch(0.03, 600, 2200, 0.006) * 0.4, 0, 1)), t0, 1)
            for f, g, t0 in ((100, 0.8, 0.0), (90, 1.0, 0.22))]
    return dk.level(dk.mix(*hits, (dk.rumble(0.25) * 0.4, 0.22, 1)), -13.0, -36.0)


# --- The castle (step 1, 2026-11-12): the throne room's stations -------------

CASTLE_BUILDS = ["wood", "stone", "iron"]


def _settle(sec=1.1, gain=0.35):
    """The end of a build: a low choir's bare fifth on D, held, then let go (no third: work, not a reward)."""
    return lib._choir((73.4, 110.0), sec, 0.5) * gain


def castle_build(family):
    if family == "wood":
        pegs = [(_knock(240 - 12 * k, 0.12, 0.8), 0.0 + 0.16 * k, 1) for k in range(3)]
        beam = dk.mix(dk.body(140, 70, 0.3, 2.2, tau=0.09), (dk.thud(0.18, 420) * 0.8, 0, 1), (dk.crack("wood", 0.5), 0, 1))
        creak = dk.bp(dk.noise(0.35), 380, 900) * (0.5 + 0.5 * np.sin(2 * np.pi * 23 * dk.t(0.35))) * lib._swell(0.35, 0.3) * 0.25
        x = dk.mix(*pegs, (beam, 0.55, 1), (creak, 0.75, 1), (_settle(), 0.7, 1))
    elif family == "stone":
        grind = dk.bp(dk.noise(0.5), 160, 1200) * lib._swell(0.5, 0.6) * 0.7
        seat = dk.mix(dk.body(110, 52, 0.4, 2.6, tau=0.12), (dk.rumble(0.45, 200) * 0.7, 0, 1), (dk.crack("blunt", 0.55), 0, 1))
        trowel = dk.swish(0.18, 2600, 1100, 0.3) * 0.35
        x = dk.mix(grind, (seat, 0.45, 1), (trowel, 0.95, 1), (_settle(), 0.6, 1))
    else:
        # Iron is struck dead, never left to ring: the bands are hammered short and the gate's fall is a thud.
        bands = [(dk.mix(dk.resonator(310 - 20 * k, 0.16, ratios=(1.0, 2.76, 5.4), taus=(0.12, 0.08, 0.05), drop=0.99) * 0.3,
                         (dk.crack("steel", 0.45), 0, 1), (dk.body(200, 120, 0.06, 1.6, tau=0.02) * 0.6, 0, 1)), 0.15 * k, 1)
                 for k in range(2)]
        chain = dk.mix(*[(dk.crunch(0.03, 1500, dk.TOP, 0.006) * 0.4, 0.35 + 0.045 * k, 1) for k in range(7)])
        drop = dk.mix(dk.body(120, 55, 0.35, 3.0, tau=0.1), (dk.thud(0.2, 450) * 0.9, 0, 1), (dk.crack("steel", 0.4), 0, 1))
        x = dk.mix(*bands, (chain, 0, 1), (drop, 0.72, 1), (_settle(), 0.8, 1))
    return dk.level(dk.room(x, dk.RT * 0.6, dk.WET * 0.6), -15.0)


def castle_goods():
    """A cart of goods in from a run: wheels on stone, a sack dropped, logs knocked, a stone set down."""
    wheels = dk.rumble(0.6, 260) * lib._swell(0.6, 0.35) * 0.6
    sack = dk.mix(dk.body(120, 70, 0.16, 1.6, tau=0.05), (dk.thud(0.12, 380) * 0.7, 0, 1), (dk.bp(dk.noise(0.12), 600, 2200) * dk.env_dec(0.12, 0.03) * 0.3, 0, 1))
    logs = dk.mix(_knock(210, 0.1, 0.7), (_knock(180, 0.1, 0.6), 0.09, 1))
    stone = dk.mix(dk.body(130, 60, 0.18, 2.4, tau=0.06), (dk.crack("blunt", 0.4), 0, 1))
    x = dk.mix(wheels, (sack, 0.5, 1), (logs, 0.72, 1), (stone, 0.98, 1))
    return dk.level(x, -16.0)


def castle_oath():
    """The oath: one low sung note like a spoken word (a falling 'oh'), then the seal pressed into warm wax."""
    word = dk.mix(_sung(98.0, 92.5, 1.0, (420, 820), attack=0.06, release=0.25, rasp=0.2, breath=0.3) * 0.8,
                  (_sung(73.4, 69.3, 1.0, (380, 760), attack=0.08, release=0.25, rasp=0.15, breath=0.2) * 0.5, 0, 1))
    press = dk.mix(dk.body(140, 75, 0.2, 1.5, tau=0.06), (dk.thud(0.14, 360) * 0.6, 0, 1))
    squelch = dk.lp(dk.bp(dk.noise(0.25), 300, 1600) * (0.6 + 0.4 * np.sin(2 * np.pi * 31 * dk.t(0.25))) * dk.env_dec(0.25, 0.08), 1800) * 0.4
    crackle = dk.grains(0.3, 40, 1200, 3200, 0.003, 0.12, 0.25)
    x = dk.mix(word, (press, 0.95, 1), (squelch, 0.97, 1), (crackle, 1.0, 1), (_settle(0.9, 0.22), 0.95, 1))
    return dk.level(dk.room(x, dk.RT * 0.7, dk.WET * 0.7), -15.0)


def castle_door():
    """The keep's oak door: an iron latch lifted, the hinge groaning low and falling, the door shut on the hall."""
    latch = dk.mix(dk.crack("steel", 0.35), (dk.body(260, 180, 0.05, 1.4, tau=0.015) * 0.5, 0, 1))
    groan = dk.bp(dk.sat(np.sin(dk.glide_phase(120, 85, 0.7)) * (1 + 0.6 * np.sin(2 * np.pi * 17 * dk.t(0.7))), 3.0), 120, 900)
    groan = groan * lib._swell(0.7, 0.4) * 0.3
    shut = dk.mix(dk.body(95, 48, 0.45, 2.8, tau=0.12), (dk.thud(0.25, 400) * 0.9, 0, 1), (dk.crack("wood", 0.5), 0, 1))
    x = dk.mix(latch, (groan, 0.12, 1), (shut, 0.85, 1))
    return dk.level(dk.room(x, dk.RT * 0.8, dk.WET * 0.6), -15.0)


def recipes():
    r = {}
    r["boss_warn"] = boss_warn
    for rarity in STING_RARITIES:
        r["sting_%s" % rarity] = lambda q=rarity: sting(q)
    for name, fn in (("quest_done", quest_done), ("skill_learned", skill_learned), ("weapon_equip", weapon_equip),
                     ("book_open", book_open), ("book_page", book_page), ("quartermaster", quartermaster),
                     ("bounty_take", bounty_take), ("bounty_paid", bounty_paid), ("jewel_shuffle", jewel_shuffle),
                     ("tombstone_fall", tombstone_fall), ("tombstone_hit", tombstone_hit), ("tombstone_revive", tombstone_revive),
                     ("hit_taken", hit_taken)):
        r[name] = fn
    for kind in CUES:
        r["cue_%s" % kind] = lambda k=kind: cue(k)
    for kind in BARROW:
        r["cue_%s" % kind] = lambda k=kind: barrow(k)
    for kind in AMBIENT:
        r["amb_%s" % kind] = lambda k=kind: ambient(k)
    for fam in CASTLE_BUILDS:
        r["castle_build_%s" % fam] = lambda f=fam: castle_build(f)
    r["castle_goods"] = castle_goods
    r["castle_oath"] = castle_oath
    r["castle_door"] = castle_door
    return r
