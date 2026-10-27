#!/usr/bin/env python3
"""Writes the four dungeons from level 11 to 30 (docs/design/dungeons.md, Dungeons to level 30): the Warcamp
(orcs, 11 to 15), the Troll Caverns (trolls, 16 to 20), the Ember Forge (demons, 21 to 25) and the Dragon's
Roost (dragonkin, 26 to 30), each with the Crypt's and the Graveyard's level rules and 3 floors. Every number
is a **Proposed** baseline, tweakable here (then rerun this).

  python3 tools/gen_late_dungeons.py

Writes data/dungeons/themes/<id>.tres and <id>/level_1..4.tres. Then add the theme to DungeonRun.THEMES,
the tests' lists and save its samples (create-dungeon skill).
"""
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# The Crypt's and Graveyard's four levels: (rank weights, end rank, escorts, mini-boss rank, mini-bosses, boss room)
LEVELS = [
    ({"grunt": 100}, "champion", 2, "", 0, False),
    ({"grunt": 70, "champion": 30}, "elite", 3, "champion", 1, False),
    ({"grunt": 50, "champion": 35, "elite": 15}, "fighter", 3, "elite", 1, False),
    ({"grunt": 50, "champion": 35, "elite": 15}, "fighter", 3, "elite", 2, True),
]

THEMES = {
    "warcamp": dict(
        name="Warcamp", race="orc", bosses=["orc_warchief", "orc_bonecaller", "orc_siegebreaker"], recommended=(11, 15),
        weights={"combat": 55, "ambush": 20, "trap": 15, "rest": 10},
        levels=["Warcamp I: the Palisade", "Warcamp II: the War Pens", "Warcamp III: the Blood Yard",
                "Warcamp IV: Throk's Hall"],
        lines=["Orc grunts, and a Champion at the end. They hit harder the more you hurt them.",
               "Champions now, and an Elite keeps the end. Finish them before they rage.",
               "Every soldier the horde has, and a Fighter at the end.",
               "All of that, and the Warchief's hall past the chest. One of the Warchief's three champions is waiting."]),
    "troll_caverns": dict(
        name="Troll Caverns", race="troll", bosses=["troll_mountain", "troll_bog", "troll_frost"], recommended=(16, 20),
        weights={"combat": 55, "ambush": 20, "trap": 15, "rest": 10},
        levels=["Troll Caverns I: the Mossy Tunnels", "Troll Caverns II: the Deep Grotto",
                "Troll Caverns III: the Crystal Hollow", "Troll Caverns IV: Mogrash's Lair"],
        lines=["Troll grunts, and a Champion at the end. Their wounds close: do not stop hitting.",
               "Champions now, and an Elite at the end. Burst them down, or they heal.",
               "Every troll in the mountain, and a Fighter at the end.",
               "All of that, and a troll lord's lair past the chest. The mountain walks."]),
    "ember_forge": dict(
        name="Ember Forge", race="demon", bosses=["demon_forgelord", "demon_ashwitch", "demon_pitwarden"], recommended=(21, 25),
        weights={"combat": 50, "ambush": 20, "trap": 20, "rest": 10},
        levels=["Ember Forge I: the Cinder Gate", "Ember Forge II: the Slag Works", "Ember Forge III: the Foundry",
                "Ember Forge IV: Azrakul's Anvil"],
        lines=["Demon grunts, and a Champion at the end. Their claws set you alight.",
               "Champions now, and an Elite at the end. Keep moving: fire sticks.",
               "Every demon of the forge, and a Fighter at the end.",
               "All of that, and a demon lord's anvil past the chest. It is hot in there."]),
    "dragons_roost": dict(
        name="Dragon's Roost", race="dragonkin", bosses=["dragonkin_wyrm", "dragonkin_ember", "dragonkin_frost"], recommended=(26, 30),
        weights={"combat": 50, "ambush": 20, "trap": 20, "rest": 10},
        levels=["Dragon's Roost I: the Scaled Stair", "Dragon's Roost II: the Hoard Halls", "Dragon's Roost III: the Wyrmgate",
                "Dragon's Roost IV: Vyrathax's Roost"],
        lines=["Dragonkin grunts, and a Champion at the end. Their scales turn a tenth of every blow.",
               "Champions now, and an Elite at the end. Strike hard, strike twice.",
               "Every dragonkin of the roost, and a Fighter at the end.",
               "All of that, and a wyrm's roost past the chest. Bring everything you have."]),
}


def dict_text(d):
    return "{" + ", ".join('&"%s": %d' % (k, v) for k, v in d.items()) + "}"


def write_level(tid, n, title, spec):
    weights, end_rank, escorts, mini_rank, minis, boss_room = spec
    text = f'''[gd_resource type="Resource" script_class="DungeonLevel" format=3]

[ext_resource type="Script" path="res://scripts/sim/dungeon_level.gd" id="1_script"]

[resource]
script = ExtResource("1_script")
level = {n}
name = "{title}"
rank_weights = {dict_text(weights)}
end_rank = &"{end_rank}"
end_escorts = {escorts}
mini_boss_rank = &"{mini_rank}"
mini_bosses = {minis}
boss_room = {"true" if boss_room else "false"}
'''
    path = os.path.join(ROOT, "data/dungeons/themes", tid, "level_%d.tres" % n)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as f:
        f.write(text)


def write_theme(tid, t):
    for n, (title, spec) in enumerate(zip(t["levels"], LEVELS), 1):
        write_level(tid, n, title, spec)
    ext = "\n".join('[ext_resource type="Resource" path="res://data/dungeons/themes/%s/level_%d.tres" id="%d_l%d"]'
                    % (tid, n, n + 2, n) for n in range(1, 5))
    text = f'''[gd_resource type="Resource" script_class="DungeonTheme" format=3]

[ext_resource type="Script" path="res://scripts/sim/dungeon_theme.gd" id="1_script"]
[ext_resource type="Script" path="res://scripts/sim/dungeon_level.gd" id="2_level"]
{ext}

[resource]
script = ExtResource("1_script")
id = &"{tid}"
name = "{t["name"]}"
race = &"{t["race"]}"
bosses = Array[StringName]([{", ".join('&"%s"' % b for b in t["bosses"])}])
levels = Array[ExtResource("2_level")]([ExtResource("3_l1"), ExtResource("4_l2"), ExtResource("5_l3"), ExtResource("6_l4")])
recommended_levels = Vector2i({t["recommended"][0]}, {t["recommended"][1]})
gatekeeper_lines = Array[String]([{", ".join('"%s"' % l for l in t["lines"])}])
room_kind_weights = {dict_text(t["weights"])}
'''
    with open(os.path.join(ROOT, "data/dungeons/themes", tid + ".tres"), "w") as f:
        f.write(text)


if __name__ == "__main__":
    for tid, t in THEMES.items():
        write_theme(tid, t)
    print("wrote", ", ".join(THEMES))
