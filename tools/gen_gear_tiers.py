#!/usr/bin/env python3
"""Writes the gear tiers (decided 2026-10-25, docs/design/equipment-and-loot.md,
Gear tiers): each archetype's 4 named tiers of its weapons and armor, and adds
them to the training catalog and the chest's gear pool (data/loot/gear_pool.tres).

    python3 tools/gen_gear_tiers.py

Tier 2 is the gear that was there before the tiers (the presets' weapons and
armor sets): it keeps its numbers, and the other tiers are worked out from it.

Weapons: a tiered weapon shares its family's moves (the tier 2 file's), only
its base damage, scaling and requirement change. A higher tier has a lower
base damage (100 / 85 / 71 / 61%, rounded) and a higher scaling weight, solved
so that it is **10% stronger than the tier below at its requirement**, counting
the stat rules (diminishing returns, the two-handed bonus and Strength's flat
melee bonus, read from scripts/sim/stat_rules.gd).

Armor: a full set's values are 100 / 125 / 155 / 190% of tier 1's, its weight
100 / 130 / 165 / 200%, split over the slots like the generic armor tiers
(gen_armor_tiers.py), and every tier grows +0.25% per effective point in its
type's stat (ArmorData.scaling).

Every number is in the tables below (**Proposed** unless the design doc says
decided).
"""
import os
import re

from gen_armor_tiers import SLOT_FILES, split

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CATALOG = os.path.join(ROOT, "data/training_catalog.tres")
POOL = os.path.join(ROOT, "data/loot/gear_pool.tres")
STAT_RULES = os.path.join(ROOT, "scripts/sim/stat_rules.gd")

# Points needed in the archetype's stat (decided 2026-10-25); a hybrid needs
# half in each of its two stats.
REQUIREMENT = [6, 30, 60, 90]
# Weapons: base damage per tier in percent of tier 1's (tier 2 is the anchor).
WEAPON_BASE = [100, 85, 71, 61]
# How much stronger each tier is than the one below, at its requirement, in percent.
WEAPON_STEP = 110
# Armor: a full set's values and weight per tier, in percent of tier 1's.
ARMOR_VALUES = [100, 125, 155, 190]
ARMOR_WEIGHT = [100, 130, 165, 200]
# ArmorData.scaling of every tiered piece: hundredths of a percent per effective point.
ARMOR_SCALING = 25
ARMOR_STATS = ["defense", "barrier", "glancing_percent", "health", "health_regen_milli"]

# Each archetype: its stats (one, or two for a hybrid), its weapon families
# (the tier 2 weapon, then (id, name) for tiers 1, 3 and 4) and its armor:
# the armor type, a full tier 1 set's values and weight, and the 4 sets, each
# a folder name and (id, name) per slot (helm, gloves, chest, pants). Tier 2's
# set already exists (its ids and names are kept).
ARCHETYPES = {
    "barbarian": {
        "stats": ["strength"],
        "weapons": [
            ("war_hammer", [("stonehead_hammer", "Stonehead Hammer"), ("clawband_hammer", "Clawband Hammer"),
                            ("jotun_rune_hammer", "Jotun Rune Hammer")]),
            ("greatmaul", [("stonehead_maul", "Stonehead Maul"), ("clawband_maul", "Clawband Maul"),
                           ("jotun_rune_maul", "Jotun Rune Maul")]),
            ("round_shield", [("hide_shield", "Hide Shield"), ("bloodbear_shield", "Bloodbear Shield"),
                              ("jotun_bulwark", "Jotun Bulwark")]),
        ],
        "armor_type": 1,
        "tier_1_set": {"defense": 24},
        "tier_1_weight": 20,
        "sets": [
            ("tribesman", [("tribesman_hood", "Tribesman Hood"), ("tribesman_wraps", "Tribesman Wraps"),
                           ("tribesman_vest", "Tribesman Hide Vest"), ("tribesman_leggings", "Tribesman Leggings")]),
            ("warlord", [("horned_helm", "Horned Helm"), ("iron_bracers", "Iron Bracers"),
                         ("fur_mantle", "Fur Mantle"), ("iron_greaves", "Iron Greaves")]),
            ("bloodbear", [("bloodbear_hood", "Bloodbear Hood"), ("bloodbear_claws", "Bloodbear Claws"),
                           ("bloodbear_pelt", "Bloodbear Pelt"), ("bloodbear_greaves", "Bloodbear Greaves")]),
            ("jotun_king", [("jotun_skull_crown", "Jotun Skull Crown"), ("jotun_gauntlets", "Jotun Gauntlets"),
                            ("jotun_bone_plate", "Jotun Bone Plate"), ("jotun_greaves", "Jotun Greaves")]),
        ],
    },
}


# --- The stat rules, read from the sim so the ladder follows them ---

def _rule(name, text):
    m = re.search(r"@export var %s(?::[^=]+)? := ?\[?([^\]\n]+)\]?" % name, text) or \
        re.search(r"@export var %s: Array\[int\] = \[([^\]]+)\]" % name, text)
    values = [int(v) for v in m.group(1).split(",")]
    return values if len(values) > 1 else values[0]


