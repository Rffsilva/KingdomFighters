"""The soldier armor of the orcs, trolls, demons and dragonkin (docs/design/races.md): a Grunt's, Champion's
and Elite's helm, chest, gloves and pants for each race, 48 pieces, in the colors and shapes of the race:
the shared soldier pieces of armor.py (rags, scrap iron, black war plate) drawn in the race's palette with the
race's features added (tusks, stone horns, curved horns, crest fins, claws, scales, chains, fur).

  orc         hide and iron, boar tusks, bone-spiked pauldrons, knuckle spikes, a fur kilt
  troll       moss and stone, blunt stone horns, slab plates, stone knuckles, a shaggy kilt
  demon       soot black with ember red, big curved horns, spiked pauldrons and chains, claws
  dragonkin   teal and gold, a crest of fins, rows of scales, fins on the shoulders, claws
  goblin      rust and moss, a ring of nails on the helm, a stitched patch plate, a trophy belt (added 2026-10-28)
  skeleton    cold grey and teal, a rusted crest, ribs over the plate, skull pauldrons (added 2026-10-28)
  kingdom     the castle's own soldiers (Battles, 2026-11-12): crimson and gold over bright steel, a gold band on
              the helm and a crimson plume from the Champion up, a tabard with the Kingdom's gold diamond

The Kingdom's pieces belong to no race file: tools/gen_kingdom_soldiers.py writes them and hands them to the
sieges' BattleConfig; tools/gen_race_soldier_gear.py writes the others.

The pieces are static: nothing added to the legs, which swing, apart from the hips. armor.py merges SETS and
`PIECES` (id -> display name, slot, defense, weight) is read by tools/gen_race_soldier_gear.py.
"""
import math

import human as H
from human import FIST_Z, HIP_X, HIP_Z, KNEE_Z, SHOULDER_X, SHOULDER_Z
from mesh import Mesh, box, column, cone, sphere, tube

RANKS = ("grunt", "champion", "elite")
SLOTS = ("helm", "chest", "gloves", "pants")
# rank -> slot -> the shared piece it is drawn from
BASE = {
    "grunt": {"helm": "grunt_cap", "chest": "grunt_vest", "gloves": "grunt_wraps", "pants": "grunt_trousers"},
    "champion": {"helm": "champion_half_helm", "chest": "champion_mail", "gloves": "champion_bracers",
                 "pants": "champion_greaves"},
    "elite": {"helm": "elite_warhelm", "chest": "elite_plate", "gloves": "elite_gauntlets", "pants": "elite_greaves"},
}
# defense, weight: the same as the shared soldier pieces, so a race's soldiers are as tough as the others
STATS = {"grunt": {"helm": (1, 1), "chest": (2, 2), "gloves": (1, 1), "pants": (1, 1)},
         "champion": {"helm": (2, 2), "chest": (5, 6), "gloves": (1, 2), "pants": (3, 4)},
         "elite": {"helm": (3, 4), "chest": (8, 10), "gloves": (2, 3), "pants": (5, 6)}}
SLOT_INDEX = {"helm": 0, "gloves": 1, "chest": 2, "pants": 3}

NAMES = {
    "orc": {"grunt": ("Hide Cap", "Hide Vest", "Hide Wraps", "Hide Kilt"),
            "champion": ("Tusked Helm", "Studded Hide", "Iron Bracers", "Fur Greaves"),
            "elite": ("Bull Warhelm", "Orc War Plate", "Spiked Gauntlets", "Orc War Greaves")},
    "troll": {"grunt": ("Fur Cap", "Shaggy Vest", "Fur Wraps", "Shaggy Kilt"),
              "champion": ("Stone Helm", "Slab Mail", "Rock Bracers", "Stone Greaves"),
              "elite": ("Mountain Warhelm", "Boulder Plate", "Boulder Gauntlets", "Boulder Greaves")},
    "demon": {"grunt": ("Soot Cap", "Scorched Vest", "Cinder Wraps", "Scorched Kilt"),
              "champion": ("Horned Half Helm", "Slag Mail", "Slag Bracers", "Slag Greaves"),
              "elite": ("Hellhelm", "Hellforged Plate", "Hellforged Gauntlets", "Hellforged Greaves")},
    "goblin": {"grunt": ("Nail Cap", "Patch Vest", "Rag Wraps", "Patch Kilt"),
               "champion": ("Pot Helm", "Scrap Mail", "Scrap Bracers", "Scrap Greaves"),
               "elite": ("Nailed Warhelm", "Junker Plate", "Junker Gauntlets", "Junker Greaves")},
    "skeleton": {"grunt": ("Rusted Cap", "Grave Vest", "Grave Wraps", "Grave Kilt"),
                 "champion": ("Crested Half Helm", "Bone Mail", "Bone Bracers", "Bone Greaves"),
                 "elite": ("Wight Warhelm", "Wight Plate", "Wight Gauntlets", "Wight Greaves")},
    # The Kingdom's own soldiers (Battles, 2026-11-12), in the castle's crimson and gold over bright steel.
    "kingdom": {"grunt": ("Levy Cap", "Levy Tabard", "Levy Wraps", "Levy Hose"),
                "champion": ("Sergeant's Helm", "Sergeant's Mail", "Sergeant's Bracers", "Sergeant's Greaves"),
                "elite": ("Knight's Helm", "Knight's Plate", "Knight's Gauntlets", "Knight's Greaves")},
    "dragonkin": {"grunt": ("Scale Cap", "Hatchling Vest", "Scale Wraps", "Scale Kilt"),
                  "champion": ("Crested Half Helm", "Scale Mail", "Scale Bracers", "Scale Greaves"),
                  "elite": ("Drake Warhelm", "Drake Plate", "Drake Gauntlets", "Drake Greaves")},
}

