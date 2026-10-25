"""The gear tiers' weapons (docs/design/equipment-and-loot.md, Gear tiers):
tiers 1, 3 and 4 of every archetype's weapon families but the Barbarian's
(in weapons.py), built on the tier 2 weapon's shape with their own colors and
add-ons, like the armor sets of tier_armor.py. weapons.py merges WEAPONS,
BOOKS, GLOVES and HEADS from here.
"""
import math

import numpy as np

from weapons import *  # noqa: F401,F403 (the shapes, the tier 2 builders and their colors)
from weapons import _bow, _sun
from mesh import rgb


def swap(m, mapping):
    """The mesh with its colors swapped: {old: new}, new a color, (color,
    glow) or None to drop those triangles."""
    m = m.copy()
    src = m.cols[:, :3].copy()
    keep = np.ones(len(src), bool)
    for old, new in mapping.items():
        mask = np.all(np.abs(src - np.array(rgb(old)[:3], float)) < 0.5, axis=1)
        glow = None
        if isinstance(new, tuple):
            new, glow = new
        if new is None:
            keep &= ~mask
            continue
        m.cols[mask] = rgb(new)
        if glow is not None:
            m.glow[mask] = glow
    return Mesh(m.tris[keep], m.cols[keep], m.glow[keep], m.hold[keep])


def lit(m):
    m = m.copy()
    m.glow[:] = True
    return m


BIRCH = "#e2dccb"
BIRCH_DARK = "#8a8478"
DULL_ARCANE = "#7a6a98"
RUNE = "#5a8cff"
RUNE_LIGHT = "#bfe0ff"
NIGHT = "#262a58"
STAR = "#fff2c0"
SILVER = "#d4d9e2"
SUNFIRE = "#ffb84a"
ROPE = "#a88554"
LAPIS = "#2c4c9a"
GILT = "#d8a43c"
WHITE_GOLD = "#f4ecd4"
RUST = "#8a6a50"
RUST_EDGE = "#a8a094"
BLACK_BRONZE = "#3e3632"
DARK_STEEL = "#5a5f6a"
PURPLE = "#5a2470"
FALCON = "#7a5534"
FEATHER = "#efe6d6"
STORM = "#2c3e6a"
LIGHTNING = "#bfe8ff"
LOTUS = "#d06a88"
LOTUS_LIGHT = "#f0a8bc"
LIGHT = "#fff0b0"
GREY_CLOTH = "#a8a092"
BURGUNDY = "#6a2438"
ARCHIVE = "#1e4a50"
SCRIPT = "#9ef0e0"
ELDER_BARK = "#4a3a2e"
THORN = "#d8ccb0"
SAP = "#b8f060"
BLOSSOM = "#f0a8c8"
BLOOD = "#962030"
BLACK_ICE = "#2e4a6a"
ICE = "#c8f4ff"
WRAITH = "#22202e"


def _orbit(center, r, n, color, size=1.4, tilt=0.4):
    """Little glowing bits orbiting a point (runes, stars, shards)."""
    m = Mesh()
    for k in range(n):
        a = 2 * math.pi * k / n
        p = (center[0] + r * math.cos(a), center[1] + r * math.sin(a) * tilt, center[2] + r * math.sin(a))
        m += box(p, (size, size, size), color, glow=True)
    return m


def _cage(center, rx, rz, color, n=4):
    """Gold prongs caging an orb."""
    m = Mesh()
    for k in range(n):
        a = math.pi * k / n
        pts = [(center[0] + rx * math.cos(a) * math.sin(t), center[1] + rx * math.sin(a) * math.sin(t),
                center[2] + rz * math.cos(t)) for t in np.linspace(0.15, math.pi - 0.15, 6)]
        m += tube(pts, [0.7] * 6, 4, color)
    return m


# --- Wizard ---

def birch_wand():
    return swap(wand(), {STRAP: BIRCH_DARK, GOLD: BIRCH_DARK, WOOD: BIRCH, ARCANE: DULL_ARCANE,
                         ARCANE_LIGHT: (ARCANE_LIGHT, False)})


def archmage_wand():
    L = 48
    m = swap(wand(), {WOOD: "#2a2a3a", ARCANE: RUNE, ARCANE_LIGHT: RUNE_LIGHT})
    m += _cage((0, 0, -L + 6), 5.6, 5.6, GOLD)
    return m


