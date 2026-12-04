#!/usr/bin/env python3
"""Writes data/skill_trees.json: one Skill tree for each of the 12 Specials and 5 Supers of every
class (docs/design/skill-upgrades.md, docs/design/roles-and-stats.md). Every number is **Proposed**.

    python3 tools/gen_skill_trees.py

A tree is 8 nodes. A node has `ranks` (one point each, the Skill gets one point a level, levels 1 to
20), a `parent` ("" for a root: it needs the parent taken first) and `fx`, the effects of ONE rank
(the vocabulary is SkillUpgrades.apply_fx; the effects of the ranks are added up). `default` is the
order unspent points follow by themselves. A Super's tree holds its six modifiers
(tools/data/super_modifiers.json) as nodes with the modifier's id. The effects are picked by what the Skill
is (its purpose, its parts) from EFFECTS; SIGNATURES hand-tunes a few trees.
"""
import json
import sys
import os
import re
import zlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "data/skill_trees.json")

# The rules the game reads (SkillUpgrades): Proposed.
XP_PER_LEVEL = 1000   # a Skill needs XP_PER_LEVEL * n damage and healing to go from level n to n + 1
MAX_LEVEL = 20
NODE_COST = 8         # stat points of budget one active node costs
BASE_DIVISOR = 4      # a Skill opens at today's stat requirement / BASE_DIVISOR ...
BASE_MIN = 3          # ... and at least this many points
# The two cast nodes of every CAST Special (2026-12-03, docs/design/skill-upgrades.md "Cast time as a lever"): Proposed.
CAST_LONGER_PERCENT = 50      # Patient cast: the cast bar is this much longer (the cast power rule adds its own damage) ...
CAST_LONGER_POWER = 10        # ... and the damage, healing and buff strength 10% more on top
CAST_SNAP_POWER = -25         # Snap cast: no cast bar, 25% less damage and healing
CAST_SNAP_STARTUP = 10        # the frames an instant Snap cast still takes to start


# Skill purpose -> the status the Taint node adds (what the status does, not an element)
PURPOSE_STATUS = {
    "control": "rooted", "zoning": "slowed", "mobility": "slowed", "starter": "slowed",
    "extender": "slowed", "displacement": "slowed", "crowd": "burning", "burst": "staggered",
    "finisher": "staggered", "reversal": "staggered", "poke": "bleeding",
}


def parse_tres(path):
    """The [resource] keys of a .tres as {key: raw text}, ext_resources by id as {"@id": path}."""
    out = {}
    section = ""
    with open(os.path.join(ROOT, path.replace("res://", ""))) as f:
        for line in f:
            line = line.strip()
            m = re.match(r'\[ext_resource .*path="([^"]+)" id="([^"]+)"', line)
            if m:
                out["@" + m.group(2)] = m.group(1)
            if line.startswith("["):
                section = line
                continue
            if section.startswith("[resource]") and " = " in line:
                k, v = line.split(" = ", 1)
                out[k] = v
    return out


def ref(t, key):
    v = t.get(key, "")
    m = re.match(r'ExtResource\("([^"]+)"\)', v)
    return t.get("@" + m.group(1)) if m else None


def num(t, key):
    try:
        return int(float(t.get(key, "0")))
    except ValueError:
        return 0


def features(path):
    t = parse_tres(path)
    f = dict(
        support=t.get("no_hitbox") == "true",
        damage=num(t, "damage") > 0 or num(t, "damage_percent") > 0,
        heal=num(t, "heal") > 0,
        startup=num(t, "startup"),
        cast=num(t, "cast_shape") == 1 and t.get("is_special", "false") == "true",
        active=num(t, "active"),
        super=t.get("is_gauge_move") == "true" or not t.get("is_special", "false") == "true",
        area=num(t, "area_radius") > 0 or num(t, "reach") > 0,
        push=num(t, "push_distance") > 4,
        move=num(t, "move_distance") > 0,
        status=ref(t, "hit_status") is not None,
        buff=ref(t, "self_buff") is not None or ref(t, "contact_buff") is not None,
        projectile=False, straight=False, zone=False, hyper=num(t, "hyperarmor_percent") > 0,
        invuln=num(t, "invulnerable_frames") > 0,
    )
    p = ref(t, "projectile")
    if p:
        pt = parse_tres(p)
        f["projectile"] = True
        f["zone"] = num(pt, "speed") == 0
        f["straight"] = num(pt, "speed") > 0 and num(pt, "motion") == 0 and pt.get("familiar") != "true"
        f["damage"] = f["damage"] or num(pt, "damage") > 0 or True
    return f


