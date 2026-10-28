#!/usr/bin/env python3
"""Writes each weapon family's Unique attack (combat rework stage 5).

A Unique is an attack of its own (Y: Stamina only, no cooldown), one per
family and shared by every tier of it. Each is written from the family's heavy
move (the same projectile, the same family feel) with the changes in UNIQUES,
into data/weapons/<family>/unique.tres, and hooked into the family's weapon
files (`WeaponData.unique`) and the animation rig. Every number is Proposed.

    python3 tools/gen_uniques.py [family ...]

Rerun it after changing a heavy move or the table below. Since 2026-10-28 the
Combo hits are melee (tools/gen_combo_reach.py) and the old ranged heavies live
only in the Unique files: name the families to rewrite (e.g. gloamfrost_spellblade), do not rerun all for the projectile families. `x(n)` scales the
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
                        hitstun=add(8))),
    "greatmaul": ("Colossus Crush", "a slow, forward moving slam that pulls the target in and lets a Combo link",
                  dict(startup=30, recovery=22, stamina_cost=40, damage_percent=230, hitstun=40,
                       move_distance=120, push_distance=-40)),
    "bloodsand_axe": ("Arena Cleave", "a wide swing that catches a crowd",
                      dict(startup=add(-2), damage_percent=x(85), reach=add(10), half_width=add(24), cone_percent=170)),
    "colosseum_halberd": ("Impaling Sweep", "the halberd's long reach in one hard thrust",
                          dict(startup=add(2), reach=add(50), half_width=24, damage_percent=x(115),
                               move_distance=add(40))),
    "elderthorn_spear": ("Impaling Lunge", "a lunge across the floor that opens a wound",
                         dict(startup=add(-2), reach=add(40), half_width=20, move_distance=140, move_frames=12,
                              hit_status="bleeding")),
    "dawnbreaker": ("Dawn Cleave", "a long, bright blow of the great blade",
                    dict(startup=add(4), reach=add(24), damage_percent=x(130), stamina_cost=add(6))),
    "censer_flail": ("Orbiting Censer", "a spin all around that ends in a front swipe: safe on hit in front, not behind",
                     dict(active=8, rehit_interval=0, area_radius=84, damage_percent=55, hitstun=14,
                          recovery=0)),
    "thornroot_cudgel": ("Briar Lash", "a reaching swing that slows the target",
                         dict(reach=add(40), damage_percent=x(90), hit_status="slowed")),
    "penitent_lash": ("Scourge", "a long whip that cuts and bleeds",
                      dict(reach=200, half_width=20, damage_percent=x(90), startup=add(-2), hit_status="bleeding")),
    "dawnfist_wraps": ("Fist Flurry", "a fast burst of hits",
                       dict(startup=add(-6), active=10, rehit_interval=3, damage_percent=x(34), hitstun=add(-10),
                            stamina_cost=add(-2))),
    "rimeblood_kris": ("Rime Stab", "a quick stab that chills",
                       dict(startup=add(-8), damage_percent=x(95), recovery=add(-6), blockstun=11, hit_status="slowed")),
    "gloamfrost_spellblade": ("Storm Beam", "the raised blade looses a short, thick beam of lightning",
                              dict(damage_percent=x(110), reach=72, half_width=22,
                                   projectile="storm_beam_projectile")),
    "windreaper": ("Reaping Gale", "one advancing 360 degree swipe that hits all around",
                   dict(active=10, rehit_interval=0, area_radius=100, damage_percent=150, hitstun=36, move_distance=80, startup=add(2))),
    "kestrel_knives": ("Quick Hurl", "a fast throw to keep the distance",
                       dict(startup=add(-6), recovery=add(-4), stamina_cost=add(-6), damage_percent=x(85), hitstun=22)),
    "galewing_recurve": ("Piercing Shot", "a slow, hard arrow",
                         dict(startup=add(4), damage_percent=x(160), stamina_cost=add(8), push_distance=x(120))),
    "staff": ("Arcane Surge", "a burst of mana all around the staff",
              dict(startup=add(2), area_radius=76, damage_percent=x(115), hitstun=26)),
    "wand": ("Spark Burst", "a fast spark, little damage",
             dict(startup=add(-10), recovery=add(-8), stamina_cost=add(-8), damage_percent=x(70), hitstun=20)),
    "last_rite_sceptre": ("Rite of Judgment", "a ring of holy light",
                          dict(startup=add(8), area_radius=100, damage_percent=x(120), stamina_cost=add(6), hitstun=26)),
    "litany_scroll": ("Recitation", "a chant that wounds all around, again and again",
                      dict(active=14, rehit_interval=7, area_radius=76, damage_percent=x(45), hitstun=add(-6))),
    "codex_of_ages": ("Tome Slam", "the codex brought down wide and hard",
                      dict(startup=add(-2), cone_percent=200, damage_percent=x(125), reach=add(10), hitstun=26)),
}


# The projectile a Unique fires (override `projectile`), written next to the
# family's weapon files as <name>.tres: ProjectileData fields. A beam is short
# (speed x lifetime is about 130 px, plus the spawn distance) and much thicker
# than a normal projectile (radius 32, a bolt's is 10 to 14).
# Uniques a Combo hit that connected can cancel into (ActionData.combo_cancel):
# the ones that read as a follow-up to a combo. The slow set-ups (Colossus
# Crush), openers (Impaling Lunge), ranged and area casts are left out.
COMBO_CANCEL = {"war_hammer", "bloodsand_axe", "colosseum_halberd", "dawnbreaker", "dawnfist_wraps",
                "thornroot_cudgel", "penitent_lash", "rimeblood_kris", "censer_flail", "windreaper",
                "wand", "gloamfrost_spellblade"}


PROJECTILES = {
    "storm_beam_projectile": dict(speed=560, lifetime=14, radius=32, spawn_distance=44),
}

# family: (element, projectile shape) the Unique is drawn with, when it is not
# its heavy's (art/style/effects.tres).
LOOKS = {
    "gloamfrost_spellblade": ("lightning", "bolt"),
}


# family: overrides of the follow-up action that starts by itself when the
# Unique ends (ActionData.next_action), written next to it as
# <family>_unique_follow.tres. It costs nothing.
FOLLOWS = {
    "censer_flail": dict(startup=4, active=4, recovery=30, stamina_cost=0, damage_percent=70, hitstun=38,
                         area_radius=0, rehit_interval=0, reach=110, half_width=30, cone_percent=140,
                         push_distance=20),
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


def write_projectiles():
    for name, fields in PROJECTILES.items():
        family = next(f for f, u in UNIQUES.items() if u[2].get("projectile") == name)
        path = ROOT / unique_of(family).rsplit("/", 1)[0] / (name + ".tres")
        path.write_text('[gd_resource type="Resource" script_class="ProjectileData" format=3]\n\n'
                        '[ext_resource type="Script" path="res://scripts/sim/projectile_data.gd" id="1_script"]\n\n'
                        '[resource]\nscript = ExtResource("1_script")\n'
                        + "".join("%s = %s\n" % kv for kv in fields.items()))


def write_unique(family):
    name, _what, over = UNIQUES[family]
    heavy = ROOT / heavy_of(family)
    head, f = parse(heavy.read_text())
    f["id"] = '&"%s_unique"' % family
    f["display_name"] = '"%s"' % name
    ext = {}
    for k, v in over.items():
        if k == "projectile":
            path = "res://%s/%s.tres" % (unique_of(family).rsplit("/", 1)[0], v)
            for old in [l for l in head.split("\n") if 'id="2_projectile"' in l]:
                head = head.replace(old + "\n", "")
            head += '[ext_resource type="Resource" path="%s" id="2_projectile"]\n' % path
            f[k] = 'ExtResource("2_projectile")'
            continue
        if k == "hit_status":
            path = "res://data/statuses/%s.tres" % v
            if path not in head:
                head += '[ext_resource type="Resource" path="%s" id="9_status"]\n' % path
            f[k] = 'ExtResource("9_status")'
            continue
        old = int(f.get(k, "0"))
        f[k] = str(v(old) if callable(v) else v)
    # No cone unless the Unique's own entry asks for one (-1 turns off the
    # default cone a chain move gets): a thrust or a whip is a line.
    if "cone_percent" not in over:
        f["cone_percent"] = "-1"
    if family in COMBO_CANCEL:
        f["combo_cancel"] = "true"
    # Header lines must come before [resource] with a blank line, like the others.
    head = head.rstrip("\n") + "\n\n"
    if family in FOLLOWS:
        g = dict(f)
        g["id"] = '&"%s_unique_follow"' % family
        g["display_name"] = '"%s"' % name
        for k, v in FOLLOWS[family].items():
            g[k] = str(v)
        follow = unique_of(family).replace("_unique.tres", "_unique_follow.tres")
        (ROOT / follow).write_text(head + "[resource]\n" + "\n".join("%s = %s" % kv for kv in g.items()) + "\n")
        head = head.rstrip("\n") + '\n[ext_resource type="Resource" path="res://%s" id="8_next"]\n\n' % follow
        f["next_action"] = 'ExtResource("8_next")'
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
    """The Unique looks like its family's heavy (element, projectile and
    melee shape), plus an area shape where it hits all around."""
    path = ROOT / "art" / "style" / "effects.tres"
    text = path.read_text()
    for family in UNIQUES:
        heavy_id = re.search(r'\nid = &"([^"]+)"', (ROOT / heavy_of(family)).read_text()).group(1)
        uid = family + "_unique"
        if '&"%s":' % uid not in text:
            text = re.sub(r'&"%s": (&"[^"]+")' % re.escape(heavy_id),
                          lambda m: '%s, &"%s": %s' % (m.group(0), uid, m.group(1)), text)
        if family in LOOKS:
            element, shape = LOOKS[family]
            text = re.sub(r'(&"%s": )&"[^"]+"(?=,| *\n|\})' % uid, lambda m: m.group(1) + '&"%s"' % element, text, count=1)
            i = text.index("projectile_shapes = {")
            text = text[:i] + re.sub(r'(&"%s": )&"[^"]+"' % uid, lambda m: m.group(1) + '&"%s"' % shape, text[i:], count=1)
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
    only = sys.argv[1:] or list(UNIQUES)
    write_projectiles()
    for family in only:
        write_unique(family)
        print(family, "hooked into", hook_weapons(family), "weapons")
    hook_rig()
    hook_effects()


if __name__ == "__main__":
    main()