def starweaver_wand():
    L = 48
    m = swap(wand(), {WOOD: NIGHT, STRAP: NIGHT, GOLD: SILVER, ARCANE: (STAR, True)})
    m += _orbit((0, 0, -L + 6), 8.0, 5, STAR, size=1.2)
    return m


def cracked_crystal():
    m = swap(catalyst(), {GOLD: IRON, ARCANE: DULL_ARCANE, ARCANE_LIGHT: ("#a898c0", False)})
    for a, b in (((-4, 8.4, -22), (2, 8.6, -30)), ((2, 8.6, -30), (-1, 8.4, -37)), ((5, 7.8, -25), (8, 6.4, -32))):
        m += tube([a, b], [0.4, 0.4], 3, "#3a304a")
    return m


def caged_crystal():
    m = swap(catalyst(), {ARCANE: RUNE, ARCANE_LIGHT: RUNE_LIGHT})
    m += _cage((0, 0, -28), 12.6, 15.6, GOLD, n=3)
    return m


def starheart_catalyst():
    m = swap(catalyst(), {GOLD: SILVER, ARCANE: NIGHT, ARCANE_LIGHT: (STAR, True)})
    m += sphere((0, 4.0, -28), (4.0, 3.0, 4.0), 6, 3, STAR, glow=True)
    for k in range(5):
        a = 2 * math.pi * k / 5
        p = (15 * math.cos(a), 6 * math.sin(a), -28 + 15 * math.sin(a))
        m += lit(cone((p[0], p[1], p[2] - 2), (p[0], p[1], p[2] + 2), 1.2, 4, RUNE_LIGHT))
    return m


def birch_staff():
    return swap(staff(), {WOOD: BIRCH, WOOD_DARK: BIRCH_DARK, ARCANE: DULL_ARCANE, ARCANE_LIGHT: ("#a898c0", False)})


def archmage_staff():
    L = 101
    m = swap(staff(), {WOOD: "#2a2a3a", WOOD_DARK: GOLD, ARCANE: RUNE, ARCANE_LIGHT: RUNE_LIGHT})
    m += _cage((0, 0, -L + 9), 6.4, 10.4, GOLD)
    m += _orbit((0, 0, -L + 30), 6.0, 6, RUNE_LIGHT, size=1.2, tilt=0.3)
    return m


def sunspire_staff():
    L = 101
    m = swap(staff(), {WOOD: NIGHT, WOOD_DARK: SILVER, ARCANE: (SUNFIRE, True), ARCANE_LIGHT: (STAR, True)})
    m += _sun((0, 0, -L + 9), 10.0, SUNFIRE, rays=10, thick=1.2, glow=True)
    return m


# --- Cleric ---

def rope_scourge():
    return swap(penitent_lash(), {LEATHER: ROPE, GOLD: WOOD})


def hierophant_scourge():
    m = swap(penitent_lash(), {LEATHER: LAPIS})
    m += shaft(-5, -7, 2.8, GOLD, 8)
    return m


def pontiff_sunlash():
    m = swap(penitent_lash(), {LEATHER: WHITE_GOLD})
    m += sphere((0, 0, 3.0), 3.0, 6, 3, SUNFIRE, glow=True)
    return m


def wooden_ankh():
    return swap(sunward_seal(), {GOLD: WOOD, GOLD_DARK: WOOD_DARK, DAWN: (WOOD_LIGHT, False), IVORY: (WOOD_LIGHT, False)})


def hierophant_seal():
    return swap(sunward_seal(), {GOLD_DARK: LAPIS, IVORY: ("#c8202e", True)})


def blazing_ankh():
    m = swap(sunward_seal(), {GOLD: WHITE_GOLD, DAWN: SUNFIRE})
    for k in range(7):
        a = math.radians(-90 + k * 30)
        p = (9 * math.cos(a), 0, 11 + 9 * math.sin(a))
        m += lit(cone(p, (p[0] * 1.5, 0, p[2] + 5), 1.6, 3, SUNFIRE))
    return m


def acolyte_staff():
    return swap(last_rite_sceptre(), {IVORY: WOOD, GOLD: ROPE, DAWN: (WOOD_LIGHT, False)})


