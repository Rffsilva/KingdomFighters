#!/usr/bin/env python3
"""Writes each archetype's Skill pool (decided 2026-10-18): the Specials, Supers and
Ultimates listed in tools/skill_pools/<archetype>.py, as .tres data, and adds them to
the training catalog (the pool the Characters screen's level-up offers draw from),
their arm motions to art/human/rig.tres and their looks to art/style/effects.tres.

    python3 tools/gen_skill_pools.py            # every archetype
    python3 tools/gen_skill_pools.py barbarian  # one archetype

Every number is in the spec files (**Proposed**). A spec is a dict of the
ActionData fields under short keys (see `stage()` below); Specials get their Mana
from their star chart budget (10 + 0.75 x budget, rounded to 5, 20 to 40) unless
the spec sets `mana`. Supers and Ultimates get their gauge rules (super poise,
invulnerable through SF, or SF and AF for Ultimates) from their category.
Rerunning rewrites the files and entries it owns; it never touches other Skills.
"""
import importlib.util
import glob
import json
import os
import re
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_cooldowns import cooldown_ticks_for_mana  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import hitstop_ladder  # noqa: E402
import skill_chart  # noqa: E402

POOLS = os.path.join(ROOT, "tools/skill_pools")
CATALOG = os.path.join(ROOT, "data/training_catalog.tres")
RIG = os.path.join(ROOT, "art/human/rig.tres")
EFFECTS = os.path.join(ROOT, "art/style/effects.tres")
# Which archetype each pool Skill belongs to, by kind (read by tools/skill_chart.py and the tests).
MANIFEST = os.path.join(ROOT, "data/skill_pools.json")
# Every pool Skill's numbers and star chart, for reading.
DOC = os.path.join(ROOT, "docs/content/skill-pools.md")

TYPES = {"neutral": 0, "melee": 1, "magic": 2, "holy": 3, "ranged": 4}
STATS = {"str": "strength", "int": "intelligence", "prec": "dexterity", "spirit": "spirit"}
# An archetype's own stats, for a Neutral Skill's own scaling (pure 100, hybrid 60 / 60).
ARCHETYPE_STATS = {
    "barbarian": ["str"], "wizard": ["int"], "ranger": ["prec"], "cleric": ["spirit"],
    "gladiator": ["str", "prec"], "crusader": ["str", "spirit"], "druid": ["str", "int"],
    "assassin": ["int", "prec"], "scholar": ["int", "spirit"], "monk": ["prec", "spirit"],
}
FOLDER = {"special": "data/specials", "super": "data/supers", "ultimate": "data/supers"}
# The Ultimates were retired into 2-bar Supers (docs/design/skill-rework.md):
# the "ultimate" category is listed with the Supers.
CATALOG_KEY = {"special": "specials", "super": "supers", "ultimate": "supers"}


def load_specs(name):
    spec = importlib.util.spec_from_file_location(name, os.path.join(POOLS, name + ".py"))
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return [settle(s) for s in mod.SKILLS]


def settle(s):
    """Rules every pool Skill keeps whatever its spec says: a follow-up has its Skill's class, and a Special
    without a hitbox costs Mana and buffs its user (a short step of speed after a dash, a poise
    step after a prayer)."""
    s = dict(s)
    n = s
    while n.get("next"):
        n["next"] = dict(n["next"])
        n["next"].pop("type", None)
        n = n["next"]
    if s["cat"] == "special" and s.get("no_hitbox"):
        s.setdefault("mana", 25)
        s.setdefault("stam", 10)
        if not s.get("self_buff"):
            moving = s.get("move") or s.get("trail")
            s["self_buff"] = dict(id=s["id"], name=s["name"], duration=240,
                                  **(dict(move=110) if moving else dict(poise=1)))
    return s


