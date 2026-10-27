#!/usr/bin/env python3
"""Writes the four races of the dungeons from level 11 to 30 (docs/design/races.md): the Orcs
(Warcamp), the Trolls (Troll Caverns), the Demons (Ember Forge) and the Dragonkin (Dragon's Roost).
Every number is a **Proposed** baseline, tweakable here (then rerun this).

  python3 tools/gen_new_races.py

Writes data/races/<race>.tres, their soldier weapons (data/weapons/<id>/, the moves of an
existing soldier weapon under new names), the weapons' arm motions and effect looks (art/human/rig.tres,
art/style/effects.tres) and the races' looks (art/style/races.tres). Safe to rerun.
"""
import os
import re
import shutil

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# race -> (display name, description, the 8 stats, passive name and text, passive numbers, weapons)
# A weapon: (id, template weapon, name, [light, medium, heavy, parry names], damage, weight)
RACES = {
    "orc": dict(
        name="Orc",
        description="Big, tough and hot-blooded: more Health, Endurance and Carry Weight than a human, and a heavier "
                    "build, but slower, with little Mana or Spirit. Hurt badly, they fight harder.",
        stats=dict(health=115, mana=60, endurance=110, spirit=70, damage=105, speed=90, size=110, carry_weight=130),
        passive=("Bloodrage", "Under half Health, an orc deals 25% more damage."),
        numbers=dict(rage_damage_percent=125, rage_below_health_percent=50),
        weapons=[
            ("orc_hatchet", "goblin_cleaver", "Orc Hatchet", ["Hatchet Chop", "Hatchet Hack", "Hatchet Cleave", "Hatchet Parry"]),
            ("orc_waraxe", "notched_cleaver", "Orc Waraxe", ["Waraxe Chop", "Waraxe Hack", "Waraxe Cleave", "Waraxe Parry"]),
            ("orc_greataxe", "warcleaver", "Orc Greataxe", ["Greataxe Shove", "Greataxe Sweep", "Greataxe Cleave", "Greataxe Parry"]),
        ],
    ),
    "troll": dict(
        name="Troll",
        description="Huge and hard to kill: far more Health, Size and Carry Weight than a human, but slow, with little "
                    "Mana or Spirit. Their wounds close on their own.",
        stats=dict(health=140, mana=50, endurance=100, spirit=60, damage=100, speed=80, size=140, carry_weight=150),
        passive=("Regeneration", "A troll regains 1% of its Health every second."),
        numbers=dict(regen_percent_per_second=1),
        weapons=[
            ("troll_club", "goblin_cleaver", "Knobbed Club", ["Club Thump", "Club Bash", "Club Smash", "Club Parry"]),
            ("troll_maul", "notched_cleaver", "Boulder Maul", ["Maul Thump", "Maul Bash", "Maul Smash", "Maul Parry"]),
            ("troll_treetrunk", "warcleaver", "Uprooted Tree", ["Tree Shove", "Tree Sweep", "Tree Slam", "Tree Parry"]),
        ],
    ),
    "demon": dict(
        name="Demon",
        description="Fire in a frail body: lots of Mana, Spirit and Damage, but little Health, Endurance and Carry Weight, "
                    "and a little slower. Whoever they hit begins to burn.",
        stats=dict(health=70, mana=150, endurance=80, spirit=130, damage=120, speed=90, size=100, carry_weight=60),
        passive=("Searing Touch", "Their hits set whoever they hit on fire, unless an attack has a status of its own "
                                  "or the target already has one."),
        numbers=dict(touch_status="burning"),
        weapons=[
            ("demon_cinderblade", "rusted_sword", "Cinder Blade", ["Cinder Slash", "Cinder Cut", "Cinder Cleave", "Cinder Parry"]),
            ("demon_hellblade", "grave_blade", "Hellblade", ["Hell Slash", "Hell Cut", "Hell Cleave", "Hell Parry"]),
            ("demon_glaive", "bone_halberd", "Infernal Glaive", ["Glaive Shove", "Glaive Sweep", "Glaive Cleave", "Glaive Parry"]),
        ],
    ),
    "dragonkin": dict(
        name="Dragonkin",
        description="Scaled and heavy: more Health, Damage and Size than a human, but slow, with little Mana or Endurance. "
                    "Their scales turn a tenth of every hit.",
        stats=dict(health=130, mana=60, endurance=80, spirit=100, damage=118, speed=80, size=125, carry_weight=100),
        passive=("Dragon Scales", "A dragonkin takes 10% less damage from every hit."),
        numbers=dict(damage_taken_percent=90),
        weapons=[
            ("drake_fang", "rusted_sword", "Drake Fang", ["Fang Slash", "Fang Cut", "Fang Cleave", "Fang Parry"]),
            ("drake_saber", "grave_blade", "Wyrm Saber", ["Saber Slash", "Saber Cut", "Saber Cleave", "Saber Parry"]),
            ("drake_wyrmspear", "bone_halberd", "Wyrmspear", ["Wyrmspear Thrust", "Wyrmspear Sweep", "Wyrmspear Cleave",
                                                              "Wyrmspear Parry"]),
        ],
    ),
}