# The shared pieces' color constants (armor.py), swapped per race and rank.
PALETTES = {
    "orc": {
        "grunt": dict(RAG="#6a4a2c", RAG_DARK="#473020", RAG_PATCH="#8a5a34", ROPE_TAN="#a88554"),
        "champion": dict(RUST="#7a3a24", RUST_DARK="#4e2418", SCRAP="#6a6e62", SCRAP_DARK="#454840", LEATHER="#5a3e28",
                         LEATHER_DARK="#3a281c", MAIL="#5c5e58", RIVET="#c4b898", STRAP="#3a281c"),
        "elite": dict(WAR_IRON="#4e2c26", WAR_IRON_MID="#74423a", WAR_IRON_LIGHT="#a89280", WAR_RED="#a8251e"),
    },
    "troll": {
        "grunt": dict(RAG="#5a5a40", RAG_DARK="#3a3a2a", RAG_PATCH="#6e7a4a", ROPE_TAN="#8a7a52"),
        "champion": dict(RUST="#6a5a3a", RUST_DARK="#463a24", SCRAP="#8a8c88", SCRAP_DARK="#5c5e5c", LEATHER="#4a4230",
                         LEATHER_DARK="#322c20", MAIL="#6a6c68", RIVET="#b4b6b0", STRAP="#322c20"),
        "elite": dict(WAR_IRON="#6a6c68", WAR_IRON_MID="#8a8c88", WAR_IRON_LIGHT="#b4b6b0", WAR_RED="#3a7a3a"),
    },
    "demon": {
        "grunt": dict(RAG="#3a2c34", RAG_DARK="#241a20", RAG_PATCH="#6a2428", ROPE_TAN="#8a5a2a"),
        "champion": dict(RUST="#7a2a20", RUST_DARK="#4a1a14", SCRAP="#3a3238", SCRAP_DARK="#241e24", LEATHER="#3a2a24",
                         LEATHER_DARK="#241a16", MAIL="#2e2830", RIVET="#d09a3a", STRAP="#241a16"),
        "elite": dict(WAR_IRON="#241e24", WAR_IRON_MID="#463a42", WAR_IRON_LIGHT="#7a4a30", WAR_RED="#c04010"),
    },
    "goblin": {
        "grunt": dict(RAG="#5a5a2c", RAG_DARK="#3a3a1c", RAG_PATCH="#8a6a30", ROPE_TAN="#b09a5a"),
        "champion": dict(RUST="#8a4a22", RUST_DARK="#5a2e14", SCRAP="#6a7060", SCRAP_DARK="#444a3c", LEATHER="#4a4a24",
                         LEATHER_DARK="#303018", MAIL="#5a604c", RIVET="#d0c070", STRAP="#303018"),
        "elite": dict(WAR_IRON="#5a3a26", WAR_IRON_MID="#7a5236", WAR_IRON_LIGHT="#b58a52", WAR_RED="#6a9a2a"),
    },
    "skeleton": {
        "grunt": dict(RAG="#4a5654", RAG_DARK="#2e3836", RAG_PATCH="#6a7a74", ROPE_TAN="#a8a690"),
        "champion": dict(RUST="#6a5a4a", RUST_DARK="#463a30", SCRAP="#5a6a6a", SCRAP_DARK="#38444a", LEATHER="#3a4040",
                         LEATHER_DARK="#252c2c", MAIL="#4a5a5c", RIVET="#cfd8c8", STRAP="#252c2c"),
        "elite": dict(WAR_IRON="#2a3638", WAR_IRON_MID="#46585a", WAR_IRON_LIGHT="#9ab4aa", WAR_RED="#3ac0a0"),
    },
    "kingdom": {
        "grunt": dict(RAG="#8c2a2e", RAG_DARK="#5a1a1e", RAG_PATCH="#c9a050", ROPE_TAN="#e0b440"),
        "champion": dict(RUST="#8c2a2e", RUST_DARK="#5a1a1e", SCRAP="#9aa0aa", SCRAP_DARK="#6a707a", LEATHER="#5a3e28",
                         LEATHER_DARK="#3a281c", MAIL="#a4a8b2", RIVET="#e0b440", STRAP="#3a281c"),
        "elite": dict(WAR_IRON="#8a909a", WAR_IRON_MID="#b4bac4", WAR_IRON_LIGHT="#e6e8ec", WAR_RED="#9c2a2e"),
    },
    "dragonkin": {
        "grunt": dict(RAG="#3a6a58", RAG_DARK="#244a3c", RAG_PATCH="#6a9a70", ROPE_TAN="#b09a6a"),
        "champion": dict(RUST="#a88a3a", RUST_DARK="#6a5522", SCRAP="#3a7a68", SCRAP_DARK="#245a4c", LEATHER="#4a3a28",
                         LEATHER_DARK="#2e2418", MAIL="#2f6a5a", RIVET="#e0c060", STRAP="#2e2418"),
        "elite": dict(WAR_IRON="#2a5a50", WAR_IRON_MID="#3f8a78", WAR_IRON_LIGHT="#8ad0b8", WAR_RED="#e0b440"),
    },
}

BONE = "#e3d6b8"
BONE_DARK = "#b9ab8c"
STONE = "#8a8c88"
STONE_DARK = "#5c5e5c"
MOSS = "#5f8c3a"
FUR = "#3a2a24"
FUR_LIGHT = "#5a463a"
HORN = "#1a1214"
HORN_LIGHT = "#4a3a38"
EMBER = "#ff7a22"
GOLD = "#e0b440"
CLAW = "#f2ead0"
IRON_LIGHT = "#a4a89c"


def _a():
    import armor as A
    return A


def _tusk(side, base, length, color=BONE, bend=3.0):
    path = [base, (base[0] + side * bend * 0.4, base[1] + 1.6, base[2] + length * 0.35),
            (base[0] + side * bend, base[1] + 3.0, base[2] + length * 0.75),
            (base[0] + side * bend * 0.6, base[1] + 3.6, base[2] + length)]
    return tube(path, [2.2, 1.8, 1.2, 0.0], 5, color)


def _curved_horn(side, base, length, color):
    path = [base, (base[0] + side * 3.0, base[1] - 1.0, base[2] + length * 0.4),
            (base[0] + side * 6.0, base[1] - 3.0, base[2] + length * 0.8),
            (base[0] + side * 4.0, base[1] - 5.0, base[2] + length)]
    return tube(path, [2.8, 2.3, 1.5, 0.0], 5, color)


