#!/usr/bin/env python3
"""Writes art/style/dungeon_looks.tres: how each dungeon theme is drawn (floor,
walls) and its set dressing (DungeonProp: floor decals, wall art, torches,
rugs). A new theme adds an entry to LOOKS below (see the create-dungeon skill),
then: python3 tools/gen_dungeon_looks.py

A prop is (kind, placement, every, rooms, color, color2[, light, radius]):
`every` = one tile (wall segment, room) in this many; `rooms` empty = every
room but the start room; the first matching floor prop wins a tile.
Kinds: floor grave bones bone_pile rubble puddle blood crack moss coffin
candles flowers weeds mushrooms mist; wall torch banner carving crack chains
vines lantern cobweb; room rug. Colors are '#rrggbb' or '#rrggbbaa'."""
import os

OUT = os.path.join(os.path.dirname(__file__), "..", "art", "style", "dungeon_looks.tres")


def P(kind, placement, every, rooms, color, color2="#ffffff", light=None, radius=150):
    return dict(kind=kind, placement=placement, every=every, rooms=rooms, color=color, color2=color2,
                light=light or "#ffffff00", radius=radius)


TORCH = "#ffb040"
GLOW = "#ff9a300b"
LOOKS = {
    # The Crypt: goblin catacombs of stone, torchlit and ragged.
    "crypt": dict(
        void="#120f16", floors=[], face="#2a2430", top="#3a3341", line="#1a1418", style="brick",
        props=[
            P("rug", "room", 1, ["start"], "#4a2a30", "#b89a58"),
            P("rug", "room", 1, ["chest"], "#5a3a2a", "#e8b84a"),
            P("rug", "room", 1, ["boss"], "#5a1f26", "#c9a24a"),
            P("rug", "room", 2, ["mini_boss"], "#3f2a3a", "#b9a6f2"),
            P("rug", "room", 3, ["rest"], "#3a3a2a", "#a8a070"),
            P("torch", "wall", 4, [], TORCH, "#ffe27a", GLOW, 150),
            P("torch", "wall", 3, ["start", "chest", "boss", "rest"], TORCH, "#ffe27a", GLOW, 150),
            P("banner", "wall", 7, ["start", "chest", "boss", "mini_boss"], "#7a2a30", "#e8b84a"),
            P("banner", "wall", 11, [], "#3f5a34", "#d8cfa0"),
            P("chains", "wall", 4, ["trap", "ambush"], "#5a5c66"),
            P("carving", "wall", 8, [], "#4a4252", "#1a1418"),
            P("cobweb", "wall", 9, [], "#d8d0e033"),
            P("crack", "wall", 8, [], "#1a1418", "#15111a"),
            P("bone_pile", "floor", 4, ["trap"], "#ddd0b0", "#ecdfc4"),
            P("blood", "floor", 6, ["ambush", "boss"], "#5a1a20cc", "#7a2228"),
            P("candles", "floor", 5, ["rest"], "#d8cfa0", "#ffd45a"),
            P("coffin", "floor", 45, ["combat", "mini_boss", "chest", "ambush"], "#5a3d2a", "#b89a58"),
            P("bones", "floor", 13, [], "#d8cfb0", "#ecdfc4"),
            P("rubble", "floor", 9, [], "#4a4252", "#383240"),
            P("puddle", "floor", 17, [], "#4a6a8a99", "#8fb0c855"),
            P("crack", "floor", 11, [], "#120f16cc"),
            P("moss", "floor", 15, [], "#3a5a34aa", "#6a9a4a"),
            P("rubble", "floor", 12, ["corridor"], "#4a4252", "#383240"),
            P("puddle", "floor", 14, ["corridor"], "#4a6a8a99", "#8fb0c855"),
            P("bones", "floor", 18, ["corridor"], "#d8cfb0", "#ecdfc4"),
        ]),
    # The Graveyard: a mossy yard behind an iron fence, graves and lanterns. Its floor is a lighter,
    # quieter green than the monsters' dark armor, so they read against it, and its weeds and flowers are sparse.
    "graveyard": dict(
        void="#0d1217", floors=["#343c2f", "#3b4434", "#444d3a"], face="#1a211c", top="#303f2b", line="#5c6170",
        style="fence", floor_style="cobble",
        props=[
            P("lantern", "wall", 5, [], "#2a2e28", "#b8e070", "#b8e0700b", 120),
            P("banner", "wall", 12, [], "#4a4558", "#a8a4b8"),
            P("vines", "wall", 4, [], "#2f5a2c", "#4a7a38"),
            P("carving", "wall", 12, [], "#5a4630", "#c9b890"),
            P("cobweb", "wall", 12, [], "#d8e0d033"),
            P("bone_pile", "floor", 5, ["trap"], "#ddd0b0", "#ecdfc4"),
            P("blood", "floor", 8, ["ambush"], "#5a1a20cc", "#7a2228"),
            P("candles", "floor", 4, ["rest"], "#d8cfa0", "#ffd45a"),
            P("flowers", "floor", 4, ["rest"], "#e8e4f0", "#b9a6f2"),
            P("weeds", "floor", 7, ["start"], "#3f6a34", "#587a3c"),
            P("flowers", "floor", 9, ["start"], "#e8e4f0", "#b9a6f2"),
            P("grave", "floor", 7, [], "#33261c", "#9aa0a6"),
            P("coffin", "floor", 40, ["chest", "boss", "mini_boss"], "#4a3626", "#9aa0a6"),
            P("flowers", "floor", 18, [], "#e8e4f0", "#b9a6f2"),
            P("mushrooms", "floor", 16, [], "#b8323a", "#d8cfb0"),
            P("weeds", "floor", 7, [], "#3f6a34", "#587a3c"),
            P("bones", "floor", 16, [], "#d8cfb0", "#ecdfc4"),
            P("puddle", "floor", 20, [], "#3a5a6a99", "#8fb0c855"),
            P("mist", "floor", 8, ["combat", "ambush", "trap", "rest", "mini_boss", "chest", "boss", "corridor"],
              "#b8c8c00c"),
        ]),
    # The Warcamp: an orc camp behind a palisade of sharpened stakes, packed brown earth, red war banners and bonfires.
    "warcamp": dict(
        void="#130e0a", floors=["#5a4630", "#634d34", "#6b5238"], face="#3a2a1c", top="#7a5634", line="#c9a868",
        style="fence", floor_style="plank",
        props=[
            P("rug", "room", 1, ["start"], "#5a2a22", "#c9a24a"),
            P("rug", "room", 1, ["chest"], "#6a3a22", "#e8b84a"),
            P("rug", "room", 1, ["boss"], "#6a1a1a", "#d8b04a"),
            P("rug", "room", 2, ["mini_boss"], "#4a2a22", "#c8a06a"),
            P("torch", "wall", 4, [], "#ff9a30", "#ffe27a", "#ff9a300d", 160),
            P("banner", "wall", 6, ["start", "chest", "boss", "mini_boss"], "#a8251e", "#e3d6b8"),
            P("banner", "wall", 10, [], "#6e1712", "#c9a868"),
            P("carving", "wall", 7, [], "#e3d6b8", "#3a2a1c"),
            P("chains", "wall", 5, ["trap", "ambush"], "#6a6a66"),
            P("bone_pile", "floor", 4, ["trap"], "#ddd0b0", "#ecdfc4"),
            P("blood", "floor", 5, ["ambush", "boss", "combat"], "#5a1a20cc", "#7a2228"),
            P("candles", "floor", 5, ["rest"], "#d8cfa0", "#ffd45a"),
            P("bones", "floor", 11, [], "#d8cfb0", "#ecdfc4"),
            P("rubble", "floor", 10, [], "#5a4a38", "#463a2c"),
            P("weeds", "floor", 12, [], "#6a6a34", "#8a7a3c"),
            P("crack", "floor", 12, [], "#2a1a10cc"),
        ]),
    # The Troll Caverns: wet grey stone, green moss and mushrooms, glowing crystal torches.
    "troll_caverns": dict(
        void="#0c1014", floors=["#3a4048", "#40474f", "#464e56"], face="#252a30", top="#3c4a52", line="#161a1e",
        style="brick", floor_style="cave",
        props=[
            P("rug", "room", 1, ["start"], "#3a4a3a", "#8aa070"),
            P("rug", "room", 1, ["chest"], "#3a4a4a", "#7dffa0"),
            P("rug", "room", 1, ["boss"], "#2a3a3a", "#7dffa0"),
            P("torch", "wall", 4, [], "#7dffa0", "#d8ffe0", "#7dffa00b", 150),
            P("torch", "wall", 3, ["start", "chest", "boss", "rest"], "#7dffa0", "#d8ffe0", "#7dffa00b", 150),
            P("vines", "wall", 4, [], "#3a6a34", "#5f8c3a"),
            P("cobweb", "wall", 8, [], "#d8e0d033"),
            P("carving", "wall", 9, [], "#5a6a70", "#161a1e"),
            P("crack", "wall", 7, [], "#161a1e", "#101418"),
            P("bone_pile", "floor", 5, ["trap"], "#ddd0b0", "#ecdfc4"),
            P("mushrooms", "floor", 7, ["rest", "start"], "#7dffa0", "#d8cfb0"),
            P("moss", "floor", 6, [], "#3a5a34aa", "#6a9a4a"),
            P("mushrooms", "floor", 14, [], "#5a8a6a", "#d8cfb0"),
            P("puddle", "floor", 9, [], "#4a6a8a99", "#8fb0c855"),
            P("rubble", "floor", 8, [], "#50565e", "#3a4048"),
            P("bones", "floor", 15, [], "#d8cfb0", "#ecdfc4"),
            P("crack", "floor", 11, [], "#0c1014cc"),
            P("mist", "floor", 9, ["combat", "ambush", "trap", "rest", "mini_boss", "chest", "boss", "corridor"],
              "#a8c8c00a"),
        ]),
    # The Ember Forge: black iron halls over slag, forge fires, chains and heat shimmer.
    "ember_forge": dict(
        void="#0e0808", floors=["#2c2224", "#342a2c", "#3c3032"], face="#1c1416", top="#4a3a3c", line="#0e0808",
        style="brick", floor_style="plate",
        props=[
            P("rug", "room", 1, ["start"], "#4a2a22", "#ff9a30"),
            P("rug", "room", 1, ["chest"], "#5a2a1a", "#ffc060"),
            P("rug", "room", 1, ["boss"], "#6a1a10", "#ff7a22"),
            P("torch", "wall", 3, [], "#ff7a22", "#ffc060", "#ff7a2010", 170),
            P("banner", "wall", 9, ["start", "chest", "boss", "mini_boss"], "#6a1a10", "#ff9a30"),
            P("chains", "wall", 3, [], "#6a5a58"),
            P("carving", "wall", 9, [], "#ff7a22", "#1c1416"),
            P("crack", "wall", 6, [], "#ff7a22", "#1c1416"),
            P("bone_pile", "floor", 6, ["trap"], "#ddd0b0", "#ecdfc4"),
            P("blood", "floor", 7, ["ambush", "boss"], "#5a1a20cc", "#7a2228"),
            P("crack", "floor", 6, [], "#ff7a22aa"),
            P("rubble", "floor", 7, [], "#463a3c", "#2c2224"),
            P("bones", "floor", 14, [], "#d8cfb0", "#ecdfc4"),
            P("candles", "floor", 5, ["rest"], "#ffc060", "#ffd45a"),
            P("mist", "floor", 8, ["combat", "ambush", "trap", "rest", "mini_boss", "chest", "boss", "corridor"],
              "#ff7a2008"),
        ]),
    # The Dragon's Roost: pale cold stone laid with gold, teal banners, a dragon's hoard of coffins and bones.
    "dragons_roost": dict(
        void="#0c1214", floors=["#4a4638", "#524e3e", "#5a5644"], face="#2a3436", top="#5a6a68", line="#e0b44055",
        style="brick", floor_style="scale",
        props=[
            P("rug", "room", 1, ["start"], "#1d4c42", "#e0b440"),
            P("rug", "room", 1, ["chest"], "#2f7a68", "#ffd870"),
            P("rug", "room", 1, ["boss"], "#a82a24", "#e0b440"),
            P("rug", "room", 2, ["mini_boss"], "#1d4c42", "#c89a30"),
            P("torch", "wall", 4, [], "#ffc060", "#fff0b0", "#ffc0600d", 160),
            P("torch", "wall", 3, ["start", "chest", "boss", "rest"], "#ffc060", "#fff0b0", "#ffc0600d", 160),
            P("banner", "wall", 6, ["start", "chest", "boss", "mini_boss"], "#2f7a68", "#e0b440"),
            P("banner", "wall", 10, [], "#a82a24", "#e0b440"),
            P("carving", "wall", 7, [], "#e0b440", "#2a3436"),
            P("chains", "wall", 6, ["trap", "ambush"], "#9c7a2a"),
            P("cobweb", "wall", 12, [], "#d8e0d033"),
            P("bone_pile", "floor", 5, ["trap"], "#e8dcc0", "#ecdfc4"),
            P("blood", "floor", 7, ["ambush", "boss"], "#5a1a20cc", "#7a2228"),
            P("candles", "floor", 5, ["rest"], "#ffd870", "#fff0b0"),
            P("coffin", "floor", 30, ["chest", "boss", "mini_boss", "combat"], "#9c7a2a", "#e0b440"),
            P("bones", "floor", 10, [], "#e8dcc0", "#ecdfc4"),
            P("rubble", "floor", 9, [], "#5a6a68", "#3a4644"),
            P("crack", "floor", 11, [], "#0c1214cc"),
            P("mist", "floor", 10, ["combat", "ambush", "trap", "rest", "mini_boss", "chest", "boss", "corridor"],
              "#c8e0e00a"),
        ]),
}