# Skin, eyes, hair and clothes colors and the head's scale (art only).
LOOKS = {
    "orc": ((0.47, 0.52, 0.34), (0.55, 0.12, 0.1), (0.14, 0.12, 0.11), (0.42, 0.3, 0.2), 1.1),
    "troll": ((0.45, 0.55, 0.62), (0.9, 0.84, 0.25), (0.28, 0.3, 0.2), (0.4, 0.34, 0.26), 1.15),
    "demon": ((0.72, 0.2, 0.18), (1.0, 0.6, 0.16), (0.2, 0.08, 0.08), (0.2, 0.14, 0.16), 1.0),
    "dragonkin": ((0.2, 0.55, 0.47), (0.95, 0.77, 0.23), (0.6, 0.45, 0.15), (0.24, 0.34, 0.3), 1.0),
}

# The arm motions of the soldier weapons' moves, by template.
MOTIONS = {
    "goblin_cleaver": ("slash_flat", "slash_down", "chop"),
    "rusted_sword": ("slash_flat", "slash_down", "chop"),
    "notched_cleaver": ("axe_hack", "axe_cleave", "chop"),
    "grave_blade": ("slash_flat", "slash_down", "chop"),
    "warcleaver": ("axe_hack", "axe_cleave", "chop"),
    "bone_halberd": ("halberd_thrust", "halberd_sweep", "hammer_crush"),
}
CLUBS = ("troll_club", "troll_maul", "troll_treetrunk")
REST = {"demon_glaive": ("lean", 0.3), "drake_wyrmspear": ("lean", 0.3), "orc_greataxe": ("shoulder", 0.2),
        "troll_treetrunk": ("shoulder", 0.2)}


def clone_weapon(wid, template, title, names):
    src = os.path.join(ROOT, "data/weapons", template)
    dst = os.path.join(ROOT, "data/weapons", wid)
    os.makedirs(dst, exist_ok=True)
    olds = {}
    for part in ("light", "medium", "heavy", "parry"):
        with open(os.path.join(src, part + ".tres")) as f:
            text = f.read()
        olds[part] = re.search(r'display_name = "([^"]*)"', text).group(1)
    with open(os.path.join(src, template + ".tres")) as f:
        main = f.read()
    old_title = re.search(r'display_name = "([^"]*)"', main).group(1)
    for part, new in zip(("light", "medium", "heavy", "parry"), names):
        with open(os.path.join(src, part + ".tres")) as f:
            text = f.read()
        text = text.replace(template + "_", wid + "_").replace("data/weapons/%s/" % template, "data/weapons/%s/" % wid)
        text = text.replace('display_name = "%s"' % olds[part], 'display_name = "%s"' % new)
        with open(os.path.join(dst, part + ".tres"), "w") as f:
            f.write(text)
    main = main.replace("data/weapons/%s/" % template, "data/weapons/%s/" % wid)
    main = main.replace('id = &"%s"' % template, 'id = &"%s"' % wid)
    main = main.replace('display_name = "%s"' % old_title, 'display_name = "%s"' % title)
    with open(os.path.join(dst, wid + ".tres"), "w") as f:
        f.write(main)