class Writer:
    """One .tres file: its external resources, sub-resources and fields."""

    def __init__(self, script_class, script_path):
        self.script_class = script_class
        self.ext = [("Script", script_path, "1_script")]
        self.subs = []
        self.fields = []

    def ref(self, path, kind="Resource"):
        for k, p, i in self.ext:
            if p == path:
                return 'ExtResource("%s")' % i
        i = "%d_ref" % (len(self.ext) + 1)
        self.ext.append((kind, path, i))
        return 'ExtResource("%s")' % i

    def sub(self, script_path, fields):
        sid = "Sub_%d" % (len(self.subs) + 1)
        self.subs.append((self.ref(script_path, "Script"), sid, fields))
        return 'SubResource("%s")' % sid

    def text(self):
        out = ['[gd_resource type="Resource" script_class="%s" format=3]' % self.script_class, ""]
        for k, p, i in self.ext:
            out.append('[ext_resource type="%s" path="%s" id="%s"]' % (k, p, i))
        out.append("")
        for script, sid, fields in self.subs:
            out.append('[sub_resource type="Resource" id="%s"]' % sid)
            out.append("script = " + script)
            out += ["%s = %s" % kv for kv in fields]
            out.append("")
        out.append("[resource]")
        out.append('script = ExtResource("1_script")')
        out += ["%s = %s" % kv for kv in self.fields]
        return "\n".join(out) + "\n"


def res_path(rel):
    return "res://" + rel


def write(rel, text):
    path = os.path.join(ROOT, rel)
    with open(path, "w") as f:
        f.write(text)


def quote(s):
    return '"%s"' % s.replace('"', '\\"')


def nearest(v, options):
    return min(options, key=lambda o: (abs(o - v), o))


def snap_buff(b):
    """Puts every effect on a buff tier (data/buff_tiers.tres): speeds +10 / 20 / 30%,
    hit damage 2 / 3 / 4, refills 33 / 66 / 100%."""
    b = dict(b)
    for key in ("move", "speed"):
        if key in b:
            b[key] = 100 + nearest(b[key] - 100, [10, 20, 30])
    if "bonus" in b:
        b["bonus"] = nearest(b["bonus"], [2, 3, 4])
    if "poise" in b:
        b["poise"] = nearest(b["poise"], [1, 2, 3])
    for key in ("refill_dodge",):
        if b.get(key) is not True and b.get(key):
            b[key] = 33 * b[key] + (1 if b[key] == 3 else 0) if b[key] <= 3 else nearest(b[key], [33, 66, 100])
    return b


def write_buff(rel, b):
    b = snap_buff(b)
    w = Writer("BuffData", "res://scripts/sim/buff_data.gd")
    w.fields += [("id", '&"%s"' % b["id"]), ("display_name", quote(b["name"])), ("duration", b.get("duration", 480))]
    for key, field in [("poise", "poise_bonus"), ("move", "move_speed_percent"),
                       ("speed", "action_speed_percent"), ("bonus", "hit_bonus_damage")]:
        if key in b:
            w.fields.append((field, b[key]))
    if b.get("max_health"):
        w.fields.append(("max_health_percent", b["max_health"]))
    for key, field in [("refill_dodge", "refill_dodge_percent")]:
        if b.get(key):
            # True refills the whole bar; a number is a BuffTiers refill step.
            w.fields.append((field, 100 if b[key] is True else b[key]))
    write(rel, w.text())