# The light of each theme where nothing lights it (DungeonLook.ambient, SceneLight).
AMBIENT = {
    "crypt": "#8886b2",          # cold violet: torches are the only warmth
    "graveyard": "#84a4ae",      # moonlight
    "warcamp": "#ae947a",        # dusk and smoke
    "troll_caverns": "#70949a",  # deep cave teal
    "ember_forge": "#a66c62",    # the forge's red
    "dragons_roost": "#969eaa",  # high cold air
}


def col(c):
    c = c.lstrip("#")
    r, g, b = (int(c[i:i + 2], 16) / 255.0 for i in (0, 2, 4))
    a = int(c[6:8], 16) / 255.0 if len(c) == 8 else 1.0
    return "Color(%.4f, %.4f, %.4f, %.4f)" % (r, g, b, a)


def main():
    lines = ['[gd_resource type="Resource" script_class="DungeonLooks" format=3]', "",
             '[ext_resource type="Script" path="res://scripts/game/dungeon_looks.gd" id="1_looks"]',
             '[ext_resource type="Script" path="res://scripts/game/dungeon_look.gd" id="2_look"]',
             '[ext_resource type="Script" path="res://scripts/game/dungeon_prop.gd" id="3_prop"]', ""]
    look_ids = []
    for tid, look in LOOKS.items():
        prop_ids = []
        for i, p in enumerate(look["props"]):
            pid = "Prop_%s_%d" % (tid, i)
            prop_ids.append(pid)
            lines += ['[sub_resource type="Resource" id="%s"]' % pid, 'script = ExtResource("3_prop")',
                      "kind = &\"%s\"" % p["kind"], 'placement = "%s"' % p["placement"], "every = %d" % p["every"]]
            if p["rooms"]:
                lines.append("rooms = Array[StringName]([%s])" % ", ".join('&"%s"' % r for r in p["rooms"]))
            lines += ["color = " + col(p["color"]), "color2 = " + col(p["color2"]),
                      "light = " + col(p["light"]), "light_radius = %.1f" % p["radius"], ""]
        lid = "Look_" + tid
        look_ids.append(lid)
        lines += ['[sub_resource type="Resource" id="%s"]' % lid, 'script = ExtResource("2_look")',
                  "theme_id = &\"%s\"" % tid, "void_color = " + col(look["void"])]
        if look["floors"]:
            lines.append("floor_colors = Array[Color]([%s])" % ", ".join(col(c) for c in look["floors"]))
        if look.get("floor_style"):
            lines.append("floor_style = &\"%s\"" % look["floor_style"])
        lines += ["wall_face = " + col(look["face"]), "wall_top = " + col(look["top"]),
                  "wall_line = " + col(look["line"]), "wall_style = &\"%s\"" % look["style"],
                  "ambient = " + col(AMBIENT[tid]),
                  "props = Array[ExtResource(\"3_prop\")]([%s])" % ", ".join('SubResource("%s")' % p for p in prop_ids), ""]
    lines += ["[resource]", 'script = ExtResource("1_looks")',
              'looks = Array[ExtResource("2_look")]([%s])' % ", ".join('SubResource("%s")' % l for l in look_ids), ""]
    with open(OUT, "w") as f:
        f.write("\n".join(lines))
    print("wrote", OUT, sum(len(l["props"]) for l in LOOKS.values()), "props")


if __name__ == "__main__":
    main()