def solar_disc_sceptre():
    L = 105
    m = swap(last_rite_sceptre(), {IVORY: GOLD_DARK})
    c = -L + 13
    m += slab([(12 * math.cos(2 * math.pi * k / 16), c + 12 * math.sin(2 * math.pi * k / 16)) for k in range(16)],
              1.6, GOLD, axis="y", inset=0.3)
    m += _sun((0, 1.6, c), 7.5, DAWN, glow=True)
    m += cone((-4, 0, c + 13), (-9, 0, c + 15), 1.6, 4, LAPIS) + cone((4, 0, c + 13), (9, 0, c + 15), 1.6, 4, LAPIS)
    return m


def sun_pontiff_sceptre():
    L = 105
    m = swap(last_rite_sceptre(), {IVORY: WHITE_GOLD, DAWN: SUNFIRE})
    c = -L + 13
    m += _sun((0, 0, c), 17.0, SUNFIRE, rays=12, thick=1.0, glow=True).move(0, -1.0, 0)
    return m


# --- Ranger ---

def poacher_knives():
    return swap(kestrel_knives(), {TEAL: LEATHER, STEEL: RUST_EDGE, STEEL_DARK: RUST})


def falconer_knives():
    m = swap(kestrel_knives(), {TEAL: FALCON})
    m += cone((0, 0, 3.0), (3.0, 0, 9.0), 1.2, 3, FEATHER, squash=0.4)
    return m


def stormfeather_knives():
    m = swap(kestrel_knives(), {TEAL: STORM, STEEL_DARK: GOLD})
    m += blade([(-1.0, -20), (1.0, -20), (1.6, -32), (0, -48), (-1.6, -32)], 2.4, LIGHTNING, inset=0.1, glow=True)
    return m


def poacher_crossbow():
    return swap(wasp_crossbow(), {STEEL: IRON, RED: None, WOOD_DARK: WOOD})


def falconer_crossbow():
    m = swap(wasp_crossbow(), {WOOD_DARK: FALCON, RED: FEATHER})
    for side in (-1, 1):
        m += cone((side * 14, 0, -44), (side * 17, 0, -36), 1.4, 3, FEATHER, squash=0.4)
    return m


def stormfeather_arbalest():
    m = swap(wasp_crossbow(), {WOOD_DARK: STORM, STEEL: GOLD, STRING: (LIGHTNING, True), RED: (LIGHTNING, True)})
    for side in (-1, 1):
        m += cone((side * 20, 0, -40), (side * 23, 0, -32), 1.6, 3, FEATHER, squash=0.4)
    return m


def poacher_shortbow():
    return _bow(72, 18, WOOD_DARK, grip=LEATHER)


def bone_recurve():
    m = _bow(86, 18, BONE, recurve=6.0, grip=FALCON)
    for z in (-6, -3, 0):
        m += cone((14, 0, z), (19, 0, z - 4), 1.6, 3, FEATHER if z % 2 else FALCON)
    return m


def stormfeather_longbow():
    m = swap(_bow(92, 20, STORM, recurve=7.0, grip=GOLD), {STRING: (LIGHTNING, True)})
    for z in (-8, -4, 0, 4):
        m += cone((15, 0, z), (21, 0, z - 4), 1.8, 3, FEATHER if z % 8 else LIGHTNING)
    for s in (-1, 1):
        m += box((-8.0, 0, s * 44.0), (3.0, 3.0, 3.0), GOLD)
    return m


# --- Crusader ---

def squire_flail():
    return swap(censer_flail(), {GOLD: IRON, WOOD_DARK: WOOD})


def squire_flail_head():
    m = sphere((0, 0, 0), (9, 9, 9), 8, 5, IRON)
    m += spikes_on_ball((0, 0, 0), 9, 4, STEEL_DARK, n=10, base=1.6)
    m += cone((0, 0, 8), (0, 0, 11), 2.0, 6, IRON)
    return m


def lionheart_censer():
    return swap(censer_flail(), {WOOD_DARK: CRIMSON, IRON: GILT})


def lionheart_censer_head():
    m = swap(censer_head(), {IRON: GILT, GOLD: CRIMSON})
    for side in (-1, 1):
        m += sphere((side * 9, 2, 6), (2.6, 1.6, 2.6), 5, 2, GILT)
    return m