def write_projectile(rel, p):
    w = Writer("ProjectileData", "res://scripts/sim/projectile_data.gd")
    w.fields += [("speed", p.get("speed", 330)), ("lifetime", p.get("lifetime", 60)), ("radius", p.get("radius", 12)),
                 ("spawn_distance", p.get("spawn", 28))]
    if p.get("hits", 1) > 1:
        w.fields += [("max_hits", p["hits"]), ("hit_interval", p.get("interval", 10))]
    if p.get("pierce"):
        w.fields.append(("pierce", "true"))
    # Duration Skills (docs/design/class-identity.md): orbs that circle the user and
    # familiars (the Wizard's unique) that hunt on their own.
    motion = {"orbit": 1, "seek": 2}.get(p.get("motion", ""), 0)
    if motion:
        w.fields += [("motion", motion), ("orbit_radius", p.get("orbit", 60)), ("orbit_turn", p.get("turn", 1)),
                     ("orbit_count", p.get("count", 1))]
        if motion == 2:
            w.fields.append(("seek_range", p.get("seek", 300)))
    if p.get("familiar"):
        w.fields += [("familiar", "true"), ("familiar_look", '&"%s"' % p["familiar"])]
    # A healing zone (the Cleric's unique): it heals its owner's side inside it.
    if p.get("heal"):
        w.fields += [("heal_pulse", p["heal"]), ("heal_interval", p.get("heal_every", 60))]
    # Signatures (trinity step 6a): Consecration's hyperarmor, the Scholar's ally familiar, the Assassin's Shades.
    if p.get("hyper"):
        w.fields.append(("hyperarmor_percent", p["hyper"]))
    if p.get("follows_ally"):
        w.fields += [("follows_ally", "true"), ("follow_range", p.get("follow_range", 500))]
    if p.get("shade"):
        w.fields.append(("shade", "true"))
    write(rel, w.text())


# The shapes the arena can draw for each kind of effect (EffectLooks), and the
# nearest drawable one for a shape a spec names in the wrong place.
FLYING = {"orb", "fireball", "beam", "arrow", "knife", "axe", "boulder", "shard", "missile", "spark", "crescent",
          "cloud", "vine", "chain", "spear", "glyph", "tornado", "palm", "ki", "roar", "bolt", "shuriken", "chakram",
          "twin_knife", "roots", "fissure", "stampede", "crawl_rune"}
STRIKE = {"pillar", "rune", "arrow_rain", "meteor", "lightning", "flames", "thorns", "clap"}
AREA = {"shockwave", "quake", "spin", "nova", "vortex", "frost", "flames", "thorns", "bloom", "holy_light", "rune_ring",
        "sky_bolts", "meteor_shower", "sky_lightning", "clock", "roar", "sweep", "chi", "gale"}
NEAREST = {"fissure": "thorns", "roots": "thorns", "chain": "thorns", "shockwave": "clap", "palm": "clap",
           "crescent": "clap", "vortex": "rune", "rune_ring": "rune", "crawl_rune": "rune", "glyph": "rune",
           "frost": "rune", "holy_light": "pillar", "tornado": "pillar", "cloud": "flames",
           "sky_lightning": "lightning", "lightning": "spark", "rune": "glyph", "flames": "fireball",
           "crash": "quake", "arrow_rain": "sky_bolts", "pillar": "holy_light", "meteor": "meteor_shower"}


def fit_shape(shape, allowed):
    if shape in allowed:
        return shape
    near = "sweep" if shape == "crescent" and allowed is AREA else NEAREST.get(shape)
    if near in allowed:
        return near
    return sorted(allowed)[0] if not ("orb" in allowed) else "orb"