# effect id -> (name, per-rank text, fx of one rank, ranks, test(features), "numeric" or "rule")
def E(name, text, fx, ranks, ok, rule=False):
    return dict(name=name, text=text, fx=fx, ranks=ranks, ok=ok, rule=rule)


EFFECTS = {
    "power": E("Sharpened", "+10% damage a rank.", dict(damage=10), 3, lambda f: f["damage"] and not f["support"]),
    "haste": E("Quickened", "1 frame faster to start and 2 to recover a rank.", dict(startup=-1, recovery=-2), 2,
               lambda f: f["startup"] > 4),
    "cool": E("Rested", "A rank cuts 8% off the Mana cost (the bars of a Super).", dict(cost=-8), 3, lambda f: True),
    "reach": E("Wider", "+10% area and reach a rank.", dict(area=10), 2, lambda f: f["area"] or f["projectile"]),
    "ruin": E("Lingering Wound", "Its status lasts 40% longer and it deals 5% more damage a rank.", dict(status=40, damage=5), 2,
              lambda f: f["status"]),
    "force": E("Heavy Hand", "+20% knockback and 5% more damage a rank.", dict(knock=20, damage=5), 2,
               lambda f: f["push"] and not f["support"]),
    "brace": E("Braced", "4 more guarded frames and a bit more poise a rank.", dict(invuln=4), 2,
               lambda f: f["startup"] > 8 or f["invuln"]),
    "range": E("Far Reach", "+10% range and shot speed a rank.", dict(range=10), 2, lambda f: f["projectile"] or f["move"]),
    "last": E("Lasting", "Stays out 25% longer a rank.", dict(lasting=25), 2, lambda f: f["active"] > 6 and not f["support"]),
    "afflict": E("Taint", "Puts the status of its job on whoever it hits.", dict(add_status=True), 1,
                 lambda f: f["damage"] and not f["support"] and not f["status"], True),
    "seek": E("Hunting", "Its shots home in on the nearest enemy.", dict(seek=True), 1, lambda f: f["straight"], True),
    "wave": E("Echo", "Cast again right after, for 60% of the damage.", dict(wave=True), 1, lambda f: f["straight"], True),
    "aftershock": E("Backblast", "When it ends, a shockwave bursts around you for 40% of its damage and staggers.", dict(aftershock=40), 1,
                    lambda f: f["damage"] and not f["support"] and f["startup"] > 8, True),
    "mark": E("Counted", "Marks who it hits: the party hits them 15% harder for 5 seconds.", dict(mark=15), 1,
              lambda f: f["damage"] and not f["support"], True),
    "mend": E("Warming", "Mends you as you cast it.", dict(mend=16), 1, lambda f: not f["heal"], True),
    "unflinch": E("Unflinching", "Hits cannot stop the cast.", dict(hyperarmor=50), 1,
                  lambda f: f["startup"] > 8 and not f["hyper"], True),
    "pull": E("Gathering", "Pulls enemies in instead of pushing them.", dict(pull=True), 1, lambda f: f["push"], True),
    # Support Skills (no hitbox: buffs, heals, shields)
    "potency": E("Potency", "+10% healing and buff strength a rank.", dict(heal=10, buff_power=10), 3, lambda f: f["support"]),
    "reserve": E("Reserve", "The buff lasts 15% longer a rank.", dict(buff=15), 3, lambda f: f["support"] and f["buff"]),
    "mending": E("Mending", "+12% healing a rank.", dict(heal=12), 2, lambda f: f["support"] and f["heal"]),
    "ward": E("Warded", "6 guarded frames a rank.", dict(invuln=6), 2, lambda f: f["support"]),
    "steady": E("Steady", "+1 poise level for the buff.", dict(buff_poise=1), 1, lambda f: f["support"] and f["buff"], True),
}

# what each purpose likes, first listed first (the tree takes the first ones that fit)
PREFER = {
    "control": ["ruin", "afflict", "force", "pull", "reach", "brace", "last"],
    "crowd": ["reach", "last", "aftershock", "afflict", "ruin", "force", "range"],
    "burst": ["aftershock", "unflinch", "mark", "reach", "brace", "afflict", "force"],
    "finisher": ["aftershock", "mark", "unflinch", "force", "reach", "afflict", "brace"],
    "starter": ["reach", "range", "afflict", "force", "brace", "last"],
    "extender": ["range", "reach", "afflict", "force", "last"],
    "mobility": ["range", "brace", "unflinch", "afflict", "reach"],
    "reversal": ["brace", "unflinch", "force", "reach", "afflict"],
    "displacement": ["force", "pull", "reach", "range", "afflict"],
    "zoning": ["range", "seek", "reach", "last", "ruin", "afflict"],
    "poke": ["range", "seek", "wave", "afflict", "reach", "mark"],
    "buff": ["reserve", "steady", "ward", "mending", "cool"],
    "sustain": ["mending", "reserve", "ward", "steady", "cool"],
}
GENERIC = ["reach", "range", "afflict", "mark", "seek", "wave", "force", "brace", "mend", "last", "ruin", "unflinch", "aftershock"]