def seraph_censer():
    return swap(censer_flail(), {WOOD_DARK: WHITE_GOLD, IRON: SILVER})


def seraph_censer_head():
    m = swap(censer_head(), {IRON: WHITE_GOLD, EMBER: STAR})
    for k in range(5):
        a = math.radians(-60 + k * 30)
        m += lit(cone((8 * math.sin(a), 6, 8 * math.cos(a)), (13 * math.sin(a), 6, 13 * math.cos(a) + 3), 1.8, 3,
                      SUNFIRE))
    return m


def squire_morning_star():
    return swap(dawnbreaker(), {GOLD: IRON, RED: LEATHER, DAWN: None, STEEL: STEEL_MID})


def lionheart_morning_star():
    L = 110
    m = swap(dawnbreaker(), {GOLD: GILT, RED: CRIMSON})
    m += fur_ring_like((0, 0, -L + 36), 6.0, "#c87a2c")
    return m


def fur_ring_like(c, r, color):
    m = Mesh()
    for k in range(8):
        a = 2 * math.pi * k / 8
        m += sphere((c[0] + r * math.cos(a), r * math.sin(a), c[2]), 2.2, 4, 2, color)
    return m.jitter(0.3, 3)


def falling_star():
    L = 110
    m = swap(dawnbreaker(), {GOLD: (STAR, True), RED: WHITE_GOLD, STEEL: WHITE_GOLD, WOOD_DARK: "#e8e0cc"})
    c = (0, 0, -L + 19)
    for k in range(5):
        a = math.radians(60 + k * 15)
        m += lit(cone((c[0] + 12 * math.cos(a), 0, c[2] + 12 * math.sin(a)),
                      (c[0] + 24 * math.cos(a), 0, c[2] + 24 * math.sin(a)), 3.0 - k * 0.3, 4, SUNFIRE))
    return m


# --- Gladiator ---

def chipped_hatchet():
    L = 62
    m = swap(bloodsand_axe(), {BRONZE: IRON, STEEL: RUST_EDGE, RED: None, STEEL_MID: RUST})
    hz_ = -L + 18
    for z in (hz_ + 6, hz_ - 3):
        m += box((17.5, 0, z), (2.6, 3.4, 2.4), "#2a2420")
    return m


def myrmidon_axe():
    L = 62
    m = swap(bloodsand_axe(), {BRONZE: BLACK_BRONZE, STEEL: DARK_STEEL, RED: CRIMSON, STEEL_MID: BLACK_BRONZE})
    hz_ = -L + 18
    for k in range(4):
        z = hz_ + 8 - k * 5.5
        m += cone((17, 0, z), (20.5, 0, z - 1.5), 1.2, 3, DARK_STEEL)
    return m


def imperator_axe():
    return swap(bloodsand_axe(), {BRONZE: GOLD, RED: PURPLE, WOOD: "#3a2a30"})


def pit_halberd():
    return swap(colosseum_halberd(), {BRONZE: IRON, STEEL: RUST_EDGE, STEEL_MID: RUST, RED: ROPE})


def myrmidon_halberd():
    L = 124
    m = swap(colosseum_halberd(), {BRONZE: BLACK_BRONZE, STEEL: DARK_STEEL, STEEL_MID: BLACK_BRONZE, RED: "#1e1a1a"})
    hz_ = -L + 36
    for k in range(4):
        z = hz_ + 9 - k * 5.5
        m += cone((16, 0, z), (19.5, 0, z - 1.5), 1.2, 3, DARK_STEEL)
    return m


def eagle_standard():
    L = 124
    m = swap(colosseum_halberd(), {BRONZE: GOLD, RED: PURPLE, WOOD: "#3a2a30"})
    hz_ = -L + 36
    # A gold eagle over the head, wings spread, and a purple banner below it.
    top = hz_ + 14
    m += sphere((0, 0, top + 2), (2.6, 2.4, 3.0), 5, 3, GOLD)
    for side in (-1, 1):
        m += slab([(0, top), (side * 12, top + 8), (side * 14, top + 2), (side * 8, top - 2)], 1.4, GOLD, axis="y",
                  inset=0.3)
    m += slab([(-6, hz_ + 2), (6, hz_ + 2), (6, hz_ - 16), (0, hz_ - 12), (-6, hz_ - 16)], 0.8, PURPLE, axis="y",
              inset=0.0).move(0, 2.4, 0)
    return m