# --- Helms -----------------------------------------------------------------

def helm_extra(race, rank):
    A = _a()
    r = RANKS.index(rank)
    m = Mesh()
    if race == "orc":
        for side in (-1, 1):
            base = A.on_skull(side * 70, A.hz(-6.5), 1.8)
            m += _tusk(side, base, 3.5 + 2.2 * r)
        if r >= 1:
            m += sphere(A.on_skull(0, A.hz(-4.5), 2.4), (1.4, 1.0, 1.4), 4, 3, IRON_LIGHT)
    elif race == "troll":
        for side in (-1, 1):
            base = A.on_skull(side * 62, A.hz(5.0), 1.6)
            m += cone(base, (base[0] + side * 3.5, base[1], base[2] + 4.0 + 2.5 * r), 3.4, 5, STONE if r else FUR_LIGHT)
        m += sphere(A.on_skull(0, A.hz(8.5), 1.4), (3.0, 2.4, 1.6), 4, 3, MOSS)
    elif race == "demon":
        for side in (-1, 1):
            base = A.on_skull(side * 60, A.hz(5.0), 1.4)
            m += _curved_horn(side, base, 6.0 + 4.0 * r, HORN if r < 2 else HORN_LIGHT)
            if r == 2:
                tip = (base[0] + side * 4.0, base[1] - 5.0, base[2] + 10.0)
                m += sphere(tip, 1.3, 4, 3, EMBER, glow=True)
    elif race == "goblin":
        for k in range(5 + r):
            a = k * (math.pi * 2 / (5 + r))
            base = A.on_skull(int(math.cos(a) * 70), A.hz(2.0 + math.sin(a) * 2.0), 1.6)
            m += cone(base, (base[0], base[1], base[2] + 2.6 + 0.8 * r), 0.9, 3, IRON_LIGHT)
        if r >= 1:
            m += sphere(A.on_skull(0, A.hz(-4.0), 2.2), (1.6, 1.0, 1.6), 4, 3, BONE)
    elif race == "kingdom":
        rx, ry = A.H.skull_radius(A.hz(1.0), 2.6)
        m += A.ring_band(A.hz(0.4), A.hz(1.6), rx + 0.6, ry + 0.6, GOLD, n=10)
        if r >= 1:
            m += tube([A.on_skull(0, A.hz(6), 2.6), (0, -2.0, A.SKULL_TOP + 6.0 + 2.0 * r), (0, -9.0, A.SKULL_TOP + 4.0 + r),
                       (0, -13.0, A.SKULL_TOP - 3.0)], [1.4, 2.6, 2.4, 0.6], 4, "#a8302a")
    elif race == "skeleton":
        for k in range(3 + r):
            z = A.SKULL_TOP + 0.5 - abs(k - 1.0) * 1.2
            m += box((0, 4.0 - k * 3.0, z + 2.0), (1.2, 2.0, 4.0 + 1.5 * r), STONE_DARK, top_scale=(0.6, 0.8))
        for side in (-1, 1):
            m += cone(A.on_skull(side * 90, A.hz(0.0), 1.2), (side * 9.0, 0.0, A.SKULL_TOP - 1.0), 1.6, 4, BONE_DARK)
    else:
        for k in range(5 + r):
            t = k / (4 + r)
            z = A.SKULL_TOP + 1.0 - abs(t - 0.4) * 4.0
            y = 5.0 - t * 12.0
            m += cone((0, y, z), (0, y - 2.0, z + 4.0 + 2.2 * r), 1.8, 3, "#2f7a68" if r < 2 else GOLD)
        for side in (-1, 1):
            base = A.on_skull(side * 92, A.hz(0.0), 1.6)
            m += cone(base, (base[0] + side * 5.0, base[1] - 3.0, base[2] + 2.0 + r), 2.4, 4, "#1d4c42")
    return m


# --- Chests ----------------------------------------------------------------

