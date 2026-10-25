#!/usr/bin/env python3
"""Writes the armor tiers: every armor type in 4 weights, Light to Fortified, each
a helm, gloves, chest and pants (data/armor/tiers/<type>/<tier>_<slot>.tres), and
adds them to the training catalog's armor list.

    python3 tools/gen_armor_tiers.py

Every number is in the tables below (**Proposed**, see
docs/design/equipment-and-loot.md#armor-tiers). Heavier tiers give more of their
type's defenses, weigh more and need more of its stats. A hybrid type gives half
of each parent's defenses (Shadowweave 70%, see defenses.md). Pieces reuse the
look of their type's archetype set (art_id).
"""
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "data/armor/tiers")
CATALOG = os.path.join(ROOT, "data/training_catalog.tres")

TIERS = ["Light", "Medium", "Heavy", "Fortified"]
# Full set totals per tier, for a pure type.
SET_DEFENSE = [8, 15, 22, 30]            # Plate: armor
SET_BARRIER = [120, 180, 240, 300]       # Arcane: Barrier
SET_GLANCING = [20, 27, 34, 40]          # Duelist: Glancing Blows, percent
SET_HEALTH = [60, 100, 140, 180]         # Vestments: Health
SET_REGEN_MILLI = [4000, 6000, 8000, 10000]  # Vestments: Health a second, thousandths
SET_WEIGHT = [8, 16, 28, 40]
# Points needed in a pure type's stat, every piece of the tier (decided 2026-10-25:
# tier 1 needs an archetype's 6 starting points). A hybrid needs half in each stat.
REQUIREMENT = [6, 30, 60, 90]
# Each slot's share of a set (helm, gloves, chest, pants), in percent.
SLOT_SHARE = [20, 10, 40, 30]
SLOT_NAMES = ["Helm", "Gloves", "Chest", "Pants"]
SLOT_FILES = ["helm", "gloves", "chest", "pants"]

# ArmorData.ArmorType: (key, name, parents, share of each parent's defenses in percent, art per slot).
TYPES = [
    (1, "plate", "Plate", ["defense"], 100, ["horned_helm", "iron_bracers", "fur_mantle", "iron_greaves"]),
    (2, "arcane", "Arcane", ["barrier"], 100, ["wizard_hat", "spellweave_gloves", "arcane_robe", "arcane_leggings"]),
    (3, "duelist", "Duelist", ["glancing"], 100, ["duelist_plumed_hat", "duelist_fencing_gloves", "duelist_doublet", "duelist_breeches"]),
    (4, "vestments", "Vestments", ["health"], 100, ["dawn_mitre", "votive_gloves", "dawn_chasuble", "hallowed_cassock"]),
    (5, "brigandine", "Brigandine", ["defense", "glancing"], 50, ["crested_galea", "gladiator_manica", "gladiator_half_plate", "gladiator_greaves"]),
    (6, "templar_mail", "Templar Mail", ["defense", "health"], 50, ["templar_great_helm", "templar_gauntlets", "templar_tabard", "templar_greaves"]),
    (7, "barkhide", "Barkhide", ["defense", "barrier"], 50, ["antler_crown", "rootbound_gloves", "barkhide_hauberk", "mossweave_leggings"]),
    (8, "shadowweave", "Shadowweave", ["barrier", "glancing"], 70, ["shadowweave_cowl", "shadowweave_wraps", "shadowweave_coat", "shadowweave_leggings"]),
    (9, "runecloth", "Runecloth", ["barrier", "health"], 50, ["runescribe_cowl", "inkbound_gloves", "runescribe_robe", "runescribe_breeches"]),
    (10, "pilgrim_wraps", "Pilgrim Wraps", ["glancing", "health"], 50, ["pilgrim_headwrap", "prayer_bead_wraps", "pilgrim_wraps", "pilgrim_trousers"]),
]


def split(total):
    """A set total split over the 4 slots by SLOT_SHARE; the chest takes the rounding."""
    parts = [round(total * share / 100) for share in SLOT_SHARE]
    parts[2] += total - sum(parts)
    return parts


def pieces():
    for type_id, key, name, defenses, percent, art in TYPES:
        for t, tier in enumerate(TIERS):
            stats = {}
            if "defense" in defenses:
                stats["defense"] = split(SET_DEFENSE[t] * percent // 100)
            if "barrier" in defenses:
                stats["barrier"] = split(SET_BARRIER[t] * percent // 100)
            if "glancing" in defenses:
                stats["glancing_percent"] = split(SET_GLANCING[t] * percent // 100)
            if "health" in defenses:
                stats["health"] = split(SET_HEALTH[t] * percent // 100)
                stats["health_regen_milli"] = split(SET_REGEN_MILLI[t] * percent // 100)
            weights = split(SET_WEIGHT[t])
            for slot in range(4):
                yield {
                    "path": "res://data/armor/tiers/%s/%s_%s.tres" % (key, tier.lower(), SLOT_FILES[slot]),
                    "id": "tier_%s_%s_%s" % (key, tier.lower(), SLOT_FILES[slot]),
                    "art_id": art[slot],
                    "display_name": "%s %s %s" % (tier, name, SLOT_NAMES[slot]),
                    "slot": slot, "armor_type": type_id, "requirement": REQUIREMENT[t] // len(defenses),
                    "stats": {k: v[slot] for k, v in stats.items()}, "weight": weights[slot],
                }


def write(p):
    lines = ['[gd_resource type="Resource" script_class="ArmorData" format=3]', "",
             '[ext_resource type="Script" path="res://scripts/sim/armor_data.gd" id="1_script"]', "",
             "[resource]", 'script = ExtResource("1_script")',
             'id = &"%s"' % p["id"], 'art_id = &"%s"' % p["art_id"], 'display_name = "%s"' % p["display_name"],
             "slot = %d" % p["slot"], "rarity = 0", "armor_type = %d" % p["armor_type"],
             "requirement = %d" % p["requirement"]]
    lines += ["%s = %d" % kv for kv in p["stats"].items()]
    lines.append("weight = %d" % p["weight"])
    path = os.path.join(ROOT, p["path"].replace("res://", ""))
    os.makedirs(os.path.dirname(path), exist_ok=True)
    open(path, "w").write("\n".join(lines) + "\n")


def add_to_catalog(all_pieces):
    text = open(CATALOG).read()
    text = re.sub(r'\[ext_resource type="Resource" path="res://data/armor/tiers/[^\n]*\n', "", text)
    text = re.sub(r', ExtResource\("tier_[^"]+"\)', "", text)
    ext = "".join('[ext_resource type="Resource" path="%s" id="%s"]\n' % (p["path"], p["id"]) for p in all_pieces)
    first = text.index("\n[resource]")
    text = text[:first].rstrip("\n") + "\n" + ext + text[first:]
    refs = "".join(', ExtResource("%s")' % p["id"] for p in all_pieces)
    text = re.sub(r'^(armor = Array\[ExtResource\("[^"]+"\)\]\(\[.*?)(\]\))$', lambda m: m.group(1) + refs + m.group(2),
                  text, count=1, flags=re.M)
    open(CATALOG, "w").write(text)


def main():
    all_pieces = list(pieces())
    for p in all_pieces:
        write(p)
    add_to_catalog(all_pieces)
    print("Wrote %d armor pieces into data/armor/tiers and the training catalog" % len(all_pieces))


if __name__ == "__main__":
    main()