# --- Monk ---

def novice_wraps():
    return swap(dawnfist_wraps(), {IVORY: GREY_CLOTH, "#d6ccb6": "#8a8478", GOLD_DARK: None, GOLD: None})


def iron_lotus_fists():
    m = swap(dawnfist_wraps(), {IVORY: IRON, "#d6ccb6": STEEL_DARK, GOLD_DARK: LOTUS, GOLD: (LOTUS_LIGHT, False)})
    return m


def wraps_of_light():
    return swap(dawnfist_wraps(), {IVORY: "#fbf6ea", "#d6ccb6": (LIGHT, True), GOLD_DARK: GOLD})


def novice_scythe():
    return swap(windreaper(), {"#d8bf92": WOOD, SAFFRON: ROPE, GOLD: IRON, STEEL: STEEL_MID, "#8fd8c8": None})


def lotus_blade():
    L = 110
    m = swap(windreaper(), {SAFFRON: LOTUS, "#8fd8c8": LOTUS_LIGHT, "#d8bf92": "#3a3438"})
    c = (0, 0, -L + 12)
    for k in range(6):
        a = math.radians(k * 60)
        m += cone((c[0], 3.0, c[2]), (c[0] + 5 * math.cos(a), 3.4, c[2] + 5 * math.sin(a)), 1.6, 3, LOTUS_LIGHT,
                  squash=0.4)
    return m


def ascended_reaper():
    m = swap(windreaper(), {"#d8bf92": "#fbf6ea", SAFFRON: GOLD, STEEL: (LIGHT, True), "#8fd8c8": (LIGHT, True)})
    return m


# --- Scholar ---

def scribe_scroll():
    return swap(litany_scroll(), {DAWN: (INK, False), GOLD: WOOD_DARK, CRIMSON: None})


def loremaster_scroll():
    m = swap(litany_scroll(), {WOOD: BURGUNDY, CRIMSON: ("#b8202a", False)})
    return m


def scroll_of_ages():
    return swap(litany_scroll(), {DAWN: (SCRIPT, True), WOOD: ARCHIVE, INK: (SCRIPT, True), CRIMSON: GOLD})


def scribe_ledger():
    return swap(codex_of_ages(), {TOME: "#6a4a30", GOLD: "#4a3424", ARCANE: (INK, False), ARCANE_LIGHT: None,
                                  CRIMSON: None})


def chained_codex():
    m = swap(codex_of_ages(), {TOME: BURGUNDY, ARCANE: (RUNE, True)})
    m += tube([(-16, -2.0, 4), (-20, -2.4, -2), (-18, -2.4, -10), (-12, -2.4, -16)], [0.7] * 4, 4, IRON)
    m += box((0, -2.6, -12.5), (3.0, 1.6, 3.4), IRON)
    return m.rot("x", 0)


def lectern_tome():
    m = swap(codex_of_ages(), {TOME: ARCHIVE, ARCANE: (SCRIPT, True), ARCANE_LIGHT: (SCRIPT, True), INK: (SCRIPT, True)})
    for k, (x, z) in enumerate(((-18, 12), (17, 14), (-14, -14))):
        p = slab([(-2.4, -3), (2.4, -3), (2.4, 3), (-2.4, 3)], 0.4, PARCH, axis="y", inset=0.0)
        m += p.rot("z", 20 * (k - 1)).move(x, 3.0, z)
    return m


# --- Druid ---

def crooked_branch():
    m = tube([(0, 0, 1), (1.5, 0.3, -14), (-1.2, 0.4, -30), (2.0, 0.2, -46), (0, 0.4, -60)], [2.8, 3.2, 4.0, 5.2, 4.0],
             6, BARK).jitter(0.6, 5)
    m += cone((2.0, 0.2, -36), (7.0, 0.6, -40), 1.4, 4, BARK_DARK)
    m += cone((-1.5, 0.3, -50), (-6.0, 0.4, -55), 1.2, 4, BARK_DARK)
    m += sphere((1.0, 4.0, -48), (2.6, 1.6, 2.6), 4, 2, MOSS)
    return m