def stage(arche, cat, s, sid, folder, first, looks, motions):
    """Writes one stage (the Skill, or a follow-up) and returns its res:// path."""
    rel = "%s/%s.tres" % (folder, sid)
    w = Writer("ActionData", "res://scripts/sim/action_data.gd")
    typ = TYPES[s.get("type", "neutral")]
    gauge = cat != "special"
    sf, af, rf = s["f"]
    f = w.fields
    f += [("id", '&"%s"' % sid), ("display_name", quote(s["name"]))]
    if s.get("desc"):
        f.append(("description", quote(s["desc"])))
    if typ:
        f.append(("required_class", typ))
    f += [("kind", 0), ("startup", sf), ("active", af), ("recovery", rf)]
    attack = typ in (1, 4)
    if attack:
        f.append(("damage_percent", s.get("dmg", 0)))
    else:
        f.append(("damage", s.get("dmg", 0)))
    hs = s.get("hs", 0)
    f += [("hitstun", hs), ("blockstun", s.get("bs", hs // 3))]
    poise = {"special": s.get("poise", 0), "super": 3, "ultimate": 4}[cat]
    # The hit freeze ladder (tools/hitstop_ladder.json): the Skill's rung by its cost, a short
    # freeze on a stage with a follow-up, `stop` is the freeze before the ladder.
    rung = hitstop_ladder.rung_of_cost(cat == "special", 1 if cat == "super" else 2)
    stop = hitstop_ladder.freeze(s.get("stop", 0 if s.get("no_hitbox") else 10), rung,
                                 has_next=bool(s.get("next")),
                                 rehit_melee=bool(s.get("rehit")) and "proj" not in s)
    f += [("poise", poise), ("hitstop", stop)]
    for key, field in [("reach", "reach"), ("hw", "half_width"), ("area", "area_radius"), ("rehit", "rehit_interval"),
                       ("auto_face", "auto_face_range"), ("heal", "heal"),
                       ("heal_r", "heal_radius")]:
        if s.get(key):
            f.append((field, s[key]))
    if "push" in s:
        f += [("push_distance", s["push"][0]), ("push_frames", s["push"][1])]
    if cat == "special" and first:
        f += [("is_special", "true"), ("cooldown_ticks", cooldown_ticks_for_mana(s.get("mana", 30)))]
    if gauge:
        if first:
            f.append(("super_cost", 1 if cat == "super" else 2))
        f.append(("is_gauge_move", "true"))
        if cat == "ultimate":
            f.append(("cancels_anything", "true"))
    if s.get("no_hitbox"):
        f.append(("no_hitbox", "true"))
    if "proj" in s:
        prel = "%s/%s_projectile.tres" % (folder, sid)
        write_projectile(prel, s["proj"])
        f.append(("projectile", w.ref(res_path(prel))))
    if typ == 0 and s.get("dmg", 0) > 0:
        stats = ARCHETYPE_STATS[arche]
        # Hundredths of a percent a point, 4.5x the old 100 / 60 (2026-10-30): a Neutral Skill's
        # scaling grows with the stats like a weapon's does (docs/design/progression.md).
        pts = 450 if len(stats) == 1 else 270
        f.append(("own_scaling", w.sub("res://scripts/sim/stat_scaling.gd", [(STATS[x], pts) for x in stats])))
    for key, field in [("self_buff", "self_buff"), ("contact_buff", "contact_buff")]:
        if key in s:
            b = s[key]
            brel = "%s/%s.tres" % (folder, b["id"] if b["id"] != sid else sid + "_buff")
            write_buff(brel, b)
            f.append((field, w.ref(res_path(brel))))
            looks["buff_types"][b["id"]] = s.get("look", "blunt")
    if s.get("status"):
        f.append(("hit_status", w.ref("res://data/statuses/%s.tres" % s["status"])))
    # The uniques (docs/design/class-identity.md): Hyperarmor (Strength), Mark (Dexterity).
    if s.get("hyper"):
        f.append(("hyperarmor_percent", s["hyper"]))
    # Signatures (trinity step 6a, docs/design/roles-and-stats.md "Hybrid signatures").
    for key, field in [("taunt", "taunt_ticks"), ("mark_heal", "mark_heal_percent"), ("execute", "execute_percent")]:
        if s.get(key):
            f.append((field, s[key]))
    for key in ("pass_heal", "blink_to_shade"):
        if s.get(key):
            f.append((key, "true"))
    if s.get("mark"):
        f += [("mark_percent", s["mark"][0]), ("mark_frames", s["mark"][1])]
    # A carpet: a planted tile laid every `every` active frames where the user stands.
    if s.get("trail"):
        t = dict(s["trail"]["tile"])
        t.setdefault("type", s.get("type", "neutral"))
        t.setdefault("look", s.get("look"))
        t.setdefault("name", s["name"])
        t.setdefault("f", (0, 1, 0))
        tpath = stage(arche, cat, t, sid + "_tile", folder, False, looks, motions)
        f += [("trail_action", w.ref(tpath)), ("trail_interval", s["trail"]["every"])]
    if "move" in s:
        d, start, frames = s["move"]
        f += [("move_distance", d), ("move_start", start), ("move_frames", frames)]
    for key, field in [("through", "pass_through"), ("stop_contact", "stop_on_contact"), ("stop_range", "stop_in_range")]:
        if s.get(key):
            f.append((field, "true"))
    if gauge and first:
        inv = sf + (af if cat == "ultimate" else 0)
        f += [("invulnerable_from", 0), ("invulnerable_frames", inv)]
    elif "inv" in s:
        f += [("invulnerable_from", s["inv"][0]), ("invulnerable_frames", s["inv"][1])]
    if first:
        for key, field in STATS.items():
            if s.get("req", {}).get(key):
                f.append(("requires_" + field, s["req"][key]))
    nxt = s.get("next")
    if nxt:
        n = dict(nxt)
        n.setdefault("type", s.get("type", "neutral"))
        n.setdefault("look", s.get("look"))
        npath = stage(arche, cat, n, sid + "_" + n.pop("suffix"), folder, False, looks, motions)
        f.append(("next_action", w.ref(npath)))
    write(rel, w.text())
    # Looks and arm motion.
    looks["elements"][sid] = s.get("look", "blunt")
    shape = s.get("shape")
    if "proj" in s:
        # Familiars and orbs fly as a glowing orb unless the spec names a shape.
        shape = fit_shape(shape or "orb", STRIKE if s["proj"].get("speed", 330) == 0 else FLYING)
        looks["projectile_shapes"][sid] = shape
    elif shape and s.get("area"):
        looks["area_shapes"][sid] = fit_shape(shape, AREA)
    elif shape:
        looks["melee_shapes"][sid] = shape
    motions[sid] = s.get("motion", "forward")
    return res_path(rel)


def finish_special_costs(spec, path):
    """Cooldown from the budget (hitting Specials)."""
    action = skill_chart.parse(path)
    sc, _ = skill_chart.score(action, True)
    budget = sum(sc.values())
    text = open(os.path.join(ROOT, path[6:])).read()
    if "mana" not in spec:
        mana = min(40, max(20, int(round((10 + 0.75 * budget) / 5.0)) * 5))
        text = re.sub(r"^cooldown_ticks = \d+$", "cooldown_ticks = %d" % cooldown_ticks_for_mana(mana), text, flags=re.M)
    write(path[6:], text)
    skill_chart._cache.clear()


def update_dict_block(text, name, entries):
    """Replaces or adds `&"key": value` entries in the `name = { ... }` block of a .tres."""
    m = re.search(r"^%s = \{\n(.*?)\n\}" % name, text, flags=re.S | re.M)
    body = m.group(1)
    # An existing key is changed where it stands (a rerun keeps the file's order); a new one is added at the end.
    new = {}
    for key, value in entries.items():
        pattern = r'(&"%s": )[^,\n]+' % re.escape(key)
        if re.search(pattern, body):
            body = re.sub(pattern, lambda mm, v=value: mm.group(1) + v, body)
        else:
            new[key] = value
    body = body.rstrip().rstrip(",")
    body = "\n".join(l for l in body.split("\n") if l.strip())
    add = ",\n".join('&"%s": %s' % (k, v) for k, v in new.items())
    if add:
        body = (body + ",\n" if body.strip() else "") + add
    return text[:m.start(1)] + body + text[m.end(1):]


def update_catalog(paths_by_kind):
    text = open(CATALOG).read()
    for kind, paths in paths_by_kind.items():
        key = CATALOG_KEY[kind]
        m = re.search(r"^%s = Array\[ExtResource\(\"4_action\"\)\]\(\[(.*)\]\)$" % key, text, flags=re.M)
        items = m.group(1)
        for p in paths:
            ext = re.search(r'\[ext_resource type="Resource" path="%s" id="([^"]+)"\]' % re.escape(p), text)
            if ext:
                rid = ext.group(1)
            else:
                rid = "pool_" + os.path.basename(p)[:-5]
                line = '[ext_resource type="Resource" path="%s" id="%s"]' % (p, rid)
                last = list(re.finditer(r"^\[ext_resource[^\n]*\]$", text, flags=re.M))[-1]
                text = text[:last.end()] + "\n" + line + text[last.end():]
            if 'ExtResource("%s")' % rid not in items:
                items += ', ExtResource("%s")' % rid
        m = re.search(r"^%s = Array\[ExtResource\(\"4_action\"\)\]\(\[(.*)\]\)$" % key, text, flags=re.M)
        text = text[:m.start(1)] + items + text[m.end(1):]
    open(CATALOG, "w").write(text)


TYPE_NAMES = {"neutral": "Neutral", "melee": "Melee", "magic": "Magic", "holy": "Holy", "ranged": "Ranged"}
STAT_NAMES = {"str": "Str", "int": "Int", "prec": "Dex", "spirit": "Spirit"}


def write_doc():
    """docs/content/skill-pools.md: every archetype's pool Skills, with numbers and star charts."""
    out = ["# Skill Pools", "",
           "Each archetype's own Skills beyond its preset's (decided 2026-10-18): with the preset's 19 and the 27 Neutral "
           "body Skills, about 4 times the 19 Skills a level 1 to 30 run picks (10 Specials, 6 Supers, 3 Ultimates), so "
           "level-up offers rarely repeat. Generated by `python3 tools/gen_skill_pools.py` from `tools/skill_pools/<archetype>.py`; "
           "every number is **Proposed**.", "",
           "SF / AF / RF is the first part's. Damage is a percent of the weapon's for Melee and Ranged, flat for the rest; "
           "each follow-up's is added after a +, and x n is the hit count. Chart: Dmg Cast Rng Area Hit CC Disp Util "
           "(and Poise on Specials), from `tools/skill_chart.py`.", ""]
    for name in sorted(f[:-3] for f in os.listdir(POOLS) if f.endswith(".py") and not f.startswith("_")):
        out += ["## " + name.capitalize(), ""]
        specs = load_specs(name)
        for cat, title in [("special", "Specials"), ("super", "Supers"), ("ultimate", "Ultimates")]:
            out += ["**%s**" % title, "",
                    "| Skill | Type | Requires | SF / AF / RF | Damage | %sWhat it does | Chart | Budget |" % ("Cooldown | " if cat == "special" else ""),
                    "|---|---|---|---|---|%s---|---|---|" % ("---|" if cat == "special" else "")]
            for s in specs:
                if s["cat"] != cat:
                    continue
                a = skill_chart.parse(res_path("%s/%s.tres" % (FOLDER[cat], s["id"])))
                sc, _ = skill_chart.score(a, cat == "special")
                req = " / ".join("%s %d" % (STAT_NAMES[k], v) for k, v in s["req"].items())
                if s.get("no_hitbox"):
                    dmg = "-"
                else:
                    dmg = ("%d%%" if s.get("type") in ("melee", "ranged") else "%d") % s.get("dmg", 0)
                    if s.get("proj", {}).get("hits", 1) > 1:
                        dmg += " x %d" % s["proj"]["hits"]
                    elif s.get("rehit"):
                        dmg += " x %d" % (s["f"][1] // s["rehit"])
                    n = s
                    while n.get("next"):
                        n = n["next"]
                        dmg += " + %d" % n.get("dmg", 0) + (" x %d" % (n["f"][1] // n["rehit"]) if n.get("rehit") else "")
                mana = "%d s | " % (a.get("cooldown_ticks", 0) // 60) if cat == "special" else ""
                out.append("| %s | %s | %s | %d / %d / %d | %s | %s%s | %s | **%d** |" % (
                    s["name"], TYPE_NAMES[s.get("type", "neutral")], req, *s["f"], dmg, mana, s.get("desc", ""),
                    " ".join(str(v) for v in sc.values()), sum(sc.values())))
            out.append("")
    with open(DOC, "w") as f:
        f.write("\n".join(out))


def prune(old, new):
    """Takes Skills dropped from a spec out of the catalog, rig and effects, and deletes their files."""
    keep = {p for kinds in new.values() for ps in kinds.values() for p in ps}
    gone = {p for kinds in old.values() for ps in kinds.values() for p in ps} - keep
    if not gone:
        return
    text = open(CATALOG).read()
    for p in gone:
        m = re.search(r'\[ext_resource type="Resource" path="%s" id="([^"]+)"\]\n' % re.escape(p), text)
        if m:
            text = text[:m.start()] + text[m.end():]
            text = text.replace(', ExtResource("%s")' % m.group(1), "")
    open(CATALOG, "w").write(text)
    # Entries of a dropped Skill go, but never those of a hand-made Skill, weapon or buff that shares
    # its id or prefix ("deadeye" in data/supers when the pool's data/specials/deadeye is dropped).
    gone_dirs = {os.path.dirname(p[6:]) for p in gone}
    others = set()
    for d in glob.glob(os.path.join(ROOT, "data", "**", "*.tres"), recursive=True):
        rel = os.path.relpath(d, ROOT)
        if not any(rel.startswith(g + "/") and os.path.basename(rel).startswith(os.path.basename(p)[:-5])
                   for g in gone_dirs for p in gone if os.path.dirname(p[6:]) == g):
            others.add(os.path.basename(d)[:-5])
    for path in (EFFECTS, RIG):
        text = open(path).read()
        for p in gone:
            sid = os.path.basename(p)[:-5]
            text = re.sub(r'&"(%s(?:_[a-z_]+)?)": [^,\n]+(, |,\n|\n)' % re.escape(sid),
                          lambda m: m.group(0) if m.group(1) in others else "", text)
        open(path, "w").write(text)
    # A kept Skill's id can start with a dropped one's ("worldbreaker_swing" and "worldbreaker"): never
    # delete a kept Skill's files.
    kept = {os.path.basename(p)[:-5] for p in keep}
    for p in gone:
        sid = os.path.basename(p)[:-5]
        d = os.path.dirname(os.path.join(ROOT, p[6:]))
        for f in os.listdir(d):
            stem = f[:-5]
            if any(stem == k or stem.startswith(k + "_") for k in kept):
                continue
            if f == sid + ".tres" or (f.startswith(sid + "_") and f.endswith(".tres")):
                os.remove(os.path.join(d, f))
    print("Removed %d dropped Skills." % len(gone))


def main(argv):
    names = argv or sorted(f[:-3] for f in os.listdir(POOLS) if f.endswith(".py") and not f.startswith("_"))
    looks = {k: {} for k in ["elements", "projectile_shapes", "area_shapes", "melee_shapes", "buff_types"]}
    motions = {}
    paths = {"special": [], "super": [], "ultimate": []}
    manifest = json.load(open(MANIFEST)) if os.path.exists(MANIFEST) else {}
    old_manifest = json.loads(json.dumps(manifest))
    for name in names:
        manifest[name] = {"special": [], "super": [], "ultimate": []}
        for spec in load_specs(name):
            cat = spec["cat"]
            path = stage(name, cat, spec, spec["id"], FOLDER[cat], True, looks, motions)
            if cat == "special" and not spec.get("no_hitbox"):
                finish_special_costs(spec, path)
            paths[cat].append(path)
            manifest[name][cat].append(path)
    update_catalog(paths)
    prune(old_manifest, manifest)
    with open(MANIFEST, "w") as f:
        json.dump(dict(sorted(manifest.items())), f, indent=1)
        f.write("\n")
    text = open(EFFECTS).read()
    for block, entries in looks.items():
        text = update_dict_block(text, block, {k: '&"%s"' % v for k, v in entries.items()})
    open(EFFECTS, "w").write(text)
    text = open(RIG).read()
    # A Skill that shares its id with a boss move (Hellfire Slam: Malphas) keeps the boss's motion.
    shared = {k for k, v in re.findall(r'&"([^"]+)": "(boss_[a-z_]+)"', text) if k in motions and not motions[k].startswith("boss_")}
    for k in shared:
        motions.pop(k)
    text = update_dict_block(text, "attack_motions", {k: '"%s"' % v for k, v in motions.items()})
    open(RIG, "w").write(text)
    write_doc()
    print("Wrote %d Specials, %d Supers, %d Ultimates." % tuple(len(paths[k]) for k in ["special", "super", "ultimate"]))


if __name__ == "__main__":
    main(sys.argv[1:])