RULES_TEXT = open(STAT_RULES).read()
THRESHOLDS = _rule("thresholds", RULES_TEXT)
PERCENTS = _rule("percents", RULES_TEXT)
TWO_HANDED = _rule("two_handed_scaling_percent", RULES_TEXT)
MELEE_FLAT = _rule("melee_bonus_milli_per_point", RULES_TEXT)


def effective_milli(points):
    """StatRules.effective_milli."""
    total, below = 0, 0
    for k, pct in enumerate(PERCENTS):
        top = THRESHOLDS[k] if k < len(THRESHOLDS) else points
        n = min(max(points, below), max(top, below)) - below
        total += n * pct * 10
        below = max(top, below)
        if points <= below:
            break
    return total


def hit(damage, weight, points, two_handed, melee, percents, stats=1):
    """The light, medium and heavy attacks' damage (x1000) added up, by a
    wielder with `points` in each of the weapon's `stats`
    (CombatSim._hit_damage_base_milli for its own moves, the attack's base
    rounded to whole points as in WeaponData.attack_damage)."""
    eff = effective_milli(points)
    flat = eff * MELEE_FLAT // 1000 if melee else 0
    bonus = eff * weight // 1000 * stats
    if two_handed:
        bonus = bonus * TWO_HANDED // 100
    return sum(((damage * pct + 50) // 100 * 1000 + flat * pct // 100) * (10000 + bonus) // 10000 for pct in percents)


# --- Weapons ---

def _field(text, name, default=None):
    m = re.search(r"^%s = (.+)$" % name, text, re.M)
    return m.group(1) if m else default


def weapon_ladder(damage, weight, two_handed, melee, percents, stats, requirement):
    """Base damage and scaling weight per tier, tier 2 being (damage, weight);
    `percents` are its attacks' damage percents."""
    bases = [round(damage * b / WEAPON_BASE[1]) for b in WEAPON_BASE]
    bases[1] = damage
    weights = [None, weight, None, None]
    target = hit(damage, weight, requirement[1], two_handed, melee, percents, stats) * 100 / WEAPON_STEP
    weights[0] = min(range(weight + 1), key=lambda w: abs(hit(bases[0], w, requirement[1], two_handed, melee, percents, stats)
                                                          - target))
    for t in (2, 3):
        target = hit(bases[t - 1], weights[t - 1], requirement[t], two_handed, melee, percents, stats) * WEAPON_STEP / 100
        weights[t] = min(range(weight, weight * 10), key=lambda w: abs(
            hit(bases[t], w, requirement[t], two_handed, melee, percents, stats) - target))
    return bases, weights


def _set(text, name, value, after):
    """Sets `name = value` in a resource's [resource] section, adding it after
    the line `after` if missing."""
    if re.search(r"^%s = " % name, text, re.M):
        return re.sub(r"^%s = .*$" % name, "%s = %s" % (name, value), text, count=1, flags=re.M)
    return re.sub(r"^(%s = .*)$" % after, r"\g<1>\n%s = %s" % (name, value), text, count=1, flags=re.M)


def weapons(spec, requirement):
    out = []
    for family, others in spec["weapons"]:
        path = "data/weapons/%s/%s.tres" % (family, family)
        text = open(os.path.join(ROOT, path)).read()
        damage = int(_field(text, "damage"))
        weight = int(re.search(r"^(?:strength|intelligence|precision|spirit|dexterity) = (\d+)$", text, re.M).group(1))
        two_handed = _field(text, "two_handed") == "true"
        melee = _field(text, "melee") == "true"
        percents = []
        for move in ("light_attack", "medium_attack", "heavy_attack"):
            ref = re.search(r'^%s = ExtResource\("([^"]+)"\)' % move, text, re.M).group(1)
            move_path = re.search(r'path="res://([^"]+)" id="%s"' % re.escape(ref), text).group(1)
            percents.append(int(_field(open(os.path.join(ROOT, move_path)).read(), "damage_percent", "100")))
        bases, weights = weapon_ladder(damage, weight, two_handed, melee, percents, len(spec["stats"]), requirement)
        names = [others[0], (family, _field(text, "display_name").strip('"')), others[1], others[2]]
        for t, (wid, name) in enumerate(names):
            w = _set(text, "requirement", requirement[t], "weight")
            w = _set(w, "tier", t + 1, "requirement")
            if t != 1:
                w = _set(w, "id", '&"%s"' % wid, "script")
                w = _set(w, "display_name", '"%s"' % name, "requirement")
                w = _set(w, "damage", bases[t], "id")
                w = re.sub(r"^(strength|intelligence|precision|spirit|dexterity) = \d+$",
                           lambda m: "%s = %d" % (m.group(1), weights[t]), w, flags=re.M)
            out.append(("data/weapons/%s/%s.tres" % (family, wid), w, t + 1, wid))
    return out


# --- Armor ---

def armor(spec, requirement):
    out = []
    for t, (folder, pieces) in enumerate(spec["sets"]):
        values = {k: split(round(v * ARMOR_VALUES[t] / ARMOR_VALUES[0])) for k, v in spec["tier_1_set"].items()}
        weights = split(round(spec["tier_1_weight"] * ARMOR_WEIGHT[t] / ARMOR_WEIGHT[0]))
        for slot, (pid, name) in enumerate(pieces):
            lines = ['[gd_resource type="Resource" script_class="ArmorData" format=3]', "",
                     '[ext_resource type="Script" path="res://scripts/sim/armor_data.gd" id="1_script"]', "",
                     "[resource]", 'script = ExtResource("1_script")', 'id = &"%s"' % pid,
                     'display_name = "%s"' % name, "slot = %d" % slot, "rarity = 0",
                     "armor_type = %d" % spec["armor_type"], "requirement = %d" % requirement[t],
                     "tier = %d" % (t + 1)]
            for k in ARMOR_STATS:
                if k in values:
                    lines.append("%s = %d" % (k, values[k][slot]))
            lines += ["weight = %d" % weights[slot], "scaling = %d" % ARMOR_SCALING]
            out.append(("data/armor/%s/%s.tres" % (folder, pid), "\n".join(lines) + "\n", t + 1, pid))
    return out


# --- The catalog ---

def add_to_catalog(items):
    """Adds the new tiers' weapons and armor (not tier 2, already listed) to
    the training catalog, after what's there (ext_resource ids gt_<id>)."""
    text = open(CATALOG).read()
    text = re.sub(r'\[ext_resource type="Resource" path="[^"]+" id="gt_[^"]+"\]\n', "", text)
    text = re.sub(r', ExtResource\("gt_[^"]+"\)', "", text)
    new = [(path, pid, kind) for path, _, tier, pid, kind in items if tier != 2]
    ext = "".join('[ext_resource type="Resource" path="res://%s" id="gt_%s"]\n' % (p, pid) for p, pid, _ in new)
    first = text.index("\n[resource]")
    text = text[:first].rstrip("\n") + "\n" + ext + text[first:]
    for kind in ("weapons", "armor"):
        refs = "".join(', ExtResource("gt_%s")' % pid for _, pid, k in new if k == kind)
        text = re.sub(r'^(%s = Array\[ExtResource\("[^"]+"\)\]\(\[.*?)(\]\))$' % kind,
                      lambda m: m.group(1) + refs + m.group(2), text, count=1, flags=re.M)
    open(CATALOG, "w").write(text)


# --- The chest's gear pool ---

def write_pool(by_archetype):
    """Writes data/loot/gear_pool.tres: per archetype, every tier of its weapons
    and armor, which the end chest rolls draw from (scripts/sim/gear_pool.gd)."""
    lines = ['[gd_resource type="Resource" script_class="GearPool" format=3]', "",
             '[ext_resource type="Script" path="res://scripts/sim/gear_pool.gd" id="1_pool"]',
             '[ext_resource type="Script" path="res://scripts/sim/gear_pool_entry.gd" id="2_entry"]',
             '[ext_resource type="Script" path="res://scripts/sim/weapon_data.gd" id="3_weapon"]',
             '[ext_resource type="Script" path="res://scripts/sim/armor_data.gd" id="4_armor"]']
    for items in by_archetype.values():
        for path, _, _, pid, _ in items:
            lines.append('[ext_resource type="Resource" path="res://%s" id="p_%s"]' % (path, pid))
    lines.append("")
    for name, items in by_archetype.items():
        lines += ['[sub_resource type="Resource" id="Resource_%s"]' % name, 'script = ExtResource("2_entry")',
                  'archetype = &"%s"' % name]
        for kind, script in (("weapons", "3_weapon"), ("armor", "4_armor")):
            refs = ", ".join('ExtResource("p_%s")' % pid for _, _, _, pid, k in items if k == kind)
            lines.append('%s = Array[ExtResource("%s")]([%s])' % (kind, script, refs))
        lines.append("")
    refs = ", ".join('SubResource("Resource_%s")' % name for name in by_archetype)
    lines += ["[resource]", 'script = ExtResource("1_pool")',
              'entries = Array[ExtResource("2_entry")]([%s])' % refs]
    os.makedirs(os.path.dirname(POOL), exist_ok=True)
    open(POOL, "w").write("\n".join(lines) + "\n")


def main():
    items = []
    by_archetype = {}
    for name, spec in ARCHETYPES.items():
        requirement = [r // len(spec["stats"]) for r in REQUIREMENT]
        mine = [i + ("weapons",) for i in weapons(spec, requirement)]
        mine += [i + ("armor",) for i in armor(spec, requirement)]
        by_archetype[name] = mine
        items += mine
    for path, text, _, _, _ in items:
        full = os.path.join(ROOT, path)
        os.makedirs(os.path.dirname(full), exist_ok=True)
        open(full, "w").write(text)
    add_to_catalog(items)
    write_pool(by_archetype)
    print("Wrote %d tiered weapons and armor pieces for %s" % (len(items), ", ".join(ARCHETYPES)))


if __name__ == "__main__":
    main()
