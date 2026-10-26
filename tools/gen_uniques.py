#!/usr/bin/env python3
"""Writes each weapon family's Unique attack (combat rework stage 5).

A Unique is an attack of its own (Y: Stamina only, no cooldown), one per
family and shared by every tier of it. Each is written from the family's heavy
move (the same projectile, the same family feel) with the changes in UNIQUES,
into data/weapons/<family>/unique.tres, and hooked into the family's weapon
files (`WeaponData.unique`) and the animation rig. Every number is Proposed.

    python3 tools/gen_uniques.py

Rerun it after changing a heavy move or the table below. `x(n)` scales the
heavy's value by n percent.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
WEAPONS = ROOT / "data" / "weapons"
RIG = ROOT / "art" / "human" / "rig.tres"


def x(percent):
    return lambda v: max(1, v * percent // 100)


def add(n):
    return lambda v: max(0, v + n)


# family: (display name, what it is for, overrides on the family's heavy move)
UNIQUES = {
    "war_hammer": ("Earthshaker", "a slam all around the hammer",
                   dict(startup=add(6), recovery=add(6), stamina_cost=add(6), damage_percent=x(90), area_radius=96,
                        hitstun=add(4))),
    "greatmaul": ("Colossus Crush", "the same wind-up as the smash, but it hits harder and sends the target flying",
                  dict(stamina_cost=add(12), damage_percent=x(115),
                       push_distance=x(160), push_frames=add(4))),
    "bloodsand_axe": ("Arena Cleave", "a wide swing that catches a crowd",
                      dict(startup=add(-2), damage_percent=x(85), reach=add(10), half_width=add(24), cone_percent=170)),
    "colosseum_halberd": ("Impaling Sweep", "the halberd's long reach in one hard thrust",
                          dict(startup=add(2), reach=add(50), half_width=14, damage_percent=x(115),
                               move_distance=add(40))),
    "elderthorn_spear": ("Impaling Lunge", "a lunge across the floor that opens a wound",
                         dict(startup=add(-2), reach=add(40), half_width=10, move_distance=140, move_frames=12,
                              hit_status="bleeding")),
    "dawnbreaker": ("Dawn Cleave", "a long, bright blow of the great blade",
                    dict(startup=add(4), reach=add(24), damage_percent=x(130), stamina_cost=add(6))),
    "censer_flail": ("Orbiting Censer", "the censer circles and hits again and again",
                     dict(active=12, rehit_interval=6, area_radius=84, damage_percent=x(45), hitstun=add(-6),
                          recovery=add(4))),
    "thornroot_cudgel": ("Briar Lash", "a reaching swing that slows the target",
                         dict(reach=add(40), damage_percent=x(90), hit_status="chilled")),
    "penitent_lash": ("Scourge", "a long whip that cuts and bleeds",
                      dict(reach=200, half_width=10, damage_percent=x(90), startup=add(-2), hit_status="bleeding")),
    "dawnfist_wraps": ("Fist Flurry", "a fast burst of hits",
                       dict(startup=add(-6), active=10, rehit_interval=3, damage_percent=x(34), hitstun=add(-10),
                            stamina_cost=add(-2))),
    "rimeblood_kris": ("Rime Stab", "a quick stab that chills",
                       dict(startup=add(-8), damage_percent=x(95), recovery=add(-6), hit_status="chilled")),
    "gloamfrost_spellblade": ("Frostbound Slash", "a wide slash that freezes the legs",
                              dict(cone_percent=140, damage_percent=x(110), hit_status="chilled")),
    "windreaper": ("Reaping Gale", "a spinning cut that hits all around",
                   dict(active=10, rehit_interval=5, area_radius=100, damage_percent=x(50), startup=add(2))),
    "kestrel_knives": ("Quick Hurl", "a fast throw to keep the distance",
                       dict(startup=add(-6), recovery=add(-4), stamina_cost=add(-6), damage_percent=x(85))),
    "galewing_recurve": ("Piercing Shot", "a slow, hard arrow",
                         dict(startup=add(10), damage_percent=x(160), stamina_cost=add(8), push_distance=x(180))),
    "staff": ("Arcane Surge", "a burst of mana all around the staff",
              dict(startup=add(2), area_radius=90, damage_percent=x(115), hitstun=add(4))),
    "wand": ("Spark Burst", "a fast spark, little damage",
             dict(startup=add(-10), recovery=add(-8), stamina_cost=add(-8), damage_percent=x(70))),
    "last_rite_sceptre": ("Rite of Judgment", "a ring of holy light",
                          dict(startup=add(8), area_radius=110, damage_percent=x(120), stamina_cost=add(6))),
    "litany_scroll": ("Recitation", "a chant that wounds all around, again and again",
                      dict(active=14, rehit_interval=7, area_radius=76, damage_percent=x(45), hitstun=add(-6))),
    "codex_of_ages": ("Tome Slam", "the codex brought down wide and hard",
                      dict(startup=add(-2), cone_percent=200, damage_percent=x(125), reach=add(10))),
}


def parse(text):
    """The header (everything up to [resource]) and the resource's key = value
    lines, in order."""
    head, body = text.split("[resource]\n", 1)
    fields = {}
    for line in body.strip().split("\n"):
        k, v = line.split(" = ", 1)
        fields[k] = v
    return head, fields


def heavy_of(family):
    """The path of the family's heavy move, read from its main weapon file
    (some families share another's move files)."""
    text = (WEAPONS / family / (family + ".tres")).read_text()
    rid = re.search(r'heavy_attack = ExtResource\("([^"]+)"\)', text).group(1)
    return re.search(r'path="res://([^"]+)" id="%s"' % re.escape(rid), text).group(1)


def unique_of(family):
    return str((ROOT / heavy_of(family)).parent.relative_to(ROOT) / (family + "_unique.tres"))


def write_unique(family):
    name, _what, over = UNIQUES[family]
    heavy = ROOT / heavy_of(family)
    head, f = parse(heavy.read_text())
    f["id"] = '&"%s_unique"' % family
    f["display_name"] = '"%s"' % name
    ext = {}
    for k, v in over.items():
        if k == "hit_status":
            path = "res://data/statuses/%s.tres" % v
            if path not in head:
                head += '[ext_resource type="Resource" path="%s" id="9_status"]\n' % path
            f[k] = 'ExtResource("9_status")'
            continue
        old = int(f.get(k, "0"))
        f[k] = str(v(old) if callable(v) else v)
    # Header lines must come before [resource] with a blank line, like the others.
    head = head.rstrip("\n") + "\n\n"
    out = head + "[resource]\n" + "\n".join("%s = %s" % kv for kv in f.items()) + "\n"
    (ROOT / unique_of(family)).write_text(out)


def hook_weapons(family):
    """Every weapon file that uses the family's heavy move gets `unique`."""
    heavy_path = "res://" + heavy_of(family)
    unique_path = "res://" + unique_of(family)
    n = 0
    for p in WEAPONS.rglob("*.tres"):
        text = p.read_text()
        if heavy_path not in text or "script = ExtResource" not in text or unique_path in text:
            continue
        m = re.search(r'\[ext_resource [^\n]*path="%s" id="([^"]+)"\]\n' % re.escape(heavy_path), text)
        if not m or "heavy_attack = ExtResource" not in text:
            continue
        text = text.replace(m.group(0), m.group(0) +
                            '[ext_resource type="Resource" path="%s" id="99_unique"]\n' % unique_path, 1)
        text = re.sub(r'(heavy_attack = ExtResource\("[^"]+"\)\n)', r'\1unique = ExtResource("99_unique")\n', text, count=1)
        p.write_text(text)
        n += 1
    return n


# The look of each area Unique (art/style/effects.tres area_shapes).
AREAS = {
    "war_hammer": "quake", "censer_flail": "spin", "windreaper": "spin", "staff": "nova",
    "last_rite_sceptre": "holy_light", "litany_scroll": "holy_light",
}


def hook_effects():
    """The Unique looks like its family's heavy (damage type, projectile and
    melee shape), plus an area shape where it hits all around."""
    path = ROOT / "art" / "style" / "effects.tres"
    text = path.read_text()
    for family in UNIQUES:
        heavy_id = re.search(r'\nid = &"([^"]+)"', (ROOT / heavy_of(family)).read_text()).group(1)
        uid = family + "_unique"
        if '&"%s":' % uid not in text:
            text = re.sub(r'&"%s": (&"[^"]+")' % re.escape(heavy_id),
                          lambda m: '%s, &"%s": %s' % (m.group(0), uid, m.group(1)), text)
        if family in AREAS and '&"%s": &"%s"' % (uid, AREAS[family]) not in text:
            text = text.replace("area_shapes = {\n", 'area_shapes = {\n&"%s": &"%s",\n' % (uid, AREAS[family]), 1)
    path.write_text(text)


def hook_rig():
    """The Unique plays the family heavy's motion."""
    text = RIG.read_text()
    for family in UNIQUES:
        key = '&"%s_unique":' % family
        if key in text:
            continue
        heavy_id = re.search(r'\nid = &"([^"]+)"', (ROOT / heavy_of(family)).read_text()).group(1)
        m = re.search(r'(&"%s": "([^"]+)",\n)' % heavy_id, text)
        if not m:
            print("no heavy motion for", family, file=sys.stderr)
            continue
        text = text.replace(m.group(1), m.group(1) + '%s "%s",\n' % (key, m.group(2)), 1)
    RIG.write_text(text)


def main():
    heavies = [heavy_of(f) for f in UNIQUES]
    assert len(set(heavies)) == len(heavies), "two families share a heavy move"
    for family in UNIQUES:
        write_unique(family)
        print(family, "hooked into", hook_weapons(family), "weapons")
    hook_rig()
    hook_effects()


if __name__ == "__main__":
    main()
