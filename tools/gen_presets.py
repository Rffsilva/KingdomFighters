#!/usr/bin/env python3
"""Writes the 20 level 30 presets (data/presets/<archetype>_<weapon>.tres, one per
main hand weapon family) and lists them in data/training_catalog.tres.

Each preset picks an archetype, a main hand (and an off hand for one-handed ones),
the armor set of the same tier, a stat spread that meets every requirement with
the rest spent on its leftover weights, and Skills its weapons can use (10
Specials, 6 Supers, 3 old Ultimates learned; 2 Specials and the old Ultimate as the
Super equipped). Also rewrites
docs/content/presets.md.  Run: python3 tools/gen_presets.py
"""
import glob
import json
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
os.chdir(ROOT)

STATS = ["strength", "intelligence", "dexterity", "spirit", "carry_weight"]
# The Speed stat went in the trinity rework (2026-11-26): its share of the leftover points goes to Precision
# (`dexterity`) for the Ranged archetypes and to the main stat for the rest.
SPEED_TO = {"ranger": "dexterity", "assassin": "dexterity", "monk": "dexterity", "barbarian": "strength",
            "crusader": "strength", "druid": "strength", "gladiator": "strength", "wizard": "intelligence",
            "scholar": "intelligence", "cleric": "spirit"}
POINTS = 180
CLS = {"melee": 1, "magic": 2, "holy": 3, "ranged": 4}

ARMOR_SETS = {  # archetype: sets for tiers 1 to 4
    "barbarian": ["tribesman", "warlord", "bloodbear", "jotun_king"],
    "wizard": ["apprentice", "arcane", "archmage", "starweaver"],
    "ranger": ["poacher", "duelist", "falconer", "stormfeather"],
    "cleric": ["acolyte", "dawn_vestments", "hierophant", "sun_pontiff"],
    "gladiator": ["pit_fighter", "gladiator", "myrmidon", "imperator"],
    "crusader": ["squire", "templar", "lionheart", "seraph"],
    "druid": ["grove_tender", "barkhide", "thornwarden", "worldroot"],
    "assassin": ["cutpurse", "shadowweave", "frostfang", "gloam_wraith"],
    "scholar": ["scribe", "runescribe", "loremaster", "archivist"],
    "monk": ["novice", "pilgrim", "iron_lotus", "ascended"],
}
TYPE_STATS = [[], ["strength"], ["intelligence"], ["dexterity"], ["spirit"],
    ["strength", "dexterity"], ["strength", "spirit"], ["strength", "intelligence"],
    ["intelligence", "dexterity"], ["intelligence", "spirit"], ["dexterity", "spirit"]]
SLOTS = ["helm", "gloves", "chest", "pants"]

