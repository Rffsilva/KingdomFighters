#!/usr/bin/env python3
"""Writes each weapon family's extra Combo enders and Uniques (weapon
customization, docs/design/weapon-customization.md, decided 2026-11-03).

Every main hand family has 3 enders (the Combo's third hit: its heavy move and
2 more) and 3 Uniques (its Unique and 2 more). They are equally strong with
different purposes; a character equips one of each at the Weapon Master, and
the extras unlock through weapon mastery. With nothing picked the weapon plays
as before (zero configuration).

Each new move is written from the family's heavy move (the same feel, the same
hitbox: enders keep the weapon's one Combo box, 2026-11-01) with a template's
changes, into data/weapons/<family dir>/<id>.tres. The family's move set
(`WeaponMoveSet`) is written to data/weapon_moves/<family>.tres, and the moves
are hooked into the animation rig and the effect looks. Every number is
Proposed.

    python3 tools/gen_weapon_moves.py [family ...]
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
WEAPONS = ROOT / "data" / "weapons"
MOVES = ROOT / "data" / "weapon_moves"
RIG = ROOT / "art" / "human" / "rig.tres"
EFFECTS = ROOT / "art" / "style" / "effects.tres"


def x(percent):
    return lambda v: max(1, v * percent // 100)


def add(n):
    return lambda v: max(0, v + n)


# --- Templates ---------------------------------------------------------------
# A template is (purpose, overrides on the heavy move). `projectile` names a
# projectile kind (see PROJECTILE_OF), `hit_status` a status file.

# Enders keep the Combo's one box (reach, half width and cone): they differ by
# timing, damage, hitstun, step-in, push, a status or a projectile.
ENDERS = {
    "breaker": ("single target: a slower, harder last hit",
                dict(startup=add(4), recovery=add(2), damage_percent=x(125), hitstun=add(4), push_distance=x(150))),
    "rush": ("mobility: the last hit carries you forward",
             dict(move_distance=add(70), damage_percent=x(90), push_distance=x(120))),
    "shot": ("reach: the last hit also looses a shot",
             dict(projectile="type", damage_percent=x(85), cone_percent="combo")),
    "smite": ("damage over time: the last hit sets the target burning",
              dict(hit_status="burning", damage_percent=x(85))),
}

# Uniques may change their shape (Uniques have their own boxes).
UNIQUE_TEMPLATES = {
    "impale": ("single target: one long, hard hit",
               dict(startup=add(4), damage_percent=x(120), hitstun=add(6), reach=add(30), half_width=16,
                    stamina_cost=add(4))),
    "lunge": ("mobility: a dash across the floor into the hit",
              dict(move_distance=160, move_start=0, move_frames=12, stop_in_range="true", damage_percent=x(90),
                   startup=add(2))),
    "cleave": ("crowd: a wide swing in front",
               dict(cone_percent=100, half_width=add(20), reach=add(10), damage_percent=x(85))),
    "nova": ("crowd: a burst all around you",
             dict(area_radius=96, damage_percent=x(85), startup=add(4), hitstun=add(6))),
    "hook": ("control: pulls the target to you",
             dict(push_distance=-40, damage_percent=x(85), hitstun=add(8), reach=add(40))),
    "volley": ("reach: a fast throw or shot",
               dict(projectile="own", reach=180, damage_percent=x(85), startup=add(-2))),
    "bolt": ("reach: a slow, heavy shot",
             dict(projectile="own", reach=180, damage_percent=x(120), startup=add(6), stamina_cost=add(4))),
    "repel": ("space: knocks the target far away",
              dict(push_distance=x(250), damage_percent=x(85), hitstun=add(4))),
}

# Projectiles by kind: the family's own (its Unique's, when it has one) or one
# of its type's.
TYPE_PROJECTILE = {
    "ranged": "res://data/weapons/kestrel_knives/spinning_knife.tres",
    "magic": "res://data/weapons/wand/wand_blast_projectile.tres",
    "holy": "res://data/weapons/last_rite_sceptre/holy_orb_projectile.tres",
}
# The Unique whose look a projectile is drawn with.
PROJECTILE_LOOK = {
    "res://data/weapons/kestrel_knives/spinning_knife.tres": "kestrel_knives_unique",
    "res://data/weapons/wand/wand_blast_projectile.tres": "wand_unique",
    "res://data/weapons/last_rite_sceptre/holy_orb_projectile.tres": "last_rite_sceptre_unique",
    "res://data/weapons/bloodsand_axe/axe_throw_projectile.tres": "bloodsand_axe_unique",
    "res://data/weapons/colosseum_halberd/halberd_hurl_projectile.tres": "colosseum_halberd_unique",
    "res://data/weapons/dawnfist_wraps/dawn_wave_projectile.tres": "dawnfist_wraps_unique",
    "res://data/weapons/hunting_bow/power_arrow.tres": "galewing_recurve_unique",
    "res://data/weapons/litany_scroll/illuminated_ray_projectile.tres": "litany_scroll_unique",
    "res://data/weapons/staff/arcane_bolt_projectile.tres": "staff_unique",
    "res://data/weapons/windreaper/leaping_reap_gust.tres": "windreaper_unique",
}

# --- The families ------------------------------------------------------------
# family: (type of its type ender, [(ender template, name)] x2,
#          [(unique template, name, extra overrides)] x2)
# The type ender: Melee "rush", Ranged and Magic "shot", Holy "smite".
FAMILIES = {
    "war_hammer": ([("breaker", "Skull Crack"), ("rush", "Hammer Drive")],
                   [("impale", "Skull Splitter", {}), ("lunge", "Hammer Rush", {})]),
    "greatmaul": ([("breaker", "Anvil Drop"), ("rush", "Mountain Step")],
                  [("cleave", "Titan Sweep", {}), ("nova", "Ground Breaker", {})]),
    "bloodsand_axe": ([("breaker", "Headsman's Chop"), ("shot", "Hatchet Toss")],
                      [("hook", "Gut Hook", {}), ("lunge", "Arena Charge", {})]),
    "colosseum_halberd": ([("breaker", "Pike Breaker"), ("shot", "Spear Cast")],
                          [("nova", "Whirling Halberd", {}), ("hook", "Halberd Hook", {})]),
    "elderthorn_spear": ([("breaker", "Heartpiercer"), ("rush", "Thorn Charge")],
                         [("nova", "Thorn Burst", {}), ("volley", "Javelin", {"projectile": "type:ranged"})]),
    "dawnbreaker": ([("breaker", "Sunfall"), ("smite", "Searing Dawn")],
                    [("nova", "Sunwheel", {}), ("lunge", "Radiant Rush", {})]),
    "censer_flail": ([("breaker", "Censer Crush"), ("smite", "Burning Incense")],
                     [("impale", "Censer Smite", {}), ("hook", "Chain Hook", {})]),
    "thornroot_cudgel": ([("breaker", "Rootbreaker"), ("rush", "Bramble Charge")],
                         [("nova", "Bramble Ring", {"hit_status": "slowed"}), ("lunge", "Root Rush", {})]),
    "penitent_lash": ([("breaker", "Penance Crack"), ("smite", "Searing Lash")],
                      [("hook", "Lash Pull", {}), ("impale", "Judgment Crack", {})]),
    "dawnfist_wraps": ([("breaker", "Rising Palm"), ("shot", "Ki Wave")],
                       [("impale", "Sun Palm", {}), ("lunge", "Dawn Step", {})]),
    "rimeblood_kris": ([("breaker", "Rime Breaker"), ("shot", "Ice Shard")],
                       [("volley", "Frost Fan", {"projectile": "type:ranged"}),
                        ("lunge", "Shadow Lunge", {"recovery": add(-6), "damage_percent": x(115)})]),
    "gloamfrost_spellblade": ([("breaker", "Gloam Cut"), ("shot", "Frost Bolt")],
                              [("nova", "Frost Nova", {"hit_status": "slowed"}), ("lunge", "Blink Slash", {})]),
    "windreaper": ([("breaker", "Reaper's Toll"), ("shot", "Wind Blade")],
                   [("volley", "Gale Blade", {}), ("hook", "Reaper's Hook", {})]),
    "kestrel_knives": ([("breaker", "Heartseeker"), ("shot", "Parting Knife")],
                       [("cleave", "Knife Dance", {}), ("lunge", "Shadow Step", {})]),
    "galewing_recurve": ([("breaker", "Stave Strike"), ("shot", "Snap Shot")],
                         [("volley", "Rapid Shot", {"startup": add(-8), "damage_percent": x(75)}),
                          ("repel", "Kick Away", {})]),
    "staff": ([("breaker", "Staff Breaker"), ("shot", "Arcane Spark")],
              [("bolt", "Arcane Lance", {}), ("hook", "Gravity Well", {})]),
    "wand": ([("breaker", "Hex Strike"), ("shot", "Spark Flick")],
             [("nova", "Arc Nova", {}), ("bolt", "Hex Bolt", {})]),
    "last_rite_sceptre": ([("breaker", "Last Rite"), ("smite", "Sanctify")],
                          [("volley", "Judgment Bolt", {}), ("impale", "Consecrate", {"hit_status": "burning"})]),
    "litany_scroll": ([("breaker", "Closing Verse"), ("shot", "Spoken Ray")],
                      [("volley", "Verse of Binding", {"hit_status": "slowed"}), ("impale", "Holy Word", {})]),
    "codex_of_ages": ([("breaker", "Tome Breaker"), ("shot", "Page Bolt")],
                      [("volley", "Page Storm", {"projectile": "type:magic"}), ("hook", "Codex Pull", {})]),
}

sys.path.insert(0, str(ROOT / "tools"))
from gen_uniques import UNIQUES as _OLD_UNIQUES  # noqa: E402

# What each family's own Unique is for (tools/gen_uniques.py).
DEFAULT_UNIQUE_PURPOSE = {f: u[1] for f, u in _OLD_UNIQUES.items()}

# The job word that leads each family's own Unique's purpose, like the
# templates' ("crowd: ..."): the Weapon Master draws and names the job from it
# (MoveDiagram.job_of; 2026-11-12, polish round 7).
DEFAULT_UNIQUE_JOB = {
    "bloodsand_axe": "crowd", "censer_flail": "crowd", "codex_of_ages": "crowd",
    "colosseum_halberd": "reach", "dawnbreaker": "reach", "dawnfist_wraps": "single target",
    "elderthorn_spear": "mobility", "galewing_recurve": "reach", "gloamfrost_spellblade": "reach",
    "greatmaul": "control", "kestrel_knives": "reach", "last_rite_sceptre": "crowd",
    "litany_scroll": "damage over time", "penitent_lash": "damage over time", "rimeblood_kris": "control",
    "staff": "crowd", "thornroot_cudgel": "control", "wand": "reach", "war_hammer": "crowd",
    "windreaper": "crowd",
}


def default_unique_purpose(family):
    text = DEFAULT_UNIQUE_PURPOSE.get(family, "the weapon's own Unique")
    job = DEFAULT_UNIQUE_JOB.get(family, "balanced")
    return "%s: %s" % (job, text)

_cone = re.search(r"normal_cone_percent = (\d+)", (ROOT / "data" / "sim_config.tres").read_text())
# The Combo's cone (SimConfig.normal_cone_percent).
COMBO_CONE = int(_cone.group(1)) if _cone else 40

# The area look of a nova Unique.
NOVA_LOOK = "nova"


def parse(text):
    head, body = text.split("[resource]\n", 1)
    fields = {}
    for line in body.strip().split("\n"):
        k, v = line.split(" = ", 1)
        fields[k] = v
    return head, fields


def weapon_file(family):
    return (WEAPONS / family / (family + ".tres")).read_text()


def move_of(family, slot):
    """The path (from the project root) of the family's `slot` move, read
    from its main weapon file."""
    text = weapon_file(family)
    rid = re.search(r'%s = ExtResource\("([^"]+)"\)' % slot, text).group(1)
    return re.search(r'path="res://([^"]+)" id="%s"' % re.escape(rid), text).group(1)


def types_of(family):
    text = weapon_file(family).split("[resource]")[-1]
    return [t for t in ("melee", "ranged", "magic", "holy") if re.search(r"\n%s = true" % t, text)]


def own_projectile(family):
    """The projectile of the family's Unique, or its type's."""
    text = (ROOT / move_of(family, "unique")).read_text()
    m = re.search(r'path="(res://[^"]+)" id="2_projectile"', text)
    if m and m.group(1) in PROJECTILE_LOOK:
        return m.group(1)
    return type_projectile(family)


def type_projectile(family, kind=None):
    if kind:
        return TYPE_PROJECTILE[kind]
    for t in types_of(family):
        if t in TYPE_PROJECTILE:
            return TYPE_PROJECTILE[t]
    return TYPE_PROJECTILE["ranged"]


def field_id(fields):
    return fields["id"].split('"')[1]


def build(family, source, move_id, name, purpose, over):
    """Writes one move from `source` (a path from the root) and returns
    (path from the root, the projectile used or None)."""
    head, f = parse((ROOT / source).read_text())
    head = "\n".join(l for l in head.split("\n") if 'id="2_projectile"' not in l and 'id="9_status"' not in l
                     and 'id="8_next"' not in l)
    for k in ["projectile", "hit_status", "next_action"]:
        f.pop(k, None)
    f["id"] = '&"%s"' % move_id
    f["display_name"] = '"%s"' % name
    used = None
    for k, v in over.items():
        if k == "projectile":
            if v == "own":
                used = own_projectile(family)
            elif v == "type":
                used = type_projectile(family)
            else:
                used = type_projectile(family, v.split(":")[1])
            head = head.rstrip("\n") + '\n[ext_resource type="Resource" path="%s" id="2_projectile"]\n' % used
            f["projectile"] = 'ExtResource("2_projectile")'
            continue
        if k == "hit_status":
            head = head.rstrip("\n") + '\n[ext_resource type="Resource" path="res://data/statuses/%s.tres" id="9_status"]\n' % v
            f["hit_status"] = 'ExtResource("9_status")'
            continue
        if v == "combo":
            # A Combo hit with a projectile keeps the chain's cone (the sim
            # gives a projectile attack none by default).
            f[k] = str(COMBO_CONE)
            continue
        if callable(v):
            f[k] = str(v(int(f.get(k, "0"))))
        else:
            f[k] = str(v)
    if int(f.get("move_distance", "0")) > 0 and "move_frames" not in over:
        f["move_frames"] = f.get("startup", "8")
        f["move_start"] = "0"
        f["stop_in_range"] = "true"
    head = head.rstrip("\n") + "\n\n"
    path = str((ROOT / source).parent.relative_to(ROOT) / (move_id + ".tres"))
    (ROOT / path).write_text(head + "[resource]\n" + "\n".join("%s = %s" % kv for kv in f.items()) + "\n")
    return path, used, f


def family_moves(family):
    """Writes the family's new moves and its move set; returns the hooks
    [(new id, source id, projectile, is_nova)]."""
    enders, uniques = FAMILIES[family]
    heavy = move_of(family, "heavy_attack")
    medium = move_of(family, "medium_attack")
    unique = move_of(family, "unique")
    medium_hitstun = int(parse((ROOT / medium).read_text())[1]["hitstun"])
    heavy_id = field_id(parse((ROOT / heavy).read_text())[1])
    unique_id = field_id(parse((ROOT / unique).read_text())[1])
    hooks = []
    ender_paths, ender_purposes = [heavy], ["balanced: the weapon's own last hit"]
    for template, name in enders:
        purpose, over = ENDERS[template]
        over = dict(over)
        move_id = "%s_ender_%s" % (family, template)
        path, used, f = build(family, heavy, move_id, name, purpose, over)
        # The chain stays a true combo: the medium's hitstun covers the ender's startup + 2.
        if int(f["startup"]) > medium_hitstun - 2:
            over["startup"] = medium_hitstun - 2
            path, used, f = build(family, heavy, move_id, name, purpose, over)
        ender_paths.append(path)
        ender_purposes.append(purpose)
        hooks.append((move_id, heavy_id, used, False, False))
    unique_paths, unique_purposes = [unique], [default_unique_purpose(family)]
    for template, name, extra in uniques:
        purpose, over = UNIQUE_TEMPLATES[template]
        over = dict(over)
        over.update(extra)
        # A Unique has no cone unless its template asks for one, and no area
        # unless it is a nova (it is written from the heavy, a Combo hit).
        over.setdefault("cone_percent", -1)
        over.setdefault("area_radius", 0)
        move_id = "%s_unique_%s" % (family, template)
        path, used, f = build(family, heavy, move_id, name, purpose, over)
        unique_paths.append(path)
        unique_purposes.append(purpose)
        hooks.append((move_id, unique_id, used, template == "nova", True))
    write_set(family, ender_paths, ender_purposes, unique_paths, unique_purposes)
    return hooks


def write_set(family, enders, ender_purposes, uniques, unique_purposes):
    MOVES.mkdir(exist_ok=True)
    lines = ['[gd_resource type="Resource" script_class="WeaponMoveSet" format=3]', "",
             '[ext_resource type="Script" path="res://scripts/sim/weapon_move_set.gd" id="1_script"]']
    ids = []
    for k, p in enumerate(enders + uniques):
        rid = "%d_move" % (k + 2)
        ids.append(rid)
        lines.append('[ext_resource type="Resource" path="res://%s" id="%s"]' % (p, rid))
    name = re.search(r'display_name = "([^"]+)"', weapon_file(family)).group(1)
    lines += ["", "[resource]", 'script = ExtResource("1_script")', 'family = &"%s"' % family,
              'display_name = "%s"' % name,
              "enders = Array[Resource]([%s])" % ", ".join('ExtResource("%s")' % r for r in ids[:3]),
              "uniques = Array[Resource]([%s])" % ", ".join('ExtResource("%s")' % r for r in ids[3:]),
              "ender_purposes = PackedStringArray(%s)" % ", ".join('"%s"' % p for p in ender_purposes),
              "unique_purposes = PackedStringArray(%s)" % ", ".join('"%s"' % p for p in unique_purposes)]
    (MOVES / (family + ".tres")).write_text("\n".join(lines) + "\n")


def hook_rig(hooks):
    """A new ender plays its heavy's motion, a new Unique its Unique's."""
    text = RIG.read_text()
    for move_id, source_id, _used, _nova, _is_unique in hooks:
        key = '&"%s":' % move_id
        if key in text:
            continue
        m = re.search(r'(&"%s": "([^"]+)",\n)' % re.escape(source_id), text)
        if not m:
            print("no motion for", source_id, file=sys.stderr)
            continue
        text = text.replace(m.group(1), m.group(1) + '%s "%s",\n' % (key, m.group(2)), 1)
    RIG.write_text(text)


def _section(text, name):
    start = text.index(name + " = {")
    end = text.index("\n}", start)
    return start, end


def _set_entry(text, section, key, value):
    """Puts `key: value` in the dict `section` of effects.tres, replacing an
    entry already there."""
    start, end = _section(text, section)
    body = text[start:end]
    entry = '&"%s": %s' % (key, value)
    pat = re.compile(r'&"%s": &"[^"]+"' % re.escape(key))
    if pat.search(body):
        body = pat.sub(entry, body, count=1)
    else:
        body = body.replace(section + " = {\n", section + " = {\n" + entry + ",\n", 1)
    return text[:start] + body + text[end:]


def _get_entry(text, section, key):
    start, end = _section(text, section)
    m = re.search(r'&"%s": (&"[^"]+")' % re.escape(key), text[start:end])
    return m.group(1) if m else None


def hook_effects(hooks):
    """A new move looks like its source (element, melee shape); a shot looks
    like the projectile's own Unique; a nova draws its area."""
    text = EFFECTS.read_text()
    for move_id, source_id, used, nova, _is_unique in hooks:
        for section in ["elements", "melee_shapes"]:
            v = _get_entry(text, section, source_id)
            if v:
                text = _set_entry(text, section, move_id, v)
        if used:
            look = PROJECTILE_LOOK.get(used)
            if look:
                for section in ["elements", "projectile_shapes"]:
                    v = _get_entry(text, section, look)
                    if v:
                        text = _set_entry(text, section, move_id, v)
        if nova:
            text = _set_entry(text, "area_shapes", move_id, '&"%s"' % NOVA_LOOK)
    EFFECTS.write_text(text)


def main():
    only = sys.argv[1:] or list(FAMILIES)
    hooks = []
    for family in only:
        hooks += family_moves(family)
        print(family, "written")
    write_index()
    hook_rig(hooks)
    hook_effects(hooks)


def write_index():
    """data/weapon_moves/index.tres: every family's move set, for the game to
    find them (an exported build can't list a folder)."""
    sets = sorted(p.stem for p in MOVES.glob("*.tres") if p.stem != "index")
    lines = ['[gd_resource type="Resource" script_class="WeaponMoveIndex" format=3]', "",
             '[ext_resource type="Script" path="res://scripts/sim/weapon_move_index.gd" id="1_script"]']
    for k, s in enumerate(sets):
        lines.append('[ext_resource type="Resource" path="res://data/weapon_moves/%s.tres" id="%d_set"]' % (s, k + 2))
    lines += ["", "[resource]", 'script = ExtResource("1_script")',
              "sets = Array[Resource]([%s])" % ", ".join('ExtResource("%d_set")' % (k + 2) for k in range(len(sets)))]
    (MOVES / "index.tres").write_text("\n".join(lines) + "\n")


if __name__ == "__main__":
    main()
