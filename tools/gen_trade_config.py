#!/usr/bin/env python3
"""Writes the trades' numbers (Trades step 1; all numbers Proposed):

  python3 tools/gen_trade_config.py     -> data/kingdom/trade_config.tres (TradeConfig, scripts/sim/trade_config.gd)

Pay targets: ten minutes of clean-free field work = one depth 2 chest's cart (the per stroke pay is worked out in
TradeConfig from CastleConfig's cart numbers), ten minutes of hammering = twenty off the order, an hour of work = the
Renown of an hour of level 30 dungeon play.
"""
OUT = "data/kingdom/trade_config.tres"

YARDS = {
    "work_farm": ("The threshing floor", "field_hand", "food"),
    "work_lumber": ("The woodyard", "field_hand", "timber"),
    "work_quarry": ("The stoneyard", "field_hand", "stone"),
    "work_build": ("The scaffold", "builder", ""),
}
KNOBS = {
    "stroke_seconds": 2, "clean_window_ms": 500,
    "clean_percent": 150, "level_percent": 5, "party_percent": 20, "party_window_seconds": 60,
    "field_minutes": 10, "field_cart_depth": 2, "build_percent": 200,
    # tools/pacing_sim.gd: the Deep's Depth 1 pays 47,628 Renown a clear, a 12 minute clock allows five an hour (238k);
    # a plain level 30 dungeon floor pays less, so 200,000.
    "renown_per_hour": 200000,
    "xp_per_stroke": 1, "level_xp_step": 150, "max_level": 20,
    "shift_percent": 10, "shift_max_seconds": 8 * 3600,
    "report_seconds": 20, "max_strokes_per_second": 1, "max_report_seconds": 120,
    "session_gap_seconds": 120, "week_seconds": 604800,
}


def main():
    L = ['[gd_resource type="Resource" script_class="TradeConfig" load_steps=2 format=3]', "",
         '[ext_resource type="Script" path="res://scripts/sim/trade_config.gd" id="1"]', "", "[resource]",
         'script = ExtResource("1")']
    L.append("yards = {\n" + ",\n".join('"%s": {"name": "%s", "trade": "%s", "good": "%s"}' % (k, v[0], v[1], v[2])
                                       for k, v in YARDS.items()) + "\n}")
    for k, v in KNOBS.items():
        L.append("%s = %d" % (k, v))
    with open(OUT, "w") as f:
        f.write("\n".join(L) + "\n")
    print("wrote", OUT)


if __name__ == "__main__":
    main()