# (archetype, main hand family, off hand family, tier, leftover weights, title, description)
PRESETS = [
    ("barbarian", "war_hammer", "round_shield", 4, {"strength": 7, "speed": 1, "carry_weight": 2},
     "Barbarian Hammer", "Jotun hammer and bulwark: stands in the front and hits like a landslide."),
    ("wizard", "wand", "catalyst", 4, {"intelligence": 8, "speed": 2},
     "Wizard Wand", "Starweaver wand and catalyst: quick spells behind a Barrier."),
    ("ranger", "kestrel_knives", "wasp_buckler", 4, {"dexterity": 6, "speed": 4},
     "Ranger Knives", "Throwing knives and a buckler: skirmishes on the move."),
    ("cleric", "penitent_lash", "sunward_seal", 4, {"spirit": 8, "speed": 2},
     "Cleric Lash", "A sunlash and a seal: holy blows, big heals and a deep Health pool."),
    ("gladiator", "colosseum_halberd", None, 3, {"strength": 4, "dexterity": 4, "carry_weight": 2},
     "Gladiator Halberd", "An arena halberd: long reach and Delayed damage."),
    ("crusader", "dawnbreaker", None, 3, {"strength": 4, "spirit": 4, "carry_weight": 2},
     "Crusader Morning Star", "A holy morning star in templar mail."),
    ("druid", "elderthorn_spear", None, 3, {"strength": 4, "intelligence": 4, "speed": 2},
     "Druid Spear", "A living spear: wild magic in bark armor."),
    ("assassin", "gloamfrost_spellblade", None, 3, {"intelligence": 4, "dexterity": 4, "speed": 2},
     "Assassin Spellblade", "A frost spellblade: shadow strikes and a Barrier."),
    ("scholar", "codex_of_ages", None, 3, {"intelligence": 4, "spirit": 4, "speed": 2},
     "Scholar Codex", "A great tome: spells, heals and Health."),
    ("monk", "windreaper", None, 3, {"dexterity": 4, "spirit": 4, "speed": 2},
     "Monk Scythe", "A wind scythe: a fast mover with Delayed damage."),
    ("barbarian", "greatmaul", None, 3, {"strength": 8, "carry_weight": 2},
     "Barbarian Maul", "A two-handed maul: slow, heavy and plated."),
    ("wizard", "staff", None, 3, {"intelligence": 8, "speed": 2},
     "Wizard Staff", "A great staff: long range spells and a Barrier."),
    ("ranger", "galewing_recurve", None, 3, {"dexterity": 6, "speed": 4},
     "Ranger Bow", "A recurve bow: shoots from afar and slips away."),
    ("cleric", "last_rite_sceptre", None, 3, {"spirit": 8, "speed": 2},
     "Cleric Sceptre", "A sun sceptre: areas of light and healing."),
    ("gladiator", "bloodsand_axe", "wasp_buckler", 4, {"strength": 3, "dexterity": 4, "speed": 3},
     "Gladiator Axe", "A bloodsand axe and a buckler: a quick brawler."),
    ("crusader", "censer_flail", "round_shield", 4, {"strength": 5, "spirit": 3, "carry_weight": 2},
     "Crusader Flail", "A censer flail and a shield: a holy tank."),
    ("druid", "thornroot_cudgel", "catalyst", 4, {"strength": 3, "intelligence": 5, "speed": 2},
     "Druid Cudgel", "A thorn cudgel and a catalyst: close fighting with spells."),
    ("assassin", "rimeblood_kris", "wasp_buckler", 4, {"intelligence": 3, "dexterity": 5, "speed": 2},
     "Assassin Kris", "A rime kris and a buckler: a fast duelist."),
    ("scholar", "litany_scroll", "catalyst", 4, {"intelligence": 5, "spirit": 3, "speed": 2},
     "Scholar Scroll", "A litany scroll and a catalyst: a spell caster."),
    ("monk", "dawnfist_wraps", "sunward_seal", 4, {"dexterity": 4, "spirit": 5, "speed": 1},
     "Monk Wraps", "Dawnfist wraps and a seal: a martial artist with Health."),
    # Dual wield (2026-10-31): a one-handed weapon in the off hand parries and adds 10% of its damage.
    ("assassin", "rimeblood_kris", "rimeblood_kris", 4, {"intelligence": 3, "dexterity": 5, "speed": 2},
     "Assassin Twin Kris", "Two rime kris: parries with the off hand blade and strikes fast."),
]
# Off hand families that are weapons, not blockers: their preset file gets a "_dual" suffix.
DUAL_OFF = {"rimeblood_kris"}
OFF_STAT = {}


def field(t, k, d=None):
    m = re.search(r"^%s = (.*)$" % k, t, re.M)
    return m.group(1) if m else d


def load_weapons():
    out = {}
    for f in glob.glob("data/weapons/*/*.tres"):
        t = open(f).read()
        if 'script_class="WeaponData"' not in t or not field(t, "tier"):
            continue
        fam = field(t, "family")
        fam = fam.split('"')[1] if fam else os.path.basename(f)[:-5]
        sc = {}
        m = re.search(r"\[sub_resource[^\n]*\n(.*?)\n\n\[resource\]", t, re.S)
        if m:
            for k, v in re.findall(r"^(strength|intelligence|dexterity|spirit) = (\d+)", m.group(1), re.M):
                sc[k] = int(v)
        types = [k for k in CLS if field(t, k) == "true"]
        out[(fam, int(field(t, "tier")))] = dict(family=fam, path="res://" + f, req=int(field(t, "requirement", "0")),
            scaling=sc, types=types, two=field(t, "two_handed") == "true", name=field(t, "display_name").strip('"'))
    return out


