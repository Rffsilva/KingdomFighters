#!/usr/bin/env python3
"""Writes the archers of the four races that had none (2026-11-06, Ricardo): the Orcs' Hornbow, the Trolls'
Stakebow, the Demons' Hellbow and the Dragonkin's Drake Recurve, and marks all six soldier bows (the Scrap Bow and
the Bone Bow too) as archers with a shot cooldown. Every number is a **Proposed** baseline, tweakable here (then
rerun this). Safe to rerun.

  python3 tools/gen_race_archers.py

A new bow is the Scrap Bow's moves (data/weapons/scrap_bow/) with its damage and its arrows' speed scaled, under new
names. Writes data/weapons/<id>/, adds the bow after the Grunt's melee weapon in data/races/<race>.tres, and patches
the arm motions and effect looks (art/human/rig.tres, art/style/effects.tres). The model is tools/lowpoly/weapons.py;
render it with `python3 tools/gen_lowpoly_art.py <id>` and `python3 tools/gen_item_icons.py weapons`.
"""
import os
import re

ROOT = os.path.dirname(os.path.abspath(__file__)) + "/.."
ROOT = os.path.normpath(ROOT)

TEMPLATE = "scrap_bow"
SHOT_COOLDOWN_TICKS = 300  # 5 seconds, at least, between two shots of an archer

# id -> race, name, weapon damage, damage percent and arrow speed percent of the Scrap Bow's, move names
BOWS = {
    "orc_hornbow": dict(race="orc", title="Orc Hornbow", damage=9, dmg=120, speed=90,
                        names=["Horn Shot", "Horn Aimed Shot", "Horn Power Shot", "Hornbow Parry"]),
    "troll_stakebow": dict(race="troll", title="Troll Stakebow", damage=11, dmg=150, speed=80,
                           names=["Stake Shot", "Stake Aimed Shot", "Stake Power Shot", "Stakebow Parry"]),
    "demon_hellbow": dict(race="demon", title="Hellbow", damage=8, dmg=90, speed=110,
                          names=["Hell Shot", "Hell Aimed Shot", "Hell Power Shot", "Hellbow Parry"]),
    "drake_recurve": dict(race="dragonkin", title="Drake Recurve", damage=8, dmg=90, speed=125,
                          names=["Drake Shot", "Drake Aimed Shot", "Drake Power Shot", "Recurve Parry"]),
}


def read(path):
    with open(os.path.join(ROOT, path)) as f:
        return f.read()


def write(path, text):
    full = os.path.join(ROOT, path)
    os.makedirs(os.path.dirname(full), exist_ok=True)
    with open(full, "w") as f:
        f.write(text)


def scale_key(text, key, percent):
    return re.sub(r"(?m)^%s = (\d+)$" % key, lambda m: "%s = %d" % (key, max(1, int(m.group(1)) * percent // 100)), text)


def make_bow(wid, b):
    src = "data/weapons/%s/" % TEMPLATE
    dst = "data/weapons/%s/" % wid
    for part in ("light", "medium", "heavy", "parry"):
        text = read(src + part + ".tres")
        old = re.search(r'display_name = "([^"]*)"', text).group(1)
        name = b["names"][("light", "medium", "heavy", "parry").index(part)]
        text = text.replace(TEMPLATE + "_", wid + "_").replace(src, dst)
        text = text.replace('display_name = "%s"' % old, 'display_name = "%s"' % name)
        if part != "parry":
            text = scale_key(text, "damage_percent", b["dmg"])
        write(dst + part + ".tres", text)
    for arrow in ("quick_arrow", "aimed_arrow", "power_arrow"):
        text = scale_key(read(src + arrow + ".tres"), "speed", b["speed"])
        write(dst + arrow + ".tres", text)
    main = read(src + TEMPLATE + ".tres").replace(src, dst)
    main = main.replace('id = &"%s"' % TEMPLATE, 'id = &"%s"' % wid)
    main = main.replace('display_name = "Scrap Bow"', 'display_name = "%s"' % b["title"])
    main = re.sub(r"(?m)^damage = \d+$", "damage = %d" % b["damage"], main)
    write(dst + wid + ".tres", main)


def mark_archer(wid):
    """Every soldier bow is an archer's, with the shot cooldown."""
    path = "data/weapons/%s/%s.tres" % (wid, wid)
    text = read(path)
    text = re.sub(r"(?m)^archer = .*\n|^shot_cooldown_ticks = .*\n", "", text)
    text = text.rstrip("\n") + "\narcher = true\nshot_cooldown_ticks = %d\n" % SHOT_COOLDOWN_TICKS
    write(path, text)


def patch_race(rid, wid):
    path = "data/races/%s.tres" % rid
    text = read(path)
    if wid in text:
        return
    n = 90 + len(re.findall(r"ext_resource", text))
    text = text.replace('[ext_resource type="Script" path="res://scripts/sim/weapon_data.gd"',
                        '[ext_resource type="Resource" path="res://data/weapons/%s/%s.tres" id="%d_%s"]\n'
                        '[ext_resource type="Script" path="res://scripts/sim/weapon_data.gd"' % (wid, wid, n, wid), 1)
    m = re.search(r"soldier_weapons = Array\[ExtResource\(\"[^\"]*\"\)\]\(\[(.*)\]\)", text)
    items = [i.strip() for i in m.group(1).split(",")]
    items.insert(1, 'ExtResource("%d_%s")' % (n, wid))  # the Grunt's melee weapon, then its bow
    text = text.replace(m.group(1), ", ".join(items), 1)
    write(path, text)


def patch_after(path, anchor, lines, marker):
    text = read(path)
    if marker in text:
        return
    i = text.index(anchor)
    j = text.index("\n", i) + 1
    write(path, text[:j] + lines + text[j:])


def main():
    for wid, b in BOWS.items():
        make_bow(wid, b)
        patch_race(b["race"], wid)
    for wid in ["scrap_bow", "bone_bow"] + list(BOWS):
        mark_archer(wid)
    motions = "".join('&"%s_%s": "%s",\n' % (wid, part, motion) for wid in BOWS
                      for part, motion in (("light", "bow_shot"), ("medium", "bow_aimed"), ("heavy", "bow_power")))
    patch_after("art/human/rig.tres", '&"bone_bow_heavy": "bow_power",', motions, '&"orc_hornbow_light"')
    rig = read("art/human/rig.tres")
    if "orc_hornbow" not in rig.split("off_hand_held")[1].split("\n")[0]:
        rig = rig.replace('&"scrap_bow", &"bone_bow"])', '&"scrap_bow", &"bone_bow", %s])'
                          % ", ".join('&"%s"' % w for w in BOWS), 1)
        write("art/human/rig.tres", rig)
    pierce = "".join('&"%s_%s": &"pierce", ' % (wid, p) for wid in BOWS for p in ("light", "medium", "heavy")) + "\n"
    patch_after("art/style/effects.tres", '&"bone_bow_heavy": &"pierce",', pierce, '&"orc_hornbow_light": &"pierce"')
    arrow = "".join('&"%s_%s": &"arrow", ' % (wid, p) for wid in BOWS for p in ("light", "medium", "heavy")) + "\n"
    patch_after("art/style/effects.tres", '&"bone_bow_heavy": &"arrow",', arrow, '&"orc_hornbow_light": &"arrow"')
    print("wrote the archers' bows:", ", ".join(BOWS))


if __name__ == "__main__":
    main()