# The tree's shape: slot -> (parent slot or "", ranks wanted); the default order of the points
SHAPE = {1: ("", 3), 2: ("", 2), 3: (1, 3), 4: (1, 2), 5: (2, 2), 6: (3, 2), 7: (5, 2), 8: (6, 2)}
DEFAULT_ORDER = [1, 3, 2, 4, 5, 6, 7, 8]


def pick_effects(path, f, purpose):
    seed = zlib.crc32(path.encode())
    support = f["support"]
    chosen = []

    def add(eid):
        e = EFFECTS[eid]
        if eid not in chosen and e["ok"](f):
            chosen.append(eid)

    if support:
        add("potency")
        add("cool")
        order = PREFER.get(purpose, PREFER["buff"]) + ["mend", "last", "reserve", "mending", "ward", "steady", "cool"]
    else:
        add("power")
        add("haste") if EFFECTS["haste"]["ok"](f) else add("cool")
        order = PREFER.get(purpose, []) + GENERIC + ["cool", "haste"]
        # a little variety between Skills of one purpose
        head = order[:6]
        k = seed % len(head)
        order = head[k:] + head[:k] + order[6:]
    for eid in order:
        add(eid)
        if len(chosen) >= 8:
            break
    for eid in ["cool", "haste", "power", "ward", "brace", "reach", "range"]:
        if len(chosen) >= 8:
            break
        e = EFFECTS[eid]
        if eid not in chosen and (e["ok"](f) or eid in ("cool",)):
            chosen.append(eid)
    return chosen[:8]


def build_tree(path, purpose, signature):
    f = features(path)
    ids = pick_effects(path, f, purpose)
    # numeric effects first in the roots, rules last (the capstone is a rule when there is one)
    rules = [i for i in ids if EFFECTS[i]["rule"]]
    nums = [i for i in ids if not EFFECTS[i]["rule"]]
    ordered = nums[:2] + [i for i in nums[2:5]] + rules[:3]
    for i in ids:
        if i not in ordered:
            ordered.append(i)
    ordered = ordered[:8]
    # slots 6 to 8 want rules or lasting effects; keep what is left in order
    nodes = []
    slot_ids = {}
    for n, eid in enumerate(ordered, 1):
        slot_ids[n] = eid
    for n, eid in slot_ids.items():
        e = EFFECTS[eid]
        parent_slot, want = SHAPE[n]
        nodes.append(dict(id=eid, name=e["name"], text=e["text"], fx=e["fx"], parent=slot_ids.get(parent_slot, ""),
                          ranks=e["ranks"]))
    for node in signature or []:
        for i, n in enumerate(nodes):
            if n["id"] == node.get("replaces"):
                keep = dict(n)
                keep.update({k: v for k, v in node.items() if k != "replaces"})
                nodes[i] = keep
                # children follow the new id
                for m in nodes:
                    if m["parent"] == n["id"]:
                        m["parent"] = keep["id"]
    return nodes


def cast_nodes(nodes, f):
    """A CAST Special's two exclusive cast nodes replace its two weakest template nodes: the last two of the
    tree (slots 7 and 8, the leaves the Skill's purpose likes least). Both hang under the first node and are
    left out of the default path."""
    if not f["cast"] or len(nodes) < 8:
        return nodes
    root = nodes[0]["id"]
    pf = dict(cast_time=CAST_LONGER_PERCENT, damage=CAST_LONGER_POWER, heal=CAST_LONGER_POWER)
    sf = dict(instant=True, damage=CAST_SNAP_POWER, heal=CAST_SNAP_POWER)
    if f["support"] and not f["heal"]:
        pf["buff_power"] = CAST_LONGER_POWER
        sf["buff_power"] = CAST_SNAP_POWER
    return nodes[:6] + [
        dict(id="patient", name="Patient cast", text="The cast takes %d%% longer and hits %d%% harder on top of the longer cast." % (CAST_LONGER_PERCENT, CAST_LONGER_POWER),
             fx=pf, parent=root, ranks=1, excludes="snap"),
        dict(id="snap", name="Snap cast", text="No cast bar, but %d%% less damage and healing." % -CAST_SNAP_POWER,
             fx=sf, parent=root, ranks=1, excludes="patient"),
    ]