def write_race(rid, r):
    paths = [("res://data/weapons/%s/%s.tres" % (w[0], w[0]), w[0]) for w in r["weapons"]]
    out = ['[gd_resource type="Resource" script_class="RaceData" format=3]', "",
           '[ext_resource type="Script" path="res://scripts/sim/race_data.gd" id="1_script"]']
    ids = []
    for k, (p, wid) in enumerate(paths):
        out.append('[ext_resource type="Resource" path="%s" id="%d_%s"]' % (p, k + 2, wid))
        ids.append('ExtResource("%d_%s")' % (k + 2, wid))
    out.append('[ext_resource type="Script" path="res://scripts/sim/weapon_data.gd" id="9_weapon_script"]')
    status = r["numbers"].get("touch_status")
    if status:
        out.append('[ext_resource type="Resource" path="res://data/statuses/%s.tres" id="10_status"]' % status)
    out += ["", "[resource]", 'script = ExtResource("1_script")', 'id = &"%s"' % rid, 'display_name = "%s"' % r["name"],
            'description = "%s"' % r["description"]]
    for k, v in r["stats"].items():
        out.append("%s_percent = %d" % (k, v))
    out.append('passive_name = "%s"' % r["passive"][0])
    out.append('passive_text = "%s"' % r["passive"][1])
    for k, v in r["numbers"].items():
        out.append('touch_status = ExtResource("10_status")' if k == "touch_status" else "%s = %d" % (k, v))
    out.append('soldier_weapons = Array[ExtResource("9_weapon_script")]([%s])' % ", ".join(ids))
    with open(os.path.join(ROOT, "data/races", rid + ".tres"), "w") as f:
        f.write("\n".join(out) + "\n")


def insert_after(path, anchor, lines, marker):
    """Adds `lines` after the first line holding `anchor` unless `marker` is already in the file."""
    with open(path) as f:
        text = f.read()
    if marker in text:
        return
    i = text.index(anchor)
    j = text.index("\n", i) + 1
    text = text[:j] + lines + text[j:]
    with open(path, "w") as f:
        f.write(text)


def patch_motions():
    rig = os.path.join(ROOT, "art/human/rig.tres")
    lines = ""
    for rid, r in RACES.items():
        for wid, template, _, _ in r["weapons"]:
            for part, motion in zip(("light", "medium", "heavy"), MOTIONS[template]):
                lines += '&"%s_%s": "%s",\n' % (wid, part, motion)
    insert_after(rig, '&"bone_halberd_heavy": "hammer_crush",', lines, '&"orc_hatchet_light"')
    holds = "".join('&"%s": "%s",\n' % (w, h) for w, (h, _) in REST.items())
    insert_after(rig, '&"bone_halberd": "lean",', holds, '&"demon_glaive": "lean"')
    grips = "".join('&"%s": %s,\n' % (w, g) for w, (_, g) in REST.items())
    insert_after(rig, '&"bone_halberd": 0.3,', grips, '&"demon_glaive": 0.3')


def patch_effects():
    fx = os.path.join(ROOT, "art/style/effects.tres")
    lines = ""
    for rid, r in RACES.items():
        for wid, template, _, _ in r["weapons"]:
            kind = "blunt" if wid in CLUBS else "slash"
            lines += "".join('&"%s_%s": &"%s", ' % (wid, p, kind) for p in ("light", "medium", "heavy")) + "\n"
    with open(fx) as f:
        text = f.read()
    if '&"orc_hatchet_light"' in text:
        return
    anchor = '&"bone_bow_heavy": &"pierce",'
    i = text.index(anchor) + len(anchor)
    j = text.index("\n", i) + 1
    text = text[:j] + lines + text[j:]
    with open(fx, "w") as f:
        f.write(text)


def patch_looks():
    path = os.path.join(ROOT, "art/style/races.tres")
    with open(path) as f:
        text = f.read()
    if 'race_id = &"orc"' in text:
        return
    subs = ""
    refs = []
    for rid, (skin, eye, hair, clothes, head) in LOOKS.items():
        col = lambda c: "Color(%s, 1)" % ", ".join(str(v) for v in c)
        subs += ('[sub_resource type="Resource" id="Resource_%s"]\nscript = ExtResource("2_look")\nrace_id = &"%s"\n'
                 'folder = "res://art/human/%s"\nskin_color = %s\neye_color = %s\nhair_color = %s\nclothes_color = %s\n'
                 'head_scale = %s\n\n' % (rid, rid, rid, col(skin), col(eye), col(hair), col(clothes), head))
        refs.append('SubResource("Resource_%s")' % rid)
    text = text.replace("[resource]\n", subs + "[resource]\n", 1)
    text = text.replace('SubResource("Resource_skeleton")])', 'SubResource("Resource_skeleton"), %s])' % ", ".join(refs))
    with open(path, "w") as f:
        f.write(text)


if __name__ == "__main__":
    for rid, r in RACES.items():
        for wid, template, title, names in r["weapons"]:
            clone_weapon(wid, template, title, names)
        write_race(rid, r)
    patch_motions()
    patch_effects()
    patch_looks()
    import gen_race_soldier_gear
    gen_race_soldier_gear.main()
    print("wrote data/races/ (orc, troll, demon, dragonkin), their weapons, motions, effect looks and looks")
