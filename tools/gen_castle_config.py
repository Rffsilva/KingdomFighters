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
# --- Castle management parts 1 to 3 (docs/design/castle-management.md; Proposed) ---
# Build time in seconds by the level reached: levels 1 to 3 of a castle building are at once, level 1 of an outbuilding too.
TIME_SCALE = 100             # percent of the design's times (castle_sim.gd measured them; lower it to shorten every time)
CASTLE_MINUTES = [0, 0, 0, 0, 15, 30, 60, 120, 240, 480, 720]          # index = level reached
OUT_MINUTES = [0, 0, 30, 120, 360, 720]
QUEUE_SIZE = 3
SECOND_CREW_KEEP = 8
CHEST_SECONDS_PER_DEPTH = 600
CHEST_DEPTH_CAP = 40
CANCEL_RUNNING_REFUND_PERCENT = 50
AGE_NAMES = ["Fort", "Castle", "Citadel"]
AGE_KEEP = [1, 4, 8]
PLOT_KEEP = [2, 3, 4, 6, 8, 10]
KEEP_PER_OUT_LEVEL = 2
OUT_GOLD = [500, 1500, 4000, 10000, 25000]
OUTBUILDINGS = ["mill", "sawmill", "stonemason", "granary", "market", "stables", "workshop", "infirmary"]
OUT_NAMES = {"mill": "Mill", "sawmill": "Sawmill", "stonemason": "Stonemason", "granary": "Granary", "market": "Market",
             "stables": "Stables", "workshop": "Workshop", "infirmary": "Infirmary"}
OUT_PERCENT = {"mill": 10, "sawmill": 10, "stonemason": 10, "granary": 15, "market": 0, "stables": 10, "workshop": 8,
               "infirmary": 10}
CLEAR_REFUND_PERCENT = 50
# --- Castle management part 4: the courtyard's stops as buildings (section 4; Proposed) ---
YARD = ["forge", "vault", "training_yard", "school_of_arms", "library", "dice_table"]
YARD_NAMES = {"forge": "Forge", "vault": "Vault", "training_yard": "Training yard", "school_of_arms": "School of arms",
              "library": "Library", "dice_table": "Dice table"}
YARD_STOPS = {"forge": "Celestial Blacksmith", "vault": "Kingdom Bank", "training_yard": "Trainer",
              "school_of_arms": "Weapon Master", "library": "Skill book", "dice_table": "Gambler"}
# The perk each level above 1 gives, in tenths of a percent (the Vault: slots).
YARD_PERK = {"forge": 50, "vault": 10, "training_yard": 25, "school_of_arms": 50, "library": 50, "dice_table": 50}
YARD_GOLD = [2000, 6000, 18000, 50000]      # reaching level 2 to 5
PERK_CAP_PERCENT = 50                       # a building and a passive added on one thing, at most this
MARKET_GIVE = [0, 2, 7, 3, 4, 5]
MARKET_GET = [0, 1, 4, 2, 3, 4]
MARKET_BATCH = 10
FALLEN_CAP_PERCENT = 50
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
    L.append("castle_seconds = " + arr([m * 60 * TIME_SCALE // 100 for m in CASTLE_MINUTES]))
    L.append("outbuilding_seconds = " + arr([m * 60 * TIME_SCALE // 100 for m in OUT_MINUTES]))
    L.append("queue_size = %d" % QUEUE_SIZE)
    L.append("second_crew_keep = %d" % SECOND_CREW_KEEP)
    L.append("chest_seconds_per_depth = %d" % CHEST_SECONDS_PER_DEPTH)
    L.append("chest_depth_cap = %d" % CHEST_DEPTH_CAP)
    L.append("cancel_running_refund_percent = %d" % CANCEL_RUNNING_REFUND_PERCENT)
    L.append("age_names = [" + ", ".join('"%s"' % n for n in AGE_NAMES) + "]")
    L.append("age_keep = " + arr(AGE_KEEP))
    L.append("plot_keep = " + arr(PLOT_KEEP))
    L.append("keep_per_out_level = %d" % KEEP_PER_OUT_LEVEL)
    L.append("outbuildings = {" + ", ".join('"%s": {"name": "%s", "percent": %d}' % (o, OUT_NAMES[o], OUT_PERCENT[o]) for o in OUTBUILDINGS) + "}")
    # An outbuilding of level L costs Timber and Stone as a producer of level 2L (111 / 74 up to 15230 / 10153).
    prod_t = cost_curve(BASE_TIMBER)
    prod_s = cost_curve(BASE_STONE)
    L.append("outbuilding_cost = {\"timber\": %s, \"stone\": %s, \"gold\": %s}" % (
        arr([prod_t[2 * l - 1] for l in range(1, 6)]), arr([prod_s[2 * l - 1] for l in range(1, 6)]), arr(OUT_GOLD)))
    L.append("clear_refund_percent = %d" % CLEAR_REFUND_PERCENT)
    L.append("yard_buildings = {" + ", ".join('"%s": {"name": "%s", "stop": "%s", "perk": %d}' % (
        y, YARD_NAMES[y], YARD_STOPS[y], YARD_PERK[y]) for y in YARD) + "}")
    # Level L (2 to 5) costs Timber and Stone as an outbuilding of level L.
    L.append("yard_cost = {\"timber\": %s, \"stone\": %s, \"gold\": %s}" % (
        arr([prod_t[2 * l - 1] for l in range(2, 6)]), arr([prod_s[2 * l - 1] for l in range(2, 6)]), arr(YARD_GOLD)))
    L.append("perk_cap_percent = %d" % PERK_CAP_PERCENT)
    L.append("market_give = " + arr(MARKET_GIVE))
    L.append("market_get = " + arr(MARKET_GET))
    L.append("market_batch = %d" % MARKET_BATCH)
    L.append("fallen_cap_percent = %d" % FALLEN_CAP_PERCENT)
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