def chest_extra(race, rank):
    A = _a()
    r = RANKS.index(rank)
    m = Mesh()
    if race == "orc":
        for side in (-1, 1):
            x = side * (SHOULDER_X + 1.0)
            m += cone((x, 0.4, SHOULDER_Z + 4.0), (x + side * 1.0, 0.4, SHOULDER_Z + 8.0 + 3.0 * r), 1.9, 4, BONE)
        if r >= 1:
            m += sphere(A.front(HIP_Z + 5.0, 2.8), (2.0, 1.4, 2.2), 5, 3, BONE)
            m += box(A.front(44, 2.2), (2.0, 1.0, 2.0), IRON_LIGHT)
    elif race == "troll":
        for side in (-1, 1):
            m += sphere((side * (SHOULDER_X + 1.0), 0.6, SHOULDER_Z + 4.0), (5.4, 4.6, 3.6), 5, 3, MOSS)
        m += box(A.front(44, 1.8), (13.0, 2.4, 9.0), STONE if r else FUR, top_scale=(0.9, 0.8))
        if r >= 1:
            m += box(A.front(38, 1.8, 5.0), (7.0, 2.0, 6.0), STONE_DARK)
        m += A.skirt(HIP_Z + 3.0, HIP_Z - 4.0, (10.4, 7.4), (11.6, 8.8), FUR_LIGHT, n=9, points=1, seed=4)
    elif race == "demon":
        for side in (-1, 1):
            x = side * (SHOULDER_X + 1.0)
            m += cone((x, 0.4, SHOULDER_Z + 4.0), (x + side * 2.0, 0.4, SHOULDER_Z + 10.0 + 3.0 * r), 2.0, 4, HORN)
            m += cone((x + side * 4.0, 0.4, SHOULDER_Z + 2.0), (x + side * 8.0 + side * r, 0.4, SHOULDER_Z + 5.5 + 2.0 * r), 1.6, 4, HORN)
        if r >= 1:
            pts = [A.front(51, 1.8, -9.0), A.front(44, 2.6, -2.0), A.front(36, 2.4, 6.0), A.front(32, 2.0, 9.0)]
            m += tube(pts, [1.0] * 4, 4, IRON_LIGHT)
        if r == 2:
            m += sphere(A.front(40, 2.4), (2.6, 1.4, 2.6), 5, 3, EMBER, glow=True)
    elif race == "goblin":
        m += box(A.front(46, 2.0, -3.0), (6.0, 1.2, 5.0), "#8a6a30")
        m += box(A.front(40, 2.0, 4.0), (5.0, 1.2, 4.0), "#5a6a3a")
        for k in range(3 + r):
            m += sphere(A.front(HIP_Z + 6.0, 2.6, -8.0 + k * 5.5), (1.2, 1.0, 1.6), 4, 3, BONE)
        if r >= 1:
            for side in (-1, 1):
                x = side * (SHOULDER_X + 1.0)
                m += cone((x, 0.4, SHOULDER_Z + 4.0), (x + side * 1.0, 0.4, SHOULDER_Z + 7.0 + 2.0 * r), 1.6, 4, IRON_LIGHT)
    elif race == "kingdom":
        m += box(A.front(40, 2.6), (12.0, 1.2, 20.0), "#8c2a2e")
        m += box(A.front(40, 3.2), (12.4, 0.6, 1.0), "#e0b440")
        d = A.front(42, 3.6)
        for k in range(4):
            a = math.radians(90 * k)
            m += box((d[0] + 2.2 * math.cos(a), d[1], d[2] + 2.2 * math.sin(a)), (2.4, 0.8, 2.4), "#e0b440")
        m += box(d, (2.6, 1.0, 2.6), "#e0b440")
        if r >= 1:
            for side in (-1, 1):
                m += sphere((side * (SHOULDER_X + 1.0), 0.6, SHOULDER_Z + 3.0), (4.0, 3.4, 2.4), 5, 3, "#e0b440" if r == 2 else "#9aa0aa")
    elif race == "skeleton":
        for side in (-1, 1):
            x = side * (SHOULDER_X + 1.0)
            m += sphere((x, 0.6, SHOULDER_Z + 4.0), (4.0, 3.6, 3.4), 5, 3, BONE)
            m += cone((x + side * 2.0, 0.6, SHOULDER_Z + 6.0), (x + side * 4.0, 0.6, SHOULDER_Z + 9.0 + 2.0 * r), 1.4, 4, BONE_DARK)
        for row in range(2 + r):
            z = 46.0 - row * 3.6
            m += box(A.front(z, 2.0, 0.0), (11.0 - row * 1.2, 1.0, 1.6), BONE_DARK, top_scale=(1.0, 0.7))
    else:
        for row in range(3 + r):
            z = 36.0 + row * 3.4
            for k in range(-2, 3):
                m += box(A.front(z, 1.6, k * 4.0 + (2.0 if row % 2 else 0.0)), (3.8, 1.0, 3.0),
                         "#2f7a68" if (k + row) % 2 else "#1d4c42", top_scale=(1.0, 0.6))
        for side in (-1, 1):
            x = side * (SHOULDER_X + 1.0)
            m += cone((x, 0.4, SHOULDER_Z + 4.0), (x + side * 1.0, 0.4, SHOULDER_Z + 9.0 + 2.0 * r), 2.2, 4, "#1d4c42" if r < 2 else GOLD)
    return m


# --- Gloves ----------------------------------------------------------------

def gloves_extra(race, rank):
    r = RANKS.index(rank)
    m = Mesh()
    if race == "orc":
        for dx in (-2.4, 0.0, 2.4):
            m += cone((dx, 4.2, FIST_Z + 2.6), (dx, 5.6 + 1.0 * r, FIST_Z + 3.6), 1.0, 3, IRON_LIGHT)
    elif race == "troll":
        m += box((0, 4.6, FIST_Z + 1.4), (6.4, 2.0, 2.4), STONE if r else FUR_LIGHT)
        m += sphere((0, 1.4, -9.0), (4.6, 3.6, 3.4), 5, 3, MOSS)
    elif race == "demon":
        for dx in (-2.4, 0.0, 2.4):
            m += cone((dx, 4.0, FIST_Z - 1.0), (dx, 7.4 + 1.0 * r, FIST_Z - 2.2), 1.0, 3, HORN)
        m += cone((4.0, 0.6, -8.0), (6.4, 0.8, -4.5), 1.4, 3, HORN)
    elif race == "goblin":
        for dx in (-2.4, 0.0, 2.4):
            m += cone((dx, 4.0, FIST_Z - 0.5), (dx, 6.0 + 0.8 * r, FIST_Z - 1.4), 0.9, 3, IRON_LIGHT)
    elif race == "kingdom":
        m += box((0, 4.6, -6.0), (5.6, 1.0, 2.0), GOLD if r else "#8c2a2e", top_scale=(1.0, 0.6))
    elif race == "skeleton":
        for dx in (-2.4, 0.0, 2.4):
            m += box((dx, 4.2, FIST_Z + 1.0), (1.4, 1.4, 2.4 + 0.6 * r), BONE, top_scale=(0.8, 0.8))
    else:
        for dx in (-2.6, 0.0, 2.6):
            m += cone((dx, 4.2, FIST_Z - 1.0), (dx, 7.8 + 1.0 * r, FIST_Z - 2.4), 1.1, 3, CLAW)
        for k in range(3):
            m += box((0, 4.6, -3.0 - k * 3.0), (5.4, 1.0, 2.6), "#1d4c42" if r < 2 else GOLD, top_scale=(1.0, 0.6))
    return m


# --- Pants (the hips only: the legs swing) -----------------------------------