def thornwarden_cudgel():
    m = swap(thornroot_cudgel(), {BARK: ELDER_BARK, BONE: THORN, MOSS: "#54565c", LEAF: "#7a7c80"})
    for k in range(8):
        a = k * 2.0 + 1.0
        z = -32 - k * 3.6
        m += cone((math.cos(a) * 7, math.sin(a) * 6, z), (math.cos(a) * 12, math.sin(a) * 9, z + 1), 1.2, 3, THORN)
    return m


def worldroot_club():
    m = swap(thornroot_cudgel(), {BARK: ELDER_BARK, BARK_DARK: "#33281f", BONE: (SAP, True), LEAF: BLOSSOM,
                                  MOSS: "#3e6028"})
    for x, z in ((-6, -40), (6, -46), (0, -58)):
        m += sphere((x, 7.0, z), 2.0, 5, 2, BLOSSOM) + sphere((x, 8.4, z), 0.9, 4, 2, "#fde0ee", glow=True)
    return m


def sharpened_branch():
    L = 108
    m = shaft(1, -L + 18, 2.3, BARK).jitter(0.4, 7)
    m += tube([(0, 0, -L + 20), (0, 0, -L)], [2.6, 0.2], 6, WOOD_LIGHT)
    m += tube([(0, 2.0, -L + 22), (0, 2.0, -L + 28)], [2.8, 2.8], 4, ROPE)
    return m


def thornwarden_spear():
    m = swap(elderthorn_spear(), {MOSS: "#54565c", LEAF: THORN, BARK: ELDER_BARK})
    for z in (-12, -36, -62):
        m += cone((-2.0, 0.6, z), (-6.0, 1.0, z - 3), 1.2, 3, THORN)
    return m


def world_tree_spear():
    m = swap(elderthorn_spear(), {BARK: ELDER_BARK, LEAF: BLOSSOM, BONE: (SAP, True), MOSS: "#3e6028"})
    return m


# --- Assassin ---

def rusty_dagger():
    m = shaft(1, -14, 2.2, LEATHER)
    m += box((0, 0, -15), (9, 3, 2.2), RUST)
    m += blade([(-3.0, -16), (3.0, -16), (2.4, -40), (0, -48), (-2.4, -40)], 2.2, RUST_EDGE)
    m += box((2.4, 0, -30), (1.4, 2.4, 2.0), "#2a2420")
    return m


def frostfang_kris():
    return swap(rimeblood_kris(), {BLACK: BONE, CRIMSON: BLOOD, STEEL_DARK: BONE, FROST: ICE})


def wraith_kris():
    m = swap(rimeblood_kris(), {BLACK: WRAITH, CRIMSON: (ICE, True), STEEL_DARK: WRAITH, FROST: BLACK_ICE})
    m += lit(shaft(-16, -46, 0.6, ICE, 4))
    return m


def cutpurse_blade():
    return swap(gloamfrost_spellblade(), {FROST: STEEL_MID, FROST_LIGHT: (STEEL, False), CRIMSON: LEATHER,
                                          BLACK: LEATHER})


def frostfang_spellblade():
    return swap(gloamfrost_spellblade(), {CRIMSON: BLOOD, STEEL_DARK: BONE, BLACK: BONE})


def black_ice_spellblade():
    return swap(gloamfrost_spellblade(), {FROST: BLACK_ICE, FROST_LIGHT: (ICE, True), CRIMSON: (ICE, True),
                                          BLACK: WRAITH, STEEL_DARK: WRAITH})