def required_stats(sc, req):
    if req <= 0 or not sc:
        return []
    top = max(sc.values())
    return [k for k in STATS[:4] if sc.get(k, 0) == top]


def load_armor(archetype, tier):
    d = ARMOR_SETS[archetype][tier - 1]
    pieces = {}
    for f in glob.glob("data/armor/%s/*.tres" % d):
        t = open(f).read()
        slot = SLOTS[int(field(t, "slot", "0"))]
        pieces[slot] = dict(path="res://" + f, req=int(field(t, "requirement", "0")),
            stats=TYPE_STATS[int(field(t, "armor_type", "0"))], name=field(t, "display_name").strip('"'))
    assert len(pieces) == 4, d
    return pieces


def skill_info(path):
    t = open(path[6:]).read()
    g = lambda k, d="0": field(t, k, d)
    cc = "hit_status" in t
    for nxt in re.findall(r'next_action = ExtResource\("([^"]+)"\)', t):
        m = re.search(r'path="([^"]+)" id="%s"' % re.escape(nxt), t)
        if m and "hit_status" in open(m.group(1)[6:]).read():
            cc = True
    return dict(path=path, cls=int(g("required_class")),
        req={"strength": int(g("requires_strength")), "intelligence": int(g("requires_intelligence")),
             "dexterity": int(g("requires_dexterity")), "spirit": int(g("requires_spirit"))}, cc=cc, name=g("display_name").strip('"'))


# Skills the preset harness (tests/test_combat_sim.gd) can't hit with at its distances.
SKIP = {
        "res://data/specials/thunderbolt.tres", "res://data/supers/sentence_of_the_sands.tres",
        "res://data/specials/hoarfrost_spire.tres"}
# The first rebuilt presets keep the kit of the archetype preset they replace (2026-10-28):
# kits/<archetype>.json holds its equipped and learned Skills.
KITS = json.load(open("tools/data/preset_kits.json"))


def main():
    weapons = load_weapons()
    pools = json.load(open("data/skill_pools.json"))
    purposes = json.load(open("data/skill_purposes.json"))["skills"]
    info_cache = {}
    info = lambda p: info_cache.setdefault(p, skill_info(p))
    docs = []
    files = []
    for n, (arch, fam, off, tier, leftover, title, desc) in enumerate(PRESETS):
        leftover = dict(leftover)
        if "speed" in leftover:
            leftover[SPEED_TO[arch]] = leftover.get(SPEED_TO[arch], 0) + leftover.pop("speed")
        main_w = weapons[(fam, tier)]
        off_w = weapons[(off, tier)] if off else None
        armor = load_armor(arch, tier)
        need = {k: 0 for k in STATS}
        for k in required_stats(main_w["scaling"], main_w["req"]):
            need[k] = max(need[k], main_w["req"])
        if off_w:
            for k in required_stats(off_w["scaling"], off_w["req"]):
                need[k] = max(need[k], off_w["req"])
        for p in armor.values():
            for k in p["stats"]:
                need[k] = max(need[k], p["req"])
        kit = KITS.get(arch) if fam == KITS.get(arch, {}).get("family") else None
        if kit:
            for p in kit["learned_specials"] + kit["learned_supers"] + kit["learned_ultimates"]:
                for k, v in info(p)["req"].items():
                    need[k] = max(need[k], v)
        spare = POINTS - sum(need.values())
        assert spare >= 0, title
        total_w = sum(leftover.values())
        given = 0
        for k, w in leftover.items():
            add = spare * w // total_w
            need[k] += add
            given += add
        top = max(leftover, key=leftover.get)
        need[top] += spare - given
        assert sum(need.values()) == POINTS
        hands = [main_w] + ([off_w] if off_w else [])
        types = {CLS[t] for w in hands for t in w["types"]}
        # Skills: usable by the weapons, requirements met, crowd control first, a
        # rotating start so presets of one archetype differ.
        learned = {}
        for kind, count in (("special", 10), ("super", 6), ("ultimate", 3)):
            cands = []
            keep = [info(p) for p in kit["learned_" + kind + "s"]] if kit else []
            legacy = KITS[arch]["learned_" + kind + "s"]
            for p in pools[arch][kind] + [x for x in legacy if x not in pools[arch][kind]]:
                if p in SKIP or any(p == k["path"] for k in keep):
                    continue
                i = info(p)
                if i["cls"] and i["cls"] not in types:
                    continue
                if any(need[k] < v for k, v in i["req"].items()):
                    continue
                if not any(i["req"].values()):
                    continue
                cands.append(i)
            if len(keep) + len(cands) < count:
                raise SystemExit("%s: only %d %ss" % (title, len(keep) + len(cands), kind))
            cands = keep + sorted(cands, key=lambda i: (not i["cc"], (hash_str(i["path"]) + n) % 97))
            # keep a spread of purposes: at most 2 of one purpose before the rest
            chosen, seen = list(keep), {}
            for i in cands[len(keep):]:
                if len(chosen) >= count:
                    break
                pu = purposes.get(i["path"], "poke")
                if seen.get(pu, 0) >= 2 and len(cands) - len(chosen) > count - len(chosen) + 3:
                    continue
                seen[pu] = seen.get(pu, 0) + 1
                chosen.append(i)
                if len(chosen) == count:
                    break
            if len(chosen) < count:
                chosen += [i for i in cands if i not in chosen][:count - len(chosen)]
            learned[kind] = chosen
        primary = main_w["types"][0]
        if kit:
            sp, su, ul = [info(p) for p in kit["specials"]], [info(p) for p in kit["supers"]], [info(kit["ultimate"])]
        else:
            sp = pick_equipped(learned["special"], purposes, primary, 2)
            su = pick_equipped(learned["super"], purposes, primary, 1)
            ul = pick_equipped(learned["ultimate"], purposes, primary, 1)
        files.append((arch, fam, title, tier, main_w, off_w, armor, need, learned, sp, su, ul, desc))
    for f in files:
        write_preset(*f)
    write_catalog([os.path.basename(preset_path(f[0], f[1], f[5] and f[5]["family"])) for f in files])
    write_doc(files)