def pants_extra(race, rank):
    r = RANKS.index(rank)
    m = Mesh()
    if race == "orc":
        for dx in (-6.0, -2.0, 2.0, 6.0):
            m += cone((dx, 8.4, HIP_Z - 5), (dx, 9.2, HIP_Z - 12.0), 2.0, 3, FUR_LIGHT)
    elif race == "troll":
        for dx in (-7.0, -3.5, 0.0, 3.5, 7.0):
            m += cone((dx, 8.6, HIP_Z - 3), (dx, 9.6, HIP_Z - 11.0 - r), 2.2, 3, FUR)
    elif race == "demon":
        m += box((0, 9.6, HIP_Z + 1.6), (5.0, 1.4, 4.4), IRON_LIGHT)
        for side in (-1, 1):
            m += cone((side * 10.0, 3.0, HIP_Z + 3), (side * 14.0, 3.0, HIP_Z + 6.0), 1.6, 3, HORN)
    elif race == "goblin":
        for dx in (-6.0, -2.0, 2.0, 6.0):
            m += box((dx, 8.6, HIP_Z - 4.0), (2.6, 1.0, 5.0 + r), "#5a5a2c" if r < 2 else "#5a3a26", top_scale=(1.0, 0.6))
        m += sphere((-7.0, 9.4, HIP_Z - 1.0), (1.6, 1.0, 1.6), 4, 3, BONE)
    elif race == "kingdom":
        m += box((0, 9.2, HIP_Z - 3.0), (8.0, 1.0, 9.0 + r), "#8c2a2e", top_scale=(1.0, 0.7))
        m += box((0, 9.8, HIP_Z - 7.0 - r), (8.2, 0.6, 1.0), "#e0b440")
    elif race == "skeleton":
        for dx in (-6.0, -2.0, 2.0, 6.0):
            m += box((dx, 8.6, HIP_Z - 3.0), (2.4, 1.0, 5.0 + r), "#46585a", top_scale=(1.0, 0.6))
        m += box((0, 9.4, HIP_Z + 1.0), (4.0, 1.2, 3.0), BONE_DARK)
    else:
        for k in range(3 + r):
            m += box((0, 9.0 - k * 0.3, HIP_Z + 2.0 - k * 2.0), (8.0 - k * 0.8, 1.0, 2.0),
                     "#2f7a68" if k % 2 else "#1d4c42", top_scale=(1.0, 0.6))
    return m


# --- The gods' echoes (specs/god-echoes.md, Ricardo 2026-11-12) ------------------------------------------
# Each race copies its god's one bold shape, made in the race's own materials, one mark per soldier: a Grunt
# wears it small and painted on its helm or belt (never on the chest: the arms cover it in the guard), a
# Champion as a made piece in its armor's own tones (bone, iron), an Elite as the clearest piece in its god's
# color. The race and the rank read first, the god second, and nobody looks like a boss.
SKRABBA_GOLD = "#e0ac34"
SKRABBA_GOLD_DARK = "#7a5618"
MORWEN_ICE = "#a8e0f0"
GORTHAK_BLOOD = "#7a1414"
GORTHAK_BLOOD_DARK = "#3a0a0a"
ULGRIM_INDIGO = "#3a3866"
ULGRIM_INDIGO_DARK = "#26244a"
ULGRIM_CYAN = "#5ad8d0"
ULGRIM_CYAN_LIGHT = "#a6f4ee"
ZUL_BLACK = "#140e10"
ZUL_ORANGE = "#ff7a22"
SUN_WHITE = "#f6f0dc"
# A Grunt's paint: a dull whitewash and soot, never gold and never glowing.
PAINT = "#d2c8a8"
PAINT_DARK = "#241c1a"
CAP_BROWN = "#3e2418"
CAP_BROWN_DARK = "#24140e"


def _disc(cx, cz, y, r, thick, color, n=10, glow=False):
    from mesh import slab
    pts = [(cx + r * math.cos(k * 2 * math.pi / n), cz + r * math.sin(k * 2 * math.pi / n)) for k in range(n)]
    return slab(pts, thick, color, axis="y", glow=glow, center=(0, y, 0))


def _arc(cx, cz, y, r, a0, a1, rad, color, steps=8):
    pts = [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * k / steps)), y,
            cz + r * math.sin(math.radians(a0 + (a1 - a0) * k / steps))) for k in range(steps + 1)]
    return tube(pts, [rad] * (steps + 1), 4, color)


def _hand(color, s=1.0, thick=0.7):
    """Skrabba's hand as a print: flat across y facing the camera, the palm at the origin, the fingers spread
    up and the thumb out to the side (pointing down it read as a fringe)."""
    m = box((0, 0, 0), (7.0 * s, thick, 6.0 * s), color, top_scale=(1.0, 1.0))
    for k, (dx, ang) in enumerate(((-2.7, -24), (-0.9, -8), (0.9, 8), (2.7, 24))):
        ln = (6.4 if k in (1, 2) else 5.2) * s
        base = 2.6 * s
        m += box((dx * s, 0, base + ln / 2), (1.7 * s, thick, ln), color).rot("y", ang, about=(dx * s, 0, base))
    m += box((3.4 * s, 0, -1.4 * s + 2.5 * s), (1.9 * s, thick, 5.0 * s), color).rot("y", 55, about=(3.4 * s, 0, -1.4 * s))
    return m


def _bold_hand(color, dark, s, at):
    """A hand with a darker rim behind it, so it reads as one bold shape at game size."""
    x, y, z = at
    return (_hand(dark, s * 1.14, 0.5).move(x, y - 0.5, z - 0.4 * s) + _hand(color, s, 0.7).move(x, y, z))


def _clock_piece(cx, cz, y, r, spans, ticks, ring, tick, rad, tilt, lean):
    """A broken piece of Morwen's clock ring standing behind the head: arcs with radial hour ticks, turned
    `tilt` degrees across the picture and leaning `lean` back, so it reads as a clock, not a halo."""
    m = Mesh()
    for a0, a1 in spans:
        m += _arc(cx, cz, y, r, a0, a1, rad, ring, steps=max(3, int((a1 - a0) / 12)))
    for ang in ticks:
        a = math.radians(ang)
        p0 = (cx + r * math.cos(a), y + 0.4, cz + r * math.sin(a))
        p1 = (cx + (r - 3.8) * math.cos(a), y + 0.4, cz + (r - 3.8) * math.sin(a))
        m += tube([p0, p1], [rad * 1.0, rad * 0.8], 4, tick)
    return m.rot("y", tilt, about=(cx, y, cz)).rot("x", lean, about=(cx, y, cz))