WEAPONS = {
    "birch_wand": (birch_wand, (18, 50), False),
    "archmage_wand": (archmage_wand, (20, 52), False),
    "starweaver_wand": (starweaver_wand, (26, 56), False),
    "cracked_crystal": (cracked_crystal, (36, 46), False),
    "caged_crystal": (caged_crystal, (38, 50), False),
    "starheart_catalyst": (starheart_catalyst, (44, 52), False),
    "birch_staff": (birch_staff, (28, 103), False),
    "archmage_staff": (archmage_staff, (30, 104), False),
    "sunspire_staff": (sunspire_staff, (34, 108), False),
    "rope_scourge": (rope_scourge, (12, 20), False),
    "hierophant_scourge": (hierophant_scourge, (12, 20), False),
    "pontiff_sunlash": (pontiff_sunlash, (14, 22), False),
    "wooden_ankh": (wooden_ankh, (44, 68), True),
    "hierophant_seal": (hierophant_seal, (44, 68), True),
    "blazing_ankh": (blazing_ankh, (48, 72), True),
    "acolyte_staff": (acolyte_staff, (32, 107), False),
    "solar_disc_sceptre": (solar_disc_sceptre, (34, 108), False),
    "sun_pontiff_sceptre": (sun_pontiff_sceptre, (44, 112), False),
    "poacher_knives": (poacher_knives, (20, 55), False),
    "falconer_knives": (falconer_knives, (20, 55), False),
    "stormfeather_knives": (stormfeather_knives, (20, 55), False),
    "poacher_crossbow": (poacher_crossbow, (50, 58), False),
    "falconer_crossbow": (falconer_crossbow, (50, 58), False),
    "stormfeather_arbalest": (stormfeather_arbalest, (54, 58), False),
    "poacher_shortbow": (poacher_shortbow, (36, 80), True),
    "bone_recurve": (bone_recurve, (40, 94), True),
    "stormfeather_longbow": (stormfeather_longbow, (44, 100), True),
    "squire_flail": (squire_flail, (12, 20), False),
    "lionheart_censer": (lionheart_censer, (12, 20), False),
    "seraph_censer": (seraph_censer, (12, 20), False),
    "squire_morning_star": (squire_morning_star, (56, 106), False),
    "lionheart_morning_star": (lionheart_morning_star, (64, 112), False),
    "falling_star": (falling_star, (72, 116), False),
    "chipped_hatchet": (chipped_hatchet, (42, 64), False),
    "myrmidon_axe": (myrmidon_axe, (44, 64), False),
    "imperator_axe": (imperator_axe, (42, 64), False),
    "pit_halberd": (pit_halberd, (40, 126), False),
    "myrmidon_halberd": (myrmidon_halberd, (42, 126), False),
    "eagle_standard": (eagle_standard, (44, 130), False),
    "novice_scythe": (novice_scythe, (52, 112), False),
    "lotus_blade": (lotus_blade, (52, 112), False),
    "ascended_reaper": (ascended_reaper, (52, 112), False),
    "scribe_scroll": (scribe_scroll, (34, 44), True),
    "loremaster_scroll": (loremaster_scroll, (34, 44), True),
    "scroll_of_ages": (scroll_of_ages, (34, 44), True),
    "scribe_ledger": (scribe_ledger, (44, 40), True),
    "chained_codex": (chained_codex, (48, 44), True),
    "lectern_tome": (lectern_tome, (52, 46), True),
    "crooked_branch": (crooked_branch, (26, 66), False),
    "thornwarden_cudgel": (thornwarden_cudgel, (36, 66), False),
    "worldroot_club": (worldroot_club, (34, 66), False),
    "sharpened_branch": (sharpened_branch, (16, 110), False),
    "thornwarden_spear": (thornwarden_spear, (26, 110), False),
    "world_tree_spear": (world_tree_spear, (24, 110), False),
    "rusty_dagger": (rusty_dagger, (18, 52), False),
    "frostfang_kris": (frostfang_kris, (20, 52), False),
    "wraith_kris": (wraith_kris, (20, 52), False),
    "cutpurse_blade": (cutpurse_blade, (30, 107), False),
    "frostfang_spellblade": (frostfang_spellblade, (30, 107), False),
    "black_ice_spellblade": (black_ice_spellblade, (30, 107), False),
}

BOOKS = ("wooden_ankh", "hierophant_seal", "blazing_ankh", "scribe_scroll", "loremaster_scroll", "scroll_of_ages",
         "scribe_ledger", "chained_codex", "lectern_tome")

TURNING_BOOKS = ("scribe_ledger", "chained_codex", "lectern_tome")

GLOVES = {"novice_wraps": novice_wraps, "iron_lotus_fists": iron_lotus_fists, "wraps_of_light": wraps_of_light}

HEADS = {"squire_flail": (squire_flail_head, (26, 28)), "lionheart_censer": (lionheart_censer_head, (32, 32)),
         "seraph_censer": (seraph_censer_head, (34, 36))}