def default_of(nodes):
    # the order the points follow: roots first, a node before its children, the power first
    order = []
    ids = [n["id"] for n in nodes]
    for slot in DEFAULT_ORDER:
        if slot - 1 < len(ids):
            order.append(ids[slot - 1])
    return [i for i in order if i not in ("patient", "snap")]


def super_tree(path, mods, f):
    nodes = []
    power = EFFECTS["power"] if EFFECTS["power"]["ok"](f) else EFFECTS["potency"]
    pid = "power" if power is EFFECTS["power"] else "potency"
    nodes.append(dict(id=pid, name=power["name"], text=power["text"], fx=power["fx"], parent="", ranks=4))
    cool = EFFECTS["cool"]
    nodes.append(dict(id="cool", name=cool["name"], text=cool["text"], fx=cool["fx"], parent="", ranks=3))
    for i, m in enumerate(mods):
        # the three that came with the Super sit under the two roots, the three that were unlocked by quests under them
        parent = [pid, pid, "cool"][i] if i < 3 else nodes[2 + i - 3]["id"]
        nodes.append(dict(id=m["id"], name=m["name"], text=m["text"], fx=m["fx"], parent=parent, ranks=1))
    return nodes


# Hand-tuned trees: skill id -> list of nodes that replace the picked effect `replaces`
SIGNATURES = {
    "emperors_decree": [dict(replaces="mark", id="decree", name="Executioner", text="Finishes a wounded enemy: +40% damage a rank.",
                             fx=dict(damage=40), ranks=1)],
    "umbral_step": [dict(replaces="haste", id="shadow_step", name="Lighter Step", text="2 frames faster to start and 3 to recover a rank.",
                         fx=dict(startup=-2, recovery=-3), ranks=2)],
    "incense_trail": [dict(replaces="potency", id="incense", name="Soothing Smoke", text="+14% healing a rank.", fx=dict(heal=14, buff_power=8), ranks=3)],
    "familiar_tome": [dict(replaces="power", id="bite", name="Sharper Familiar", text="+12% damage a rank.", fx=dict(damage=12), ranks=3)],
    "wolf_form": [dict(replaces="power", id="fangs", name="Sharper Fangs", text="+12% damage a rank.", fx=dict(damage=12), ranks=3)],
    "burning_familiar": [dict(replaces="power", id="embers", name="Hotter Embers", text="+12% damage a rank.", fx=dict(damage=12), ranks=3)],
}


def main():
    pools = json.load(open(os.path.join(ROOT, "data/skill_pools.json")))
    purposes = json.load(open(os.path.join(ROOT, "data/skill_purposes.json")))["skills"]
    mods = json.load(open(os.path.join(ROOT, "tools/data/super_modifiers.json")))
    trees = {}
    for arch, kinds in pools.items():
        for kind, paths in kinds.items():
            for path in paths:
                f = features(path)
                sid = os.path.basename(path)[:-5]
                if kind == "special":
                    nodes = cast_nodes(build_tree(path, purposes.get(path, ""), SIGNATURES.get(sid)), f)
                else:
                    m = mods.get(path, [])
                    nodes = super_tree(path, m, f)
                trees[path] = dict(nodes=nodes, default=default_of(nodes) if kind == "special" else
                                   [n["id"] for n in nodes if n["parent"] == ""] + [n["id"] for n in nodes if n["parent"] != ""])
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
                    sys.exit("%s: %s %r is already defined" % (name, key, k))
                hand[key][k] = v
    for path, tree in hand["trees"].items():
        nodes = tree["nodes"]
        order = [n["id"] for n in nodes if not n.get("capstone")]
        # roots first, a node before its children
        default = [i for i in order if next(n for n in nodes if n["id"] == i)["parent"] == ""]
        for i in order:
            if i not in default:
                default.append(i)
        trees[path] = dict(nodes=nodes, default=tree.get("default", default))
        # the default build: the capstone a Skill takes by itself (every hand tree names one)
        cap = tree.get("default_capstone", "")
        if not any(n["id"] == cap and n.get("capstone") for n in nodes):
            sys.exit("%s: default_capstone %r is not one of its capstones" % (path, cap))
        trees[path]["default_capstone"] = cap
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
