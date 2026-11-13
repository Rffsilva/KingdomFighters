#!/usr/bin/env python3
"""Writes the realm map's numbers (The realm map, step 1; all numbers Proposed):

  python3 tools/gen_realm_map.py     -> data/kingdom/realm_config.tres (RealmConfig, scripts/sim/realm_config.gd)

36 territories (six lands in the order of the Open World lands, six each, the sixth is the capital), a home site on
the rim (the Kingdom's castle; the other rim sites only set the threat), neighbours (symmetric, the graph connected), threat. Flat map about 1600 x 900.
"""
import math
from collections import deque

OUT = "data/kingdom/realm_config.tres"
LANDS = [("scrapmoor", "goblin"), ("barrowfields", "skeleton"), ("warcamp", "orc"),
         ("deepmoss", "troll"), ("ember_marches", "demon"), ("cinderspine", "dragonkin")]
KINDS = ["farmland", "forest", "hills", "market_town", "shrine", "capital"]
MAP = (1600, 900)
CENTERS = [(330 + 470 * (i % 3), 270 + 370 * (i // 3)) for i in range(6)]
RING = 105          # distance of a land's five outer territories from its capital
CROSS = 215         # territories of different lands closer than this are neighbours
# The coast (view side, RealmMapPainter.COAST_*): a superellipse; the rim sites stand on it. The home site is the Kingdom's castle, on a small isle in the north-west sea with a causeway to the first land.
COAST_CENTER = (800, 455)
COAST_RADII = (700, 400)
COAST_POWER = 2.9
def coast(t):
    c, s = math.cos(t), math.sin(t)
    ex = 2.0 / COAST_POWER
    return (round(COAST_CENTER[0] + math.copysign(abs(c) ** ex, c) * COAST_RADII[0]),
            round(COAST_CENTER[1] + math.copysign(abs(s) ** ex, s) * COAST_RADII[1]))
SITES = [(170, 115)] + [coast(math.radians(18 + 36 * k)) for k in range(10)]
HOME = 0            # the castle's site
SITE_REACH = 170    # a home site touches the territories within this distance (at least the nearest two)

terr = []
for li, (land, _race) in enumerate(LANDS):
    cx, cy = CENTERS[li]
    for k in range(6):
        if k == 5:
            p = (cx, cy)
        else:
            a = math.radians(-90 + 72 * k + 18 * (li % 2))
            p = (round(cx + RING * 1.3 * math.cos(a)), round(cy + RING * math.sin(a) * 1.15))
        terr.append({"id": li * 6 + k, "land": land, "kind": KINDS[k], "pos": p, "n": set()})

for li in range(6):
    b = li * 6
    for k in range(5):
        terr[b + 5]["n"].add(b + k); terr[b + k]["n"].add(b + 5)
        j = (k + 1) % 5
        terr[b + k]["n"].add(b + j); terr[b + j]["n"].add(b + k)
for a in terr:
    for c in terr:
        if a["id"] < c["id"] and a["id"] // 6 != c["id"] // 6 and a["kind"] != "capital" and c["kind"] != "capital":
            if math.dist(a["pos"], c["pos"]) < CROSS:
                a["n"].add(c["id"]); c["n"].add(a["id"])

def dist(p, q): return math.dist(p, q)
sites = []
for s in SITES:
    ds = sorted((dist(s, t["pos"]), t["id"]) for t in terr if t["kind"] != "capital")
    touch = [i for d, i in ds if d <= SITE_REACH] or [ds[0][1]]
    if len(touch) < 2: touch = [ds[0][1], ds[1][1]]
    sites.append((s, sorted(touch)))

# connected?
seen = {0}; q = deque([0])
while q:
    u = q.popleft()
    for v in terr[u]["n"]:
        if v not in seen: seen.add(v); q.append(v)
assert len(seen) == 36, "map is not connected"
for t in terr:
    for v in t["n"]: assert t["id"] in terr[v]["n"]

# threat: rim 1 (touches a home site), grows one per step inward, capital 5
rim = {i for _s, tc in sites for i in tc}
d = {i: 0 for i in rim}; q = deque(rim)
while q:
    u = q.popleft()
    for v in terr[u]["n"]:
        if v not in d: d[v] = d[u] + 1; q.append(v)
for t in terr:
    t["threat"] = 5 if t["kind"] == "capital" else min(1 + d[t["id"]], 4)

def v2(p): return "Vector2i(%d, %d)" % p
lines = ['[gd_resource type="Resource" script_class="RealmConfig" load_steps=2 format=3]', '',
         '[ext_resource type="Script" path="res://scripts/sim/realm_config.gd" id="1"]', '', '[resource]',
         'script = ExtResource("1")',
         'lands = %s' % str([l for l, _r in LANDS]).replace("'", '"'),
         'land_races = %s' % str([r for _l, r in LANDS]).replace("'", '"'),
         'map_size = %s' % v2(MAP), 'territories = [']
for i, t in enumerate(terr):
    lines.append('{"id": %d, "land": "%s", "kind": "%s", "pos": %s, "neighbours": %s, "threat": %d}%s' % (
        t["id"], t["land"], t["kind"], v2(t["pos"]), sorted(t["n"]), t["threat"], "," if i < 35 else ""))
lines.append(']')
hp, ht = sites[HOME]
lines.append('home_pos = %s' % v2(hp))
lines.append('home_touches = %s' % ht)
lines += ['pay_per_hour = 25', 'pay_percent = {"market_town": 200, "capital": 400}', 'chest_hours = 24',
          'land_limit_base = 2', 'news_lines = 30', '']
open(OUT, "w").write("\n".join(lines))
print("wrote", OUT, "rim", sorted(rim))