def _painted(mesh, angle, dz, out, lean=20.0):
    """A flat painted mark (built facing +y around the origin) laid on the skull at `angle` and height hz(dz)."""
    A = _a()
    p = A.on_skull(angle, A.hz(dz), out)
    m = mesh.rot("x", lean)
    if angle == 180:
        m = m.rot("z", 180)
    return m.move(*p)


def _lens(w, h, z0=0.0):
    pts = []
    for k in range(14):
        t = k * 2 * math.pi / 14
        pts.append((w * math.sin(t) * abs(math.sin(t)) ** 0.4, z0 + h * math.cos(t)))
    return pts


def _upright_eye(s, lid, iris, slit, slit_glow, lash, y=0.0, z0=0.0):
    """Zul'Vahar's upright eye: a lens with a slit pupil, lash spikes fanning up. Facing +y."""
    from mesh import slab
    m = slab(_lens(3.4 * s, 5.4 * s, z0), 0.6, lid, axis="y", center=(0, y, 0))
    m += slab(_lens(2.4 * s, 4.2 * s, z0), 0.6, iris, axis="y", center=(0, y + 0.3, 0))
    m += box((0, y + 0.7, z0), (0.9 * s, 0.4, 4.0 * s), slit, glow=slit_glow)
    if lash:
        for ang in (-60, -30, 0, 30, 60):
            a = math.radians(ang)
            sx, sz = 3.4 * s * math.sin(a), z0 + 5.0 * s * math.cos(a)
            m += cone((sx, y, sz), (sx + 2.6 * s * math.sin(a), y + 0.2, sz + 2.4 * s * math.cos(a)), 0.7 * s + 0.1, 3,
                      lash)
    return m


def _sun(s, rim, face, ray, at):
    x, y, cz = at
    m = _disc(x, cz, y, 5.2 * s, 0.8, rim, n=12)
    m += _disc(x, cz, y - 0.5, 3.4 * s, 0.6, face, n=10)
    for k in range(8):
        a = k * math.pi / 4 + math.pi / 8
        p0 = (x + 5.0 * s * math.cos(a), y, cz + 5.0 * s * math.sin(a))
        p1 = (x + 8.0 * s * math.cos(a), y, cz + 8.0 * s * math.sin(a))
        m += cone(p0, p1, 1.0 * s + 0.1, 3, ray)
    return m


def _maw(s, mouth, lip, fang, at):
    """Gor'Thak's fanged maw: a dark mouth in a rim, fangs down from the top and up from the bottom."""
    from mesh import slab
    x, y, cz = at
    pts = [(x + 4.0 * s * math.cos(t), cz + 2.4 * s * math.sin(t)) for t in [k * 2 * math.pi / 10 for k in range(10)]]
    m = slab(pts, 0.6, mouth, axis="y", center=(0, y, 0))
    m += slab([(x + (u - x) * 1.15, cz + (v - cz) * 1.25) for u, v in pts], 0.4, lip, axis="y", center=(0, y - 0.3, 0))
    for dx in (-2.4, -0.8, 0.8, 2.4):
        m += cone((x + dx * s, y + 0.4, cz + 2.0 * s), (x + dx * s, y + 0.5, cz - 0.2 * s), 0.7 * s, 3, fang)
        m += cone((x + (dx + 0.8) * s, y + 0.4, cz - 2.0 * s), (x + (dx + 0.8) * s, y + 0.5, cz - 0.2 * s), 0.6 * s, 3,
                  fang)
    return m


def _bull_horns(s, color, tip):
    A = _a()
    m = Mesh()
    for side in (-1, 1):
        base = A.on_skull(side * 85, A.hz(3.5), 1.6)
        path = [base, (base[0] + side * 5.0 * s, base[1], base[2] + 0.8 * s),
                (base[0] + side * 8.6 * s, base[1] + 0.6 * s, base[2] + 4.4 * s),
                (base[0] + side * 9.2 * s, base[1] + 1.2 * s, base[2] + 9.0 * s)]
        m += tube(path, [2.4 * s, 1.9 * s, 1.3 * s, 0.0], 5, color)
        if tip:
            m += cone((base[0] + side * 9.0 * s, base[1] + 0.9 * s, base[2] + 6.6 * s),
                      (base[0] + side * 9.2 * s, base[1] + 1.2 * s, base[2] + 9.2 * s), 0.9 * s, 4, tip)
    return m


def _mushroom_cap(s, cap, stalk, spot, lift=3.0, spot_size=1.0):
    A = _a()
    top = A.SKULL_TOP + lift * s
    m = sphere((0, -0.6, top + 1.4 * s), (9.0 * s, 7.6 * s, 3.0 * s), 8, 3, cap)
    m += column([(top - 0.6 * s, 7.6 * s, 6.4 * s), (top + 0.2 * s, 9.2 * s, 7.8 * s)], 8, stalk)
    # The spots sit on the cap's surface (they were sunk inside it before).
    for ang, dz in ((30, 3.9), (150, 3.8), (270, 4.0)):
        a = math.radians(ang)
        m += sphere((5.4 * s * math.sin(a), -0.6 + 4.6 * s * math.cos(a), top + dz * s), (1.3 * s * spot_size, 1.1 * s * spot_size, 0.6 * s), 4, 2,
                    spot)
    return m


