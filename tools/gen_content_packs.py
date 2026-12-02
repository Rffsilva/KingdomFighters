#!/usr/bin/env python3
"""Writes data/packs/packs.json: which res:// art and music goes into which web content pack (docs/tech.md,
"Content packs"). Everything not listed stays in the core.

    python3 tools/gen_content_packs.py [--sizes build/sizes.json]

`--sizes` is the file `tools/split_web_packs.py --sizes-json` writes (export bytes per source path); without it the
size of the files on disk stands in. The table is derived from the data (dungeon themes, world regions, gods, unit
kits, archetypes), so a new boss or set lands in the pack of its place; run it again after adding content.

Packs (about 40):
  music_menus, music_modes          title, courtyard, hall, training / arena, battle, siege, the generic boss
  kingdom_army                      the Kingdom's soldiers (Battles)
  <race>_base                       a race's bodies and unit gear, its place tracks (dungeon and land)
  <race>_dungeon                    the three dungeon bosses: bodies, gear, music
  <race>_land                       the land's field bosses: bodies, gear, music
  god_<god>                         one god: body, gear, music
  gear_t<tier><letter>              the tiered sets and every other piece a chest can give (tiers 1 to 4), in chunks
The core keeps the ten archetypes' starting kits, the NPCs', the Kingdom's soldiers', the tutorial's and the
fighters' gear (the "core" list at the top of the file, which the test checks).
"""
import argparse
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RACES = ["goblin", "skeleton", "troll", "orc", "demon", "dragonkin"]
## Data folders whose gear is the core's (the first hour: kits, NPCs, the army, the tutorial).
CORE_DATA = ["data/archetypes", "data/npc_gear", "data/tutorial", "data/fighters", "data/form_gear",
        "data/survivors"]
## Packs larger than this (MB) are split further when they are chunks of gear.
CHUNK_MB = 11.0
GODS = {  # god id -> (unit, music tracks)
    "aurelion": ("dragonkin_aurelion", ["boss_aurelion", "boss_aurelion_1", "boss_aurelion_2", "boss_aurelion_3", "boss_aurelion_4", "boss_aurelion_5"]),
    "gorthak": ("orc_gorthak", ["gorthak_1", "gorthak_2", "gorthak_3", "gorthak_4", "gorthak_5"]),
    "morwen": ("skeleton_morwen", ["boss_morwen"]),
    "skrabba": ("goblin_skrabba", ["boss_skrabba"]),
    "ulgrim": ("troll_ulgrim", ["ulgrim_1", "ulgrim_2", "ulgrim_3", "ulgrim_4", "ulgrim_5"]),
    "zul_vahar": ("demon_zulvahar", ["ember_zulvahar"]),
}
MENU_TRACKS = ["title", "courtyard", "hall", "training"]
MODE_TRACKS = ["arena", "battle", "siege", "siege_fight", "boss"]


def rd(path):
    with open(os.path.join(ROOT, path), encoding="utf-8", errors="replace") as f:
        return f.read()


def tres_files(base):
    for d, _, files in os.walk(os.path.join(ROOT, base)):
        for f in sorted(files):
            if f.endswith(".tres"):
                yield os.path.relpath(os.path.join(d, f), ROOT)


def scan_items():
    """res path of a data .tres -> {kind, folder, tier} for every ArmorData and WeaponData."""
    items = {}
    for path in tres_files("data"):
        text = rd(path)
        head = text[:300]
        kind = "armor" if 'script_class="ArmorData"' in head else "weapon" if 'script_class="WeaponData"' in head else ""
        if not kind:
            continue
        ident = re.search(r'^id = &"([^"]+)"', text, re.M)
        art = re.search(r'^art_id = &"([^"]+)"', text, re.M)
        tier = re.search(r"^tier = (\d+)", text, re.M)
        if not ident:
            continue
        folder = (art.group(1) if art and kind == "armor" else ident.group(1))
        items["res://" + path] = {"kind": kind, "folder": ("art/armor/" if kind == "armor" else "art/weapons/") + folder,
                "tier": int(tier.group(1)) if tier else 0, "file": path}
    return items


def refs(path, items, seen=None):
    """The item folders a data file reaches through its ext_resources (one level of sub-resources too)."""
    out = set()
    seen = seen if seen is not None else set()
    if path in seen or not os.path.exists(os.path.join(ROOT, path)):
        return out
    seen.add(path)
    for res in re.findall(r'path="(res://[^"]+\.tres)"', rd(path)):
        if res in items:
            out.add(items[res]["folder"])
        elif res.startswith("res://data/") and ("/weapons/" in res or "/armor/" in res or "/units/" in res or "/bosses/" in res):
            out |= refs(res[6:], items, seen)
    return out