def hash_str(s):
    h = 0
    for c in s:
        h = (h * 31 + ord(c)) % 100003
    return h


def pick_equipped(learned, purposes, primary, count):
    """Weapon-matching Skills of different purposes first."""
    pc = CLS[primary]
    order = sorted(range(len(learned)), key=lambda k: (learned[k]["cls"] != pc and learned[k]["cls"] != 0, k))
    out, used = [], set()
    for k in order:
        pu = purposes.get(learned[k]["path"], "poke")
        if pu in used and len(order) > count:
            continue
        used.add(pu)
        out.append(learned[k])
        if len(out) == count:
            return out
    return out + [learned[k] for k in order if learned[k] not in out][:count - len(out)]


# The Combo ender and Unique each family's preset plays (index 0 is the family's own; weapon-customization.md).
PICKS = {'bloodsand_axe': (1, 1), 'censer_flail': (2, 0), 'codex_of_ages': (1, 0), 'colosseum_halberd': (2, 0), 'dawnbreaker': (2, 2), 'dawnfist_wraps': (0, 1), 'elderthorn_spear': (2, 0), 'galewing_recurve': (2, 2), 'gloamfrost_spellblade': (1, 2), 'greatmaul': (2, 1), 'kestrel_knives': (2, 0), 'last_rite_sceptre': (2, 0), 'litany_scroll': (2, 2), 'penitent_lash': (2, 0), 'rimeblood_kris': (1, 0), 'staff': (2, 1), 'thornroot_cudgel': (2, 0), 'wand': (2, 2), 'war_hammer': (1, 1), 'windreaper': (2, 1)}


def preset_path(arch, fam, off=None):
    return "data/presets/%s_%s%s.tres" % (arch, fam, "_dual" if off in DUAL_OFF else "")


