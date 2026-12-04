#!/usr/bin/env python3
"""Writes data/loot/cut_table.tres from tools/data/cuts.json (docs/content/gear-cuts-spec.md): every cut
(a class play style on a piece of class armor), its two lines and its set bonuses, and the table-wide numbers.
All numbers are Proposed baselines, tweakable in the json (then rerun this).

  python3 tools/gen_cuts.py
"""
import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "tools", "data", "cuts.json")
OUT = os.path.join(ROOT, "data", "loot", "cut_table.tres")


def ints(values):
    return "Array[int]([%s])" % ", ".join(str(v) for v in values)


def q(text):
    return '"%s"' % text.replace("\\", "\\\\").replace('"', '\\"')


def main():
    d = json.load(open(SRC))
    lines = ['[gd_resource type="Resource" script_class="CutTable" format=3]', "",
             '[ext_resource type="Script" path="res://scripts/sim/cut_table.gd" id="1_table"]',
             '[ext_resource type="Script" path="res://scripts/sim/cut_data.gd" id="2_cut"]', ""]
    for c in d["cuts"]:
        lines += ['[sub_resource type="Resource" id="Resource_%s"]' % c["id"], 'script = ExtResource("2_cut")',
                  'id = &"%s"' % c["id"], 'archetype = &"%s"' % c["archetype"], "display_name = %s" % q(c["name"]),
                  'main_line = &"%s"' % c["main"], 'small_line = &"%s"' % c["small"]]
        if c.get("default"):
            lines.append("is_default = true")
        two = c.get("two")
        if two:
            if "line" in two:
                lines += ['bonus_two_line = &"%s"' % two["line"], "bonus_two_percent = %d" % two["percent"]]
            else:
                lines += ['bonus_two_rule = &"%s"' % two["rule"], "bonus_two_values = %s" % ints(two["values"])]
            lines.append("bonus_two_text = %s" % q(two["text"]))
        four = c.get("four")
        if four:
            lines += ['bonus_four_rule = &"%s"' % four["rule"], "bonus_four_values = %s" % ints(four["values"]),
                      "bonus_four_text = %s" % q(four["text"])]
        lines.append("")
    refs = ", ".join('SubResource("Resource_%s")' % c["id"] for c in d["cuts"])
    lines += ["[resource]", 'script = ExtResource("1_table")',
              'cuts = Array[ExtResource("2_cut")]([%s])' % refs,
              "full_set_percent_by_tier = %s" % ints(d["full_set_percent_by_tier"]),
              "small_line_percent = %d" % d["small_line_percent"],
              "slot_share = %s" % ints(d["slot_share"]),
              "recut_gold_per_tier = %d" % d["recut_gold_per_tier"], ""]
    with open(OUT, "w") as f:
        f.write("\n".join(lines))
    print("wrote", OUT, len(d["cuts"]), "cuts")


if __name__ == "__main__":
    main()
