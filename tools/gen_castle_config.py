#!/usr/bin/env python3
"""Writes the castle's numbers (The castle, step 1; all numbers Proposed until the economy sim tunes them):

  python3 tools/gen_castle_config.py     -> data/kingdom/castle_config.tres (CastleConfig, scripts/sim/castle_config.gd)
  python3 tools/gen_castle_config.py -t  -> also prints the tables

Every curve is a knob below. Arrays are indexed by level 0 to 10 (index 0 is "not built") except the costs, which
are the price of reaching level 1 to 10 (index 0 is level 1).
"""
import sys

OUT = "data/kingdom/castle_config.tres"
LEVELS = 10
GOODS = ["food", "timber", "stone"]
BUILDINGS = ["keep", "farm", "lumber_camp", "quarry", "storehouse", "barracks", "walls", "watchtower"]
NAMES = {"keep": "Keep", "farm": "Farm", "lumber_camp": "Lumber camp", "quarry": "Quarry", "storehouse": "Storehouse",
         "barracks": "Barracks", "walls": "Walls and gate", "watchtower": "Watchtower"}

# --- Knobs (Proposed) ---
COST_GROWTH = 1.85            # a level costs this much times the level before
GOLD_GROWTH = 1.6            # gold grows slower than timber and stone: the treasury also pays the army
BASE_TIMBER, BASE_STONE = 60, 40   # level 1 of a producer
# building -> (price multiplier in percent, gold at level 1); the Keep is the dearest
PRICE = {"keep": (200, 500), "farm": (100, 0), "lumber_camp": (100, 0), "quarry": (100, 0), "storehouse": (80, 0),
         "barracks": (120, 300), "walls": (120, 300), "watchtower": (100, 300)}
PRODUCTION_L1 = 10           # an hour at level 1
PRODUCTION_GROWTH = 1.32     # about 25% a level
PRODUCES = {"food": "farm", "timber": "lumber_camp", "stone": "quarry"}
STORAGE_HOURS = 24           # a storehouse level holds about this many hours of the same level's production...
STORAGE_FLOOR = 600          # ...never less than this (level 0: a new Kingdom must afford its first buildings)
STORAGE_COST_ROOM = 125      # ...and at least this percent of the dearest price of one good the level below can face
KEEP_KINGDOM_LEVEL = [1, 1, 2, 3, 5, 7, 9, 12, 15, 18, 22]   # index = Keep level; Keep L needs Kingdom level this
GATE_PERCENT_PER_LEVEL = 8
BARRACKS_LEVELS_PER_SOLDIER_LEVEL = 2
BARRACKS_GOLD_PERCENT_PER_LEVEL = 3
WATCHTOWER_ARCHERS = [0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 6]
FOOD_TO_HIRE = {"grunt": 5, "archer": 8, "champion": 20, "elite": 60}
STARTING_GOODS = {"food": 100, "timber": 400, "stone": 300}
CART_PER_LEVEL = {"food": 6, "timber": 8, "stone": 6}   # per monster level at depth 100%
CART_DEPTH_PERCENT = [0, 50, 100, 160, 250]                # chest depth 1 (a Survivor run) to 4 (a god)
CART_CAP = {"food": 2000, "timber": 2000, "stone": 2000}   # one report, a server clamps to it
SWORN_LIMIT = 2
SWORN_MIN_LEVEL = 10


def cost_curve(base, growth=None):
    return [int(round(base * (growth or COST_GROWTH) ** i)) for i in range(LEVELS)]


def build():
    costs = {}
    for b in BUILDINGS:
        pct, gold = PRICE[b]
        costs[b] = {"timber": [v * pct // 100 for v in cost_curve(BASE_TIMBER)],
                    "stone": [v * pct // 100 for v in cost_curve(BASE_STONE)],
                    "gold": cost_curve(gold, GOLD_GROWTH) if gold else [0] * LEVELS}
    prod = [0] + [int(round(PRODUCTION_L1 * PRODUCTION_GROWTH ** i)) for i in range(LEVELS)]
    storage = [STORAGE_FLOOR]
    for lvl in range(1, LEVELS + 1):
        nxt = min(lvl + 1, LEVELS)
        dearest = max(costs[b][g][nxt - 1] for b in BUILDINGS for g in ("timber", "stone"))
        want = max(STORAGE_HOURS * prod[lvl], dearest * STORAGE_COST_ROOM // 100, storage[-1] + 100)
        storage.append((want + 99) // 100 * 100)
    return costs, prod, storage


def arr(v):
    return "[" + ", ".join(str(x) for x in v) + "]"


def main():
    costs, prod, storage = build()
    L = ['[gd_resource type="Resource" script_class="CastleConfig" load_steps=2 format=3]', "",
         '[ext_resource type="Script" path="res://scripts/sim/castle_config.gd" id="1"]', "", "[resource]",
         'script = ExtResource("1")']
    b_lines = []
    for b in BUILDINGS:
        b_lines.append('"%s": {"name": "%s", "timber": %s, "stone": %s, "gold": %s}' % (
            b, NAMES[b], arr(costs[b]["timber"]), arr(costs[b]["stone"]), arr(costs[b]["gold"])))
    L.append("buildings = {\n" + ",\n".join(b_lines) + "\n}")
    L.append("keep_kingdom_level = " + arr(KEEP_KINGDOM_LEVEL))
    L.append("production = {" + ", ".join('"%s": %s' % (g, arr(prod)) for g in GOODS) + "}")
    L.append("storage = " + arr(storage))
    L.append("starting_goods = {" + ", ".join('"%s": %d' % (g, STARTING_GOODS[g]) for g in GOODS) + "}")
    L.append("gate_percent_per_level = %d" % GATE_PERCENT_PER_LEVEL)
    L.append("barracks_levels_per_soldier_level = %d" % BARRACKS_LEVELS_PER_SOLDIER_LEVEL)
    L.append("barracks_gold_percent_per_level = %d" % BARRACKS_GOLD_PERCENT_PER_LEVEL)
    L.append("watchtower_archers = " + arr(WATCHTOWER_ARCHERS))
    L.append("food_to_hire = {" + ", ".join('"%s": %d' % (k, v) for k, v in FOOD_TO_HIRE.items()) + "}")
    L.append("cart_per_level = {" + ", ".join('"%s": %d' % (k, v) for k, v in CART_PER_LEVEL.items()) + "}")
    L.append("cart_depth_percent = " + arr(CART_DEPTH_PERCENT))
    L.append("cart_cap = {" + ", ".join('"%s": %d' % (k, v) for k, v in CART_CAP.items()) + "}")
    L.append("sworn_limit = %d" % SWORN_LIMIT)
    L.append("sworn_min_level = %d" % SWORN_MIN_LEVEL)
    with open(OUT, "w") as f:
        f.write("\n".join(L) + "\n")
    print("wrote", OUT)
    if "-t" in sys.argv:
        print("level | production/h | storage | " + " | ".join("%s T/S/G" % b for b in BUILDINGS))
        for lvl in range(1, LEVELS + 1):
            cells = ["%d/%d/%d" % (costs[b]["timber"][lvl - 1], costs[b]["stone"][lvl - 1], costs[b]["gold"][lvl - 1]) for b in BUILDINGS]
            print("%d | %d | %d | %s" % (lvl, prod[lvl], storage[lvl], " | ".join(cells)))
        print("storage at level 0:", storage[0])


main()