def echo_extra(race, rank, slot):
    """The god's mark this race and rank wear on this piece, or None."""
    A = _a()
    m = Mesh()
    if race == "goblin" and slot == "chest":
        # Skrabba's giant gold hand slapped on the belt, the palm on the tabard or the hem, the fingers up.
        if rank == "elite":
            m += _bold_hand(SKRABBA_GOLD, SKRABBA_GOLD_DARK, 1.1, (0, A.front(HIP_Z + 2.4, 5.2)[1], HIP_Z - 2.6))
        elif rank == "champion":
            # Cut from scrap iron and riveted over the buckle.
            iron = PALETTES[race][rank]["SCRAP"]
            m += _bold_hand(IRON_LIGHT, iron, 0.85, (0, A.front(HIP_Z + 2.2, 4.0)[1], HIP_Z - 1.6))
        else:
            m += _hand(PAINT, 0.72, 0.4).move(0, A.front(HIP_Z + 3.8, 2.8)[1], HIP_Z - 0.4)
    elif race == "skeleton":
        if slot == "helm" and rank == "elite":
            # A broken piece of Morwen's clock ring standing behind the head off to one side, a bracket beside the
            # helm (centred on the head it read as a halo), its hour ticks in her ice blue.
            m += _clock_piece(-9.0, A.hz(2.0), -11.0, 20.0, [(96, 160), (176, 212)], (110, 140, 190),
                              BONE, MORWEN_ICE, 1.5, 0, 10)
        elif slot == "helm" and rank == "champion":
            m += _clock_piece(-8.0, A.hz(1.0), -10.0, 16.5, [(104, 186)], (125, 155), BONE, BONE_DARK, 1.35, 0, 10)
        elif slot == "helm" and rank == "grunt":
            # A clock face daubed on the cap's brow: a pale dial, two soot hands.
            dial = _disc(0, 0, 0, 2.8, 0.4, PAINT, n=10)
            dial += box((0, 0.3, 1.0), (0.7, 0.3, 2.2), PAINT_DARK)
            dial += box((0.9, 0.3, 0.0), (1.9, 0.3, 0.7), PAINT_DARK)
            m += _painted(dial, 0, 5.6, 1.9)
    elif race == "orc":
        if slot == "helm" and rank == "elite":
            m += _bull_horns(1.0, BONE, HORN)
        elif slot == "helm" and rank == "champion":
            m += _bull_horns(0.72, PALETTES[race][rank]["SCRAP"], None)
        elif slot == "chest" and rank == "elite":
            # A fanged maw forged as the belt plate over the skull buckle.
            m += _maw(1.0, GORTHAK_BLOOD_DARK, GORTHAK_BLOOD, BONE, (0, A.front(HIP_Z + 2.4, 4.9)[1], 28.4))
        elif slot == "chest" and rank == "grunt":
            # A maw daubed on the belt knot: a soot mouth and whitewash fangs.
            m += _maw(0.85, PAINT_DARK, PAINT, PAINT, (0, A.front(HIP_Z + 3.8, 3.0)[1], HIP_Z + 3.8))
    elif race == "troll":
        if slot == "helm" and rank == "elite":
            m += _mushroom_cap(1.0, ULGRIM_INDIGO, ULGRIM_INDIGO_DARK, ULGRIM_CYAN)
        elif slot == "helm" and rank == "champion":
            m += _mushroom_cap(0.86, CAP_BROWN, CAP_BROWN_DARK, BONE, lift=3.0, spot_size=1.9)
        elif slot == "helm" and rank == "grunt":
            # Mushroom spots daubed on the cap's crown.
            for ang, d in ((0, 3.6), (120, 4.0), (240, 3.4), (60, 0.0)):
                a = math.radians(ang)
                m += sphere((d * math.sin(a), -0.4 + d * math.cos(a), A.SKULL_TOP + 2.6 - 0.12 * d * d),
                            (2.6, 2.3, 0.9), 5, 2, PAINT)
        elif slot == "chest" and rank == "elite":
            # A crystal grown from the back, up past the shoulders.
            b = A.back(48, 1.0, 2.5)
            m += cone(b, (b[0] + 2.4, b[1] - 3.4, b[2] + 16.0), 3.6, 4, ULGRIM_CYAN)
            m += cone((b[0] + 3.6, b[1] - 0.4, b[2] + 1.0), (b[0] + 6.4, b[1] - 2.2, b[2] + 10.0), 1.8, 4,
                      ULGRIM_CYAN_LIGHT)
            b2 = A.back(45, 1.0, -3.5)
            m += cone(b2, (b2[0] - 3.0, b2[1] - 2.4, b2[2] + 8.0), 2.2, 4, "#3aa8a8")
    elif race == "demon":
        if slot == "chest" and rank == "elite":
            z0 = 46.0
            m += _upright_eye(1.0, ZUL_ORANGE, ZUL_BLACK, ZUL_ORANGE, True, ZUL_BLACK, A.front(z0, 2.8)[1], z0)
        elif slot == "helm" and rank == "champion":
            # The eye forged on the brow in iron, a bone lid.
            m += _painted(_upright_eye(0.52, BONE, HORN, BONE_DARK, False, HORN), 0, 5.6, 2.4)
        elif slot == "helm" and rank == "grunt":
            from mesh import slab
            eye = slab(_lens(1.6, 2.6), 0.4, PAINT, axis="y") + box((0, 0.3, 0), (0.6, 0.3, 2.2), PAINT_DARK)
            m += _painted(eye, 0, 5.4, 1.9)
    elif race == "dragonkin":
        if slot == "chest" and rank == "elite":
            # A small sun disc on the upper back: gold rim, white face, short rays.
            m += _sun(1.0, GOLD, SUN_WHITE, GOLD, (0, A.back(48, 1.6)[1], 56.0))
        elif slot == "chest" and rank == "champion":
            m += _sun(0.72, IRON_LIGHT, BONE, IRON_LIGHT, (0, A.back(48, 1.6)[1], 54.5))
        elif slot == "helm" and rank == "grunt":
            sun = _disc(0, 0, 0, 2.2, 0.4, PAINT, n=10)
            for k in range(8):
                a = k * math.pi / 4
                sun += box((3.4 * math.cos(a), 0, 3.4 * math.sin(a)), (0.9, 0.4, 0.9), PAINT)
            m += _painted(sun, 180, 5.0, 1.8)
    return m if m.tris.size else None


EXTRAS = {"helm": helm_extra, "chest": chest_extra, "gloves": gloves_extra, "pants": pants_extra}


# --- The Elite's open war helm ----------------------------------------------

# Races whose Elite wears no cape (art review 2026-11-10: every Elite was the same caped dark knight).
NO_CAPE = ("troll", "goblin", "dragonkin")