def write_preset(arch, fam, title, tier, main_w, off_w, armor, need, learned, sp, su, ul, desc):
    ids = {}
    lines = []

    def ext(path, kind="Resource"):
        if path not in ids:
            ids[path] = "r%d" % (len(ids) + 3)
            lines.append('[ext_resource type="%s" path="%s" id="%s"]' % (kind, path, ids[path]))
        return 'ExtResource("%s")' % ids[path]

    body = ["[resource]", 'script = ExtResource("1_script")', 'display_name = "%s"' % title,
        "max_health = 200", "max_stamina = 150", "health_regen = true", "max_mana = 100",
        "move_speed = 260", "body_radius = 24", "level = 30"]
    for k in STATS:
        if need[k]:
            body.append("%s = %d" % (k, need[k]))
    body.append("weapon = " + ext(main_w["path"]))
    picks = PICKS.get(fam, (0, 0))
    if picks != (0, 0):
        body.append("ender_pick = %d" % picks[0])
        body.append("unique_pick = %d" % picks[1])
    if off_w:
        body.append("off_hand = " + ext(off_w["path"]))
    for s in SLOTS:
        body.append("%s = %s" % (s, ext(armor[s]["path"])))
    arr = lambda xs: "Array[ExtResource(\"2_action\")]([%s])" % ", ".join(ext(i["path"]) for i in xs)
    body.append("specials = " + arr(sp))
    # The Ultimate slot was retired (docs/design/skill-rework.md): the preset
    # carries its old Ultimate as its Super, and its learned Ultimates are
    # learned Supers.
    body.append("supers = " + arr(ul))
    body.append("learned_specials = " + arr(learned["special"]))
    body.append("learned_supers = " + arr(learned["super"] + learned["ultimate"]))
    body.append("dodge = " + ext("res://data/actions/dodge.tres"))
    head = ['[gd_resource type="Resource" script_class="FighterStats" format=3]', "",
        '[ext_resource type="Script" path="res://scripts/sim/fighter_stats.gd" id="1_script"]',
        '[ext_resource type="Script" path="res://scripts/sim/action_data.gd" id="2_action"]']
    open(preset_path(arch, fam, off_w and off_w["family"]), "w").write("\n".join(head + lines + [""] + body) + "\n")


def write_catalog(names):
    path = "data/training_catalog.tres"
    t = open(path).read()
    t = re.sub(r'^\[ext_resource type="Resource" path="res://data/presets/[^\n]*\n', "", t, flags=re.M)
    ext = "\n".join('[ext_resource type="Resource" path="res://data/presets/%s" id="preset_%d"]' % (n, k)
        for k, n in enumerate(names))
    first = re.search(r'^\[ext_resource[^\n]*\n', t, re.M)
    last = list(re.finditer(r'^\[ext_resource[^\n]*\n', t, re.M))[-1]
    t = t[:last.end()] + ext + "\n" + t[last.end():]
    refs = ", ".join('ExtResource("preset_%d")' % k for k in range(len(names)))
    t = re.sub(r'^presets = .*$', 'presets = Array[ExtResource("99_fighter")]([%s])' % refs, t, flags=re.M)
    open(path, "w").write(t)


def write_doc(files):
    out = ["# Presets", "",
        "Written by `tools/gen_presets.py` (2026-10-28). 20 level 30 characters, one for each main hand weapon family, and a 21st that dual wields:",
        "each picks an archetype, a main hand (and an off hand when it is one-handed), the armor set of the same tier,",
        "a stat spread (180 points) that meets every requirement, and Skills its weapons can use: 10 Specials, 6 Supers and",
        "3 old Ultimates learned (Supers since 2026-11-03), 2 Specials and 1 Super equipped (the old Ultimate). No gems or upgrade levels. The first is the Training Room's starting loadout.", "",
        "| Preset | Archetype | Main hand | Off hand | Armor | Stats | Equipped Skills | About |", "|---|---|---|---|---|---|---|---|"]
    for arch, fam, title, tier, mw, ow, armor, need, learned, sp, su, ul, desc in files:
        stats = ", ".join("%s %d" % ({"strength": "Str", "intelligence": "Int", "dexterity": "Prec", "spirit": "Spirit", "carry_weight": "Carry"}[k], v) for k, v in need.items() if v)
        skills = ", ".join(i["name"] for i in sp + ul)
        out.append("| %s | %s | %s (T%d) | %s | %s | %s | %s | %s |" % (title, arch.capitalize(), mw["name"], tier,
            ow["name"] if ow else "(two-handed)" if mw["two"] else "none", ARMOR_SETS[arch][tier - 1].replace("_", " ").title(),
            stats, skills, desc))
    open("docs/content/presets.md", "w").write("\n".join(out) + "\n")


main()