def size_of(folder, sizes):
    if sizes:
        return sum(z for s, z in sizes.items() if s == folder or s.startswith(folder + "/") or s.startswith(folder + "."))
    total = 0
    full = os.path.join(ROOT, folder)
    if os.path.isdir(full):
        for d, _, files in os.walk(full):
            total += sum(os.path.getsize(os.path.join(d, f)) for f in files if f.endswith(".png"))
    elif os.path.exists(full):
        total = os.path.getsize(full)
    return total


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--sizes", default="")
    ap.add_argument("--out", default=os.path.join(ROOT, "data/packs/packs.json"))
    args = ap.parse_args()
    sizes = json.load(open(args.sizes)) if args.sizes else None

    items = scan_items()
    armor_dirs = sorted(d for d in os.listdir(os.path.join(ROOT, "art/armor")) if os.path.isdir(os.path.join(ROOT, "art/armor", d)))
    weapon_dirs = sorted(d for d in os.listdir(os.path.join(ROOT, "art/weapons")) if os.path.isdir(os.path.join(ROOT, "art/weapons", d)))
    gear_folders = ["art/armor/" + d for d in armor_dirs] + ["art/weapons/" + d for d in weapon_dirs]
    body_dirs = sorted(d for d in os.listdir(os.path.join(ROOT, "art/human")) if os.path.isdir(os.path.join(ROOT, "art/human", d)))

    pack_of = {}  # a folder or file (no res://) -> pack id, "" for the core
    packs = {}

    def pack_race(pack):
        if pack.startswith("god_"):
            unit = GODS.get(pack[4:], ("",))[0]
            return next((r for r in RACES if unit.startswith(r + "_")), None)
        return next((r for r in RACES if pack.startswith(r + "_")), None)

    def put(pack, path):
        if not os.path.exists(os.path.join(ROOT, path)):
            return  # an item with no art of its own
        if path in pack_of and pack_of[path] != pack:
            if pack_of[path] == "":
                return  # the core keeps what it has: a kit's piece is not moved out by a boss that also wears it
            ra, rb = pack_race(pack), pack_race(pack_of[path])
            race = ra if ra and ra == rb else None
            if race is None:
                raise SystemExit("%s is wanted by %s and %s" % (path, pack_of[path], pack))
            pack = race + "_base"  # a piece two places of one race wear is the race's
        pack_of[path] = pack
        packs.setdefault(pack, [])

    # 1. The core's gear.
    for base in CORE_DATA:
        for path in tres_files(base):
            for folder in refs(path, items):
                if os.path.isdir(os.path.join(ROOT, folder)):
                    pack_of[folder] = ""
    for folder in gear_folders:
        name = folder.split("/")[-1]
        if name.startswith(("npc_", "tutorial_")) or name in ("fists",):
            pack_of[folder] = ""
    # The Kingdom's soldiers fight in Battles only: their own pack, asked for at the battle's entry.
    for folder in gear_folders:
        if folder.split("/")[-1].startswith("kingdom_") and pack_of.get(folder) != "":
            put("kingdom_army", folder)

    # 2. Units: the races' bodies, bosses and gods.
    units = {}
    for path in tres_files("data/units"):
        units[os.path.basename(path)[:-5]] = path
    god_units = {g[0]: gid for gid, g in GODS.items()}
    dungeon_bosses = {}  # unit -> dungeon id
    dungeon_music = {}
    for path in tres_files("data/dungeons/themes"):
        if path.count("/") != 3:
            continue
        text = rd(path)
        ident = re.search(r'^id = &"([^"]+)"', text, re.M).group(1)
        for b in re.findall(r'&"([a-z_]+)"', re.search(r"^bosses = .*$", text, re.M).group(0)):
            dungeon_bosses[b] = ident
        dungeon_music[ident] = re.search(r'^race = &"([^"]+)"', text, re.M).group(1)
    land_bosses = {}  # unit -> region id
    land_music = {}
    for path in tres_files("data/world/regions"):
        text = rd(path)
        ident = re.search(r'^id = &"([^"]+)"', text, re.M).group(1)
        prefix = re.search(r'^unit_prefix = "([^"]*)"', text, re.M)
        prefix = prefix.group(1) if prefix else "goblin_"
        music = re.search(r'^music = &"([^"]+)"', text, re.M)
        block = re.search(r"boss_music = \{(.*?)\}", text, re.S)
        if not block:
            continue
        if music:
            land_music.setdefault(prefix.rstrip("_"), set()).add(music.group(1))
        for boss, track in re.findall(r'&"([^"]+)":\s*&"([^"]+)"', block.group(1)):
            unit = prefix + boss
            land_bosses[unit] = ident
            land_music.setdefault(unit, set()).add(track)
    race_of = {}
    for u in units:
        for r in RACES:
            if u.startswith(r + "_"):
                race_of[u] = r

    def pack_for_unit(u):
        r = race_of.get(u)
        if r is None:
            return ""
        if u in god_units:
            return "god_" + god_units[u]
        if u in dungeon_bosses:
            return r + "_dungeon"
        if u in land_bosses:
            return r + "_land"
        return r + "_base"

    for u, path in sorted(units.items()):
        pack = pack_for_unit(u)
        if pack == "" and u in race_of:
            continue
        if pack == "":
            continue
        if u + "" in body_dirs:
            put(pack, "art/human/" + u)
        for folder in sorted(refs(path, items)):
            if pack_of.get(folder) == "":
                continue
            put(pack, folder)
    for r in RACES:
        if r in body_dirs:
            put(r + "_base", "art/human/" + r)
        # The race's own unit gear by name (goblin_grunt_pants, orc_elite_pants, ...).
        for folder in gear_folders:
            if folder.split("/")[-1].startswith(r + "_") and folder not in pack_of:
                put(r + "_base", folder)
    # Bodies of any other folder named after a race (a boss without a unit file) go to the race's base.
    for d in body_dirs:
        if "art/human/" + d not in pack_of:
            r = next((r for r in RACES if d.startswith(r + "_") or d == r), None)
            if r:
                put(r + "_base", "art/human/" + d)

    # 3. Music.
    tracks = sorted(f[:-4] for f in os.listdir(os.path.join(ROOT, "audio/music")) if f.endswith(".ogg"))

    def music(pack, name):
        for t in (name, name + "_fight"):
            if t in tracks:
                put(pack, "audio/music/%s.ogg" % t)

    for t in MENU_TRACKS:
        music("music_menus", t)
    for t in MODE_TRACKS:
        music("music_modes", t)
    for ident, race in dungeon_music.items():
        music(race + "_base", ident)
    for u, tr in land_music.items():
        if u in race_of:
            for t in tr:
                music(race_of[u] + "_land", t)
        else:  # the region's own track (scrapmoor, graveyard): the race's base
            for t in tr:
                music(u + "_base", t)
    for u, d in dungeon_bosses.items():
        for cand in ("boss_" + u, "boss_" + u.split("_", 1)[1]):
            music(race_of[u] + "_dungeon", cand)
    for gid, (unit, gtracks) in GODS.items():
        for t in gtracks:
            music("god_" + gid, t)
    # Ambience beds by place (the courtyard's stays core): the dungeon's race base; the siege's with the modes.
    for bed in sorted(f[:-4] for f in os.listdir(os.path.join(ROOT, "audio/ambience")) if f.endswith(".ogg")):
        owner = dungeon_music.get(bed) or dungeon_music.get(bed.split("_rain")[0])
        if bed == "siege":
            put("music_modes", "audio/ambience/siege.ogg")
        elif owner:
            put(owner + "_base", "audio/ambience/%s.ogg" % bed)
        elif bed.startswith("scrapmoor"):
            put("goblin_base", "audio/ambience/%s.ogg" % bed)
    # A track a race's land names that its base already holds (the dungeon's own track) stays in the base.
    for t in tracks:
        if "audio/music/%s.ogg" % t not in pack_of:
            print("music with no pack (core): %s" % t, file=sys.stderr)

    # 4. The tiered and loose gear: every piece a chest can give, by tier, in chunks.
    leftovers = {}
    for folder in gear_folders:
        if folder in pack_of:
            continue
        tier = 0
        for res, it in items.items():
            if it["folder"] == folder:
                tier = max(tier, it["tier"]) if it["tier"] else tier
        leftovers.setdefault(tier or 5, []).append(folder)
    for tier, folders in sorted(leftovers.items()):
        label = "t%d" % tier if tier <= 4 else "misc"
        chunks, cur, cur_size = [], [], 0
        for f in sorted(folders):
            z = size_of(f, sizes)
            if cur and cur_size + z > CHUNK_MB * 1048576:
                chunks.append(cur)
                cur, cur_size = [], 0
            cur.append(f)
            cur_size += z
        chunks.append(cur)
        for i, chunk in enumerate(chunks):
            name = "gear_" + label + ("" if len(chunks) == 1 else chr(ord("a") + i))
            for f in chunk:
                put(name, f)

    # 5. The file.
    out_packs = {}
    for pack in sorted(packs):
        prefixes = []
        for path, p in sorted(pack_of.items()):
            if p != pack:
                continue
            full = "res://" + path
            prefixes.append(full if path.endswith(".ogg") else full + "/")
        out_packs[pack] = {"prefixes": prefixes}
    for r in RACES:
        if r + "_dungeon" in out_packs:
            out_packs[r + "_base"]["after"] = [r + "_dungeon"]
    core = sorted("res://" + p + ("" if p.endswith(".ogg") else "/") for p, v in pack_of.items() if v == "")
    doc = {"version": 1,
            "comment": "Written by tools/gen_content_packs.py. prefixes: res:// directories (trailing /) or files; the deepest wins; "
                    "unlisted is core. core: the folders that must stay core (the starting kits...), checked by tests/test_content_packs.gd. "
                    "idle: the packs fetched quietly, in this order, while a menu or the courtyard stands idle.",
            "core": core,
            "idle": ["music_menus", "goblin_base", "goblin_dungeon", "gear_t1"],
            "packs": out_packs}
    with open(args.out, "w") as f:
        json.dump(doc, f, indent=1)
        f.write("\n")
    print("%d packs, %d core folders -> %s" % (len(out_packs), len(core), args.out))
    if sizes:
        for pack, spec in out_packs.items():
            z = sum(size_of(p[6:].rstrip("/"), sizes) for p in spec["prefixes"])
            print("  %-22s %6.1f MB  %d prefixes" % (pack, z / 1048576, len(spec["prefixes"])))


if __name__ == "__main__":
    sys.exit(main())