def elite_open_helm():
    """The Elite's war helm, open over the face so the race shows (art review 2026-11-10: closed, every
    race's Elite read as a human dark knight): a dome to the brow, a brow band, cheek plates and a crest."""
    A = _a()
    m = A.helm_shell(2.4, A.hz(0.6), A.WAR_IRON)
    rx, ry = A.H.skull_radius(A.hz(0.6), 2.4)
    m += A.ring_band(A.hz(0.0), A.hz(2.2), rx + 0.7, ry + 0.7, A.WAR_IRON_MID, n=10)
    for side in (-1, 1):
        m += box(A.on_skull(side * 84, A.hz(-3.2), 2.4), (2.2, 6.0, 7.5), A.WAR_IRON_MID)
    m += tube([A.on_skull(0, A.hz(3), 2.8), (0, -1, A.SKULL_TOP + 3.6), A.on_skull(180, A.hz(3), 2.8)], [1.6, 2.2, 1.6], 4,
              A.WAR_IRON_MID)
    for k in range(4):
        z = A.SKULL_TOP + 2.4 - k * 0.1
        y = -1.0 - 3.6 * (k - 1.5)
        m += cone((0, y, z + 1.2), (0, y - 0.6, z + 6.0), 1.5, 4, A.WAR_IRON_LIGHT)
    return m


# --- The skeleton Grunt shows its bones (to-do sweep 2026-11-12, "Monster art") -------------
# The Grunt of the dead wears only what was left on it in the grave: a torn shroud over one shoulder, a rope belt
# and a rag at the hips, a strip of rag round a wrist and an ankle. The ribs, arms and shins of the skeleton's own
# body show through, so a skeleton Grunt reads as bones at a glance; the Champion and Elite keep their plate.
SKEL_RAG = "#4a5654"
SKEL_RAG_DARK = "#2e3836"
SKEL_ROPE = "#a8a690"


def skeleton_grunt_shroud():
    A = _a()
    m = Mesh()
    # A strip of shroud from the left shoulder across the chest to the right hip, leaving the ribs bare.
    m += tube([(-SHOULDER_X, 0.0, SHOULDER_Z + 1.0), A.front(44, 1.8, -4.0), A.front(34, 1.8, 4.0), A.front(HIP_Z + 4.0, 1.6, 9.0)],
              [2.6, 2.4, 2.4, 2.2], 4, SKEL_RAG)
    m += tube([(-SHOULDER_X, 0.0, SHOULDER_Z + 1.0), (-4.0, -5.4, 42.0), (6.0, -5.0, HIP_Z + 4.0)], [2.6, 2.4, 2.2], 4, SKEL_RAG)
    m += A.pauldron(-1, SKEL_RAG_DARK, 0.6, SKEL_RAG, layers=1)
    m += A.torso_band(HIP_Z + 2.5, HIP_Z + 4.6, 1.2, SKEL_ROPE)
    m += A.skirt(HIP_Z + 3.0, HIP_Z - 4.5, (9.6, 6.8), (10.4, 7.6), SKEL_RAG_DARK, n=9, points=1, seed=12)
    return m


def skeleton_grunt_strips():
    A = _a()
    m = A.cuff(-12.0, 4.6, SKEL_RAG, 2.4, 0.4)
    m += A.cuff(-15.0, 4.4, SKEL_RAG_DARK, 1.4, 0.3)
    return m


def skeleton_grunt_rags(frame):
    A = _a()

    def per_leg(side):
        shin = H.shin_tube(side, 4.4, 4.2, SKEL_RAG_DARK, z0=H.ANKLE_Z + 7.0, z1=H.ANKLE_Z + 3.0) if side < 0 else None
        return None, shin, None
    hips = A.skirt(HIP_Z + 1.0, HIP_Z - 8.0, (9.0, 6.4), (10.0, 7.2), SKEL_RAG, n=8, points=1, seed=13)
    return H.legs_piece(frame, per_leg, hips)


BONE_SHOWING = {("skeleton", "grunt", "chest"): skeleton_grunt_shroud, ("skeleton", "grunt", "gloves"): skeleton_grunt_strips,
                ("skeleton", "grunt", "pants"): skeleton_grunt_rags}


# --- Building the pieces -------------------------------------------------------

def make(race, rank, slot):
    """The function drawing one piece: the shared piece in the race's palette, with the race's features on it."""
    base_name = BASE[rank][slot]
    piece = f"{race}_{rank}_{slot}"
    palette = PALETTES[race][rank]
    extra = EXTRAS[slot]

    def draw(*args):
        A = _a()
        base = elite_open_helm if base_name == "elite_warhelm" else getattr(A, base_name)
        if (race, rank, slot) in BONE_SHOWING:
            base = BONE_SHOWING[(race, rank, slot)]
        swaps = dict(palette)
        if rank == "elite" and slot == "chest" and race in NO_CAPE:
            swaps["cape"] = lambda *_a, **_k: Mesh()
        saved = {k: getattr(A, k) for k in swaps}
        for k, v in swaps.items():
            setattr(A, k, v)
        try:
            mesh = base(*args)
        finally:
            for k, v in saved.items():
                setattr(A, k, v)
        add = extra(race, rank)
        mesh = mesh + add if add is not None else mesh
        echo = echo_extra(race, rank, slot)
        return mesh + echo if echo is not None else mesh
    draw.__name__ = piece
    globals()[piece] = draw
    return draw


SETS = {}
PIECES = {}
for _race in NAMES:
    for _rank in RANKS:
        _set = f"{_race}_{_rank}"
        SETS[_set] = {}
        for _i, _slot in enumerate(("helm", "chest", "gloves", "pants")):
            _id = f"{_race}_{_rank}_{_slot}"
            SETS[_set][_slot] = (_id, make(_race, _rank, _slot))
            _name = NAMES[_race][_rank][("helm", "chest", "gloves", "pants").index(_slot)]
            PIECES[_id] = (_name, SLOT_INDEX[_slot], *STATS[_rank][_slot], _race, _rank)
