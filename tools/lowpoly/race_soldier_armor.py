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
from mesh import Mesh, box, cone, sphere, tube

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
        return mesh + add if add is not None else mesh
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
