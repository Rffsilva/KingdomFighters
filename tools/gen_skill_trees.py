#!/usr/bin/env python3
"""Writes data/skill_trees.json: the Skill tree of each of the 12 Specials and 5 Supers of every class
(docs/design/skill-upgrades.md, docs/design/roles-and-stats.md). Every number is **Proposed**.

    python3 tools/gen_skill_trees.py

Since 2026-12-04 every tree is hand designed: this script is the merger and the validator. The trees are in
tools/data/skill_trees_hand.json (the Cleric's first designs) and tools/data/skill_trees/<class>.json (one file a class:
{"styles": {class: [3 styles]}, "trees": {skill path: {"nodes": [...], "default_capstone": id}}}). A node has `ranks`
(one point each, the Skill gets one point a level, levels 1 to 20), a `parent` ("" for a root: it needs the parent taken first),
`fx` (the effects of ONE rank, the vocabulary is SkillUpgrades.apply_fx) and, for a capstone, `capstone: true` and a `style`.
A Special has 4 plain nodes and 3 capstones, a Super 3 plain nodes (the Gladiator's Arena Quake 4) and 3 capstones.
The generic template that built the older trees (22 effects, a purpose table, the two cast nodes, the Super modifiers of
tools/data/super_modifiers.json) was removed on 2026-12-04; git history has it. The script stops with an error when a
Skill of data/skill_pools.json has no hand tree, a tree is not of that shape, or a default capstone or style is not valid.
"""
import json

import tree_icons
import sys
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "data/skill_trees.json")

# The rules the game reads (SkillUpgrades): Proposed.
XP_PER_LEVEL = 1000   # a Skill needs XP_PER_LEVEL * n damage and healing to go from level n to n + 1
MAX_LEVEL = 20
NODE_COST = 8         # stat points of budget one active node costs
BASE_DIVISOR = 4      # a Skill opens at today's stat requirement / BASE_DIVISOR ...
BASE_MIN = 3          # ... and at least this many points
CAST_SNAP_STARTUP = 10        # the frames an instant cast (the `instant` fx) still takes to start
PLAIN_NODES = {"special": 4, "super": 3}
CAPSTONES = 3
PLAIN_NODES_EXCEPTIONS = {"res://data/supers/arena_quake.tres": 4}   # designed with 4 plain nodes
MIN_PLAIN_RANKS = {"special": 9, "super": 6}


# Skill purpose -> the status the Taint node adds (what the status does, not an element)
PURPOSE_STATUS = {
    "control": "rooted", "zoning": "slowed", "mobility": "slowed", "starter": "slowed",
    "extender": "slowed", "displacement": "slowed", "crowd": "burning", "burst": "staggered",
    "finisher": "staggered", "reversal": "staggered", "poke": "bleeding",
}



def fail(message):
    sys.exit("gen_skill_trees: " + message)


def validate(path, kind, arch, tree, style_ids):
    nodes = tree["nodes"]
    ids = [n["id"] for n in nodes]
    if len(set(ids)) != len(ids):
        fail("%s: a node id is used twice" % path)
    caps = [n for n in nodes if n.get("capstone")]
    plain = [n for n in nodes if not n.get("capstone")]
    want = PLAIN_NODES_EXCEPTIONS.get(path, PLAIN_NODES[kind])
    if len(plain) != want or len(caps) != CAPSTONES:
        fail("%s: %d plain nodes and %d capstones, wanted %d and %d" % (path, len(plain), len(caps), want, CAPSTONES))
    if sum(n["ranks"] for n in plain) < MIN_PLAIN_RANKS[kind]:
        fail("%s: fewer than %d plain ranks" % (path, MIN_PLAIN_RANKS[kind]))
    for n in nodes:
        if not n.get("name") or not n.get("fx") or not n.get("text"):
            fail("%s/%s: a node needs a name, a text and effects" % (path, n["id"]))
        if n["parent"] != "" and n["parent"] not in ids:
            fail("%s/%s: parent %r does not exist" % (path, n["id"], n["parent"]))
    for n in caps:
        if n["ranks"] != 1 or n["parent"] != "":
            fail("%s/%s: a capstone is one rank with no parent" % (path, n["id"]))
        if n.get("style", "") not in style_ids + [""]:
            fail("%s/%s: style %r is not one of %s's (%s)" % (path, n["id"], n.get("style"), arch, ", ".join(style_ids)))
    cap = tree.get("default_capstone", "")
    if not any(n["id"] == cap for n in caps):
        fail("%s: default_capstone %r is not one of its capstones" % (path, cap))


def main():
    pools = json.load(open(os.path.join(ROOT, "data/skill_pools.json")))
    hand = json.load(open(os.path.join(ROOT, "tools/data/skill_trees_hand.json")))
    # one file a class next to it (tools/data/skill_trees/<class>.json: {"styles": {class: [...]}, "trees": {...}})
    extra_dir = os.path.join(ROOT, "tools/data/skill_trees")
    for name in sorted(os.listdir(extra_dir)):
        if not name.endswith(".json"):
            continue
        more = json.load(open(os.path.join(extra_dir, name)))
        for key in ("styles", "trees"):
            for k, v in more.get(key, {}).items():
                if k in hand[key]:
                    fail("%s: %s %r is already defined" % (name, key, k))
                hand[key][k] = v
    trees = {}
    for arch, kinds in pools.items():
        style_ids = [st["id"] for st in hand["styles"].get(arch, [])]
        if len(style_ids) != 3:
            fail("%s has %d styles, wanted 3" % (arch, len(style_ids)))
        for kind, paths in kinds.items():
            for path in paths:
                tree = hand["trees"].get(path)
                if tree is None:
                    fail("%s (%s, %s) has no hand tree" % (path, arch, kind))
                validate(path, "special" if kind == "special" else "super", arch, tree, style_ids)
                nodes = tree["nodes"]
                icons = tree_icons.assign(nodes)
                for n in nodes:
                    n["icon"] = icons[n["id"]]
                    if not tree_icons.exists(n["icon"]):
                        fail("%s: node %s names icon %r, which art/icons/ does not hold" % (path, n["id"], n["icon"]))
                order = [n["id"] for n in nodes if not n.get("capstone")]
                # roots first, a node before its children
                default = [i for i in order if next(n for n in nodes if n["id"] == i)["parent"] == ""]
                for i in order:
                    if i not in default:
                        default.append(i)
                trees[path] = dict(nodes=nodes, default=tree.get("default", default), default_capstone=tree["default_capstone"])
    unused = sorted(set(hand["trees"]) - set(trees))
    if unused:
        fail("hand trees for Skills that are in no pool: %s" % ", ".join(unused))
    data = dict(
        capstone_points=hand["capstone_points"], styles=hand["styles"],
        xp_per_level=XP_PER_LEVEL, max_level=MAX_LEVEL, node_cost=NODE_COST,
        base_divisor=BASE_DIVISOR, base_min=BASE_MIN,
        cast_snap_startup=CAST_SNAP_STARTUP,
        purpose_status=PURPOSE_STATUS,
        default_status="poisoned",
        trees=trees,
    )
    with open(OUT, "w") as fh:
        json.dump(data, fh, indent=1)
        fh.write("\n")
    sizes = [len(t["nodes"]) for t in trees.values()]
    ranks = [sum(n["ranks"] for n in t["nodes"]) for t in trees.values()]
    print("wrote", OUT, len(trees), "trees, nodes", min(sizes), max(sizes), "ranks", min(ranks), max(ranks))


if __name__ == "__main__":
    main()
