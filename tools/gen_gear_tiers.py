#!/usr/bin/env python3
"""Writes the gear tiers (decided 2026-10-25, docs/design/equipment-and-loot.md,
Gear tiers): each archetype's 4 named tiers of its weapons and armor, and adds
them to the training catalog and the chest's gear pool (data/loot/gear_pool.tres).

    python3 tools/gen_gear_tiers.py

Tier 2 is the gear that was there before the tiers (the presets' weapons and
armor sets): it keeps its numbers, and the other tiers are worked out from it.

Weapons: a tiered weapon shares its family's moves (the tier 2 file's), only
its base damage, scaling and requirement change. A higher tier has a lower
base damage and a higher scaling weight (40 / 100 / 150 / 200% of tier 2's to
start from, the base solved and rounded, then the weight solved again), so
that it is **10% stronger than the tier below at its requirement**, counting
the stat rules (no diminishing returns since 2026-12-02, the two-handed bonus and Strength's flat
melee bonus, read from scripts/sim/stat_rules.gd).

Spell weapons (Magic or Holy) keep their base damage on every tier and only
the scaling grows, since their spells don't use the weapon's base.

Armor: a full set's values are 100 / 125 / 155 / 190% of tier 1's (tier 1's
being 100 / 125 of tier 2's), its weight 100 / 130 / 165 / 200% (tier 1 at
most what a level 1 character carries), split over the slots (20 / 10 / 40 / 30%), and every tier grows +0.25% per effective point in its
type's stat (ArmorData.scaling).

Every number is in the tables below (**Proposed** unless the design doc says
decided).
"""
import json
import os
import re

SLOT_FILES = ["helm", "gloves", "chest", "pants"]
SLOT_SHARE = [20, 10, 40, 30]  # each slot's share of a set, in percent


def split(total):
    """A set total split over the 4 slots by SLOT_SHARE; the chest takes the rounding."""
    parts = [round(total * share / 100) for share in SLOT_SHARE]
    parts[2] += total - sum(parts)
    return parts


ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CATALOG = os.path.join(ROOT, "data/training_catalog.tres")
POOL = os.path.join(ROOT, "data/loot/gear_pool.tres")
STAT_RULES = os.path.join(ROOT, "scripts/sim/stat_rules.gd")
# Each family's tier 2 damage and scaling as they were before the curve ladder
# (2026-10-30) rewrote them: the source the ladder is solved from, so a run
# can be repeated. Written on the first run.
TIER_2_SOURCE = os.path.join(ROOT, "tools/gear_tier_2_source.json")

# Points needed in the archetype's stat (decided 2026-10-25); a hybrid needs
# half in each of its two stats.
REQUIREMENT = [6, 30, 60, 90]
# Weapons: each tier's scaling weight to start from, in percent of tier 2's
# (the base damage is then solved for the step, see weapon_ladder).
WEAPON_SCALING = [40, 100, 150, 200]
# How much stronger each tier is than the one below, at its requirement, in percent.
WEAPON_STEP = 110
# Armor: a full set's values and weight per tier, in percent of tier 1's.
ARMOR_VALUES = [100, 125, 155, 190]
ARMOR_WEIGHT = [100, 130, 165, 200]
# ArmorData.scaling of every tiered piece: hundredths of a percent per effective point.
ARMOR_SCALING = 25
ARMOR_STATS = ["defense", "barrier", "glancing_percent", "health_percent"]
# Percent Health per tier for a full set (decided 2026-10-31: armor gives Percent
# Health, never flat Health): pure Vestments, and a hybrid at about half. Tier 2's
# set total tells which one a set is.
HEALTH_PERCENT_PURE = [15, 30, 45, 60]
HEALTH_PERCENT_HYBRID = [8, 15, 23, 30]

# Each archetype: its stats (one, or two for a hybrid), its weapon families
# (the tier 2 weapon, then (id, name) for tiers 1, 3 and 4), its armor type and
# its 4 sets, each a folder name and (id, name) per slot (helm, gloves, chest,
# pants). Tier 2's set already exists (None: its pieces are kept, only their
# values are spread over the slots and their requirement set), and the other
# tiers' values and weight are worked out from its totals.
def _set_names(folder, prefix, helm, gloves, chest, pants):
    return (folder, [("%s_%s" % (folder, k), "%s %s" % (prefix, n)) for k, n in
                     (("helm", helm), ("gloves", gloves), ("chest", chest), ("pants", pants))])


ARCHETYPES = {
    "barbarian": {
        "stats": ["strength"],
        "weapons": [
            ("war_hammer", [("stonehead_hammer", "Stonehead Hammer"), ("clawband_hammer", "Clawband Hammer"),
                            ("jotun_rune_hammer", "Jotun Rune Hammer")]),
            ("greatmaul", [("stonehead_maul", "Stonehead Maul"), ("clawband_maul", "Clawband Maul"),
                           ("jotun_rune_maul", "Jotun Rune Maul")]),
        ],
        "armor_type": 1,
        "sets": [
            ("tribesman", [("tribesman_hood", "Tribesman Hood"), ("tribesman_wraps", "Tribesman Wraps"),
                           ("tribesman_vest", "Tribesman Hide Vest"), ("tribesman_leggings", "Tribesman Leggings")]),
            ("warlord", None),
            ("bloodbear", [("bloodbear_hood", "Bloodbear Hood"), ("bloodbear_claws", "Bloodbear Claws"),
                           ("bloodbear_pelt", "Bloodbear Pelt"), ("bloodbear_greaves", "Bloodbear Greaves")]),
            ("jotun_king", [("jotun_skull_crown", "Jotun Skull Crown"), ("jotun_gauntlets", "Jotun Gauntlets"),
                            ("jotun_bone_plate", "Jotun Bone Plate"), ("jotun_greaves", "Jotun Greaves")]),
        ],
    },
    "wizard": {
        "stats": ["intelligence"],
        "weapons": [
            ("wand", [("birch_wand", "Birch Wand"), ("archmage_wand", "Archmage's Wand"),
                      ("starweaver_wand", "Starweaver Wand")]),
            ("staff", [("birch_staff", "Birch Staff"), ("archmage_staff", "Archmage's Staff"),
                       ("sunspire_staff", "Sunspire Staff")]),
        ],
        "armor_type": 2,
        "sets": [
            _set_names("apprentice", "Apprentice's", "Hat", "Mitts", "Robe", "Trousers"),
            ("arcane", None),
            _set_names("archmage", "Archmage's", "Turban", "Gloves", "Robe", "Leggings"),
            _set_names("starweaver", "Starweaver", "Cowl", "Gloves", "Robe", "Leggings"),
        ],
    },
    "cleric": {
        "stats": ["spirit"],
        "weapons": [
            ("penitent_lash", [("rope_scourge", "Rope Scourge"), ("hierophant_scourge", "Hierophant's Scourge"),
                               ("pontiff_sunlash", "Pontiff's Sunlash")]),
            ("last_rite_sceptre", [("acolyte_staff", "Acolyte's Staff"), ("solar_disc_sceptre", "Solar Disc Sceptre"),
                                   ("sun_pontiff_sceptre", "Sun Pontiff's Sceptre")]),
        ],
        "armor_type": 4,
        "sets": [
            _set_names("acolyte", "Acolyte's", "Coif", "Gloves", "Linen Robe", "Leggings"),
            ("dawn_vestments", None),
            _set_names("hierophant", "Hierophant's", "Nemes", "Bracers", "Robe", "Kilt"),
            _set_names("sun_pontiff", "Sun Pontiff's", "Mitre", "Gloves", "Vestment", "Cassock"),
        ],
    },
    "ranger": {
        "stats": ["dexterity"],
        "weapons": [
            ("kestrel_knives", [("poacher_knives", "Poacher's Knives"), ("falconer_knives", "Falconer's Knives"),
                                ("stormfeather_knives", "Stormfeather Knives")]),
            ("galewing_recurve", [("poacher_shortbow", "Poacher's Shortbow"), ("bone_recurve", "Bone Recurve"),
                                  ("stormfeather_longbow", "Stormfeather Longbow")]),
        ],
        "armor_type": 3,
        "sets": [
            _set_names("poacher", "Poacher's", "Cap", "Gloves", "Jerkin", "Breeches"),
            ("duelist", None),
            _set_names("falconer", "Falconer's", "Hood", "Gauntlets", "Mantle", "Breeches"),
            _set_names("stormfeather", "Stormfeather", "Crest", "Gloves", "Cloak", "Leggings"),
        ],
    },
    "crusader": {
        "stats": ["strength", "spirit"],
        "weapons": [
            ("censer_flail", [("squire_flail", "Squire's Flail"), ("lionheart_censer", "Lionheart Censer"),
                              ("seraph_censer", "Seraph's Censer")]),
            ("dawnbreaker", [("squire_morning_star", "Squire's Morning Star"),
                             ("lionheart_morning_star", "Lionheart Morning Star"), ("falling_star", "Falling Star")]),
        ],
        "armor_type": 6,
        "sets": [
            _set_names("squire", "Squire's", "Kettle Hat", "Gloves", "Gambeson", "Chausses"),
            ("templar", None),
            _set_names("lionheart", "Lionheart", "Helm", "Gauntlets", "Cuirass", "Greaves"),
            _set_names("seraph", "Seraph's", "Winged Helm", "Gauntlets", "Plate", "Greaves"),
        ],
    },
    "gladiator": {
        "stats": ["strength", "dexterity"],
        "weapons": [
            ("bloodsand_axe", [("chipped_hatchet", "Chipped Hatchet"), ("myrmidon_axe", "Myrmidon Axe"),
                               ("imperator_axe", "Imperator's Axe")]),
            ("colosseum_halberd", [("pit_halberd", "Pit Fighter's Halberd"), ("myrmidon_halberd", "Myrmidon Halberd"),
                                   ("eagle_standard", "Eagle Standard")]),
        ],
        "armor_type": 5,
        "sets": [
            _set_names("pit_fighter", "Pit Fighter's", "Cap", "Wraps", "Harness", "Greaves"),
            ("gladiator", None),
            _set_names("myrmidon", "Myrmidon", "Helm", "Manica", "Cuirass", "Greaves"),
            _set_names("imperator", "Imperator's", "Galea", "Manica", "Lion Plate", "Greaves"),
        ],
    },
    "monk": {
        "stats": ["dexterity", "spirit"],
        "weapons": [
            ("dawnfist_wraps", [("novice_wraps", "Novice's Wraps"), ("iron_lotus_fists", "Iron Lotus Fists"),
                                ("wraps_of_light", "Wraps of Light")]),
            ("windreaper", [("novice_scythe", "Novice's Scythe"), ("lotus_blade", "Lotus Blade"),
                            ("ascended_reaper", "Ascended Reaper")]),
        ],
        "armor_type": 10,
        "sets": [
            _set_names("novice", "Novice's", "Headband", "Hand Wraps", "Robe", "Trousers"),
            ("pilgrim", None),
            _set_names("iron_lotus", "Iron Lotus", "Headwrap", "Forearms", "Robe", "Trousers"),
            _set_names("ascended", "Ascended", "Circlet", "Wraps", "Robe", "Trousers"),
        ],
    },
    "scholar": {
        "stats": ["intelligence", "spirit"],
        "weapons": [
            ("litany_scroll", [("scribe_scroll", "Scribe's Scroll"), ("loremaster_scroll", "Loremaster's Scroll"),
                               ("scroll_of_ages", "Scroll of Ages")]),
            ("codex_of_ages", [("scribe_ledger", "Scribe's Ledger"), ("chained_codex", "Chained Codex"),
                               ("lectern_tome", "Lectern Tome")]),
        ],
        "armor_type": 9,
        "sets": [
            _set_names("scribe", "Scribe's", "Cap", "Gloves", "Smock", "Breeches"),
            ("runescribe", None),
            _set_names("loremaster", "Loremaster's", "Cowl", "Gloves", "Robe", "Breeches"),
            _set_names("archivist", "Archivist's", "Hood", "Gloves", "Robe", "Breeches"),
        ],
    },
    "druid": {
        "stats": ["strength", "intelligence"],
        "weapons": [
            ("thornroot_cudgel", [("crooked_branch", "Crooked Branch"), ("thornwarden_cudgel", "Thornwarden Cudgel"),
                                  ("worldroot_club", "Worldroot Club")]),
            ("elderthorn_spear", [("sharpened_branch", "Sharpened Branch"), ("thornwarden_spear", "Thornwarden Spear"),
                                  ("world_tree_spear", "World-Tree Spear")]),
        ],
        "armor_type": 7,
        "sets": [
            _set_names("grove_tender", "Grove Tender's", "Circlet", "Gloves", "Tunic", "Leggings"),
            ("barkhide", None),
            _set_names("thornwarden", "Thornwarden", "Wolf Hood", "Gloves", "Hauberk", "Leggings"),
            _set_names("worldroot", "Worldroot", "Mask", "Gloves", "Hauberk", "Leggings"),
        ],
    },
    "assassin": {
        "stats": ["intelligence", "dexterity"],
        "weapons": [
            ("rimeblood_kris", [("rusty_dagger", "Rusty Dagger"), ("frostfang_kris", "Frostfang Kris"),
                                ("wraith_kris", "Wraith Kris")]),
            ("gloamfrost_spellblade", [("cutpurse_blade", "Cutpurse's Blade"),
                                       ("frostfang_spellblade", "Frostfang Spellblade"),
                                       ("black_ice_spellblade", "Black Ice Spellblade")]),
        ],
        "armor_type": 8,
        "sets": [
            _set_names("cutpurse", "Cutpurse's", "Scarf", "Gloves", "Jerkin", "Leggings"),
            ("shadowweave", None),
            _set_names("frostfang", "Frostfang", "Mask", "Wraps", "Coat", "Leggings"),
            _set_names("gloam_wraith", "Gloam Wraith", "Mask", "Wraps", "Shroud", "Leggings"),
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
# The old model's diminishing returns (100% to 60 points, 75% to 80, 50% after), removed from the game on 2026-12-02 and
# frozen here: the ladder still works out each tier's old damage to keep the tiers' strength (and the calibration's
# "today" column), and the new bases are solved on raw points.
THRESHOLDS = [60, 80]
PERCENTS = [100, 75, 50]
# The old model's two-handed scaling bonus (StatRules.two_handed_scaling_percent until the trinity rework, 2026-11-26):
# frozen here, since the ladder below still works out each tier's old damage to keep the tiers' strength.
TWO_HANDED = 120
# The trinity rework: the school stat's damage per effective point, in tenths of a percent.
SCHOOL_RATE = _rule("school_damage_tenths_per_point", RULES_TEXT)
# A hybrid weapon (two types, decided 2026-12-02): base x HYBRID_BASE x (1 + (stat A + stat B) x HYBRID_RATE).
HYBRID_BASE = _rule("hybrid_base_percent", RULES_TEXT)
HYBRID_RATE = _rule("hybrid_damage_tenths_per_point", RULES_TEXT)
# Strength no longer adds a flat melee bonus (2026-11-01: it Increases Combo and Unique
# damage by a percent). The tier math keeps the old 0.125 per point as a calibration
# constant so the weapon data stays as it was; re-solving the ladder without it is a
# balance pass, on request.
MELEE_FLAT = 0
# --- The weapon step (2026-12-04, docs/content/weapon-step-spec.md): Spell power, weight, one weapon in two styles ---
# Spell power by tier: the pure casters' weapons, the hybrids with one caster half; the rest carry none.
SPELL_POWER_PURE = [10, 20, 30, 40]
SPELL_POWER_HYBRID = [6, 12, 18, 24]
SPELL_POWER = {"wizard": SPELL_POWER_PURE, "cleric": SPELL_POWER_PURE, "scholar": SPELL_POWER_PURE,
               "crusader": SPELL_POWER_HYBRID, "druid": SPELL_POWER_HYBRID, "assassin": SPELL_POWER_HYBRID,
               "monk": SPELL_POWER_HYBRID}
# Weapon weight by tier: the shield classes' weapons (a shield or a size), the other six classes'.
WEAPON_WEIGHT_SHIELD = [6, 8, 10, 12]
WEAPON_WEIGHT_OTHER = [3, 4, 5, 6]
SHIELD_CLASSES = ("barbarian", "crusader", "druid", "gladiator")
# The six classes without a shield carry one weapon in two styles: both families deal the starting family's
# damage ladder. OLD_DAMAGE is the ladder of each family that took another's, before the step: its own Combo and
# Unique moves (damage_percent) are scaled by old / new damage, averaged over the tiers.
SHARED_DAMAGE = {"kestrel_knives": [12, 13, 14, 15], "galewing_recurve": [12, 13, 14, 15],
                 "wand": [22, 23, 24, 25], "staff": [22, 23, 24, 25],
                 "penitent_lash": [10, 11, 12, 13], "last_rite_sceptre": [10, 11, 12, 13],
                 "gloamfrost_spellblade": [8, 9, 10, 11], "rimeblood_kris": [8, 9, 10, 11],
                 "codex_of_ages": [11, 12, 13, 14], "litany_scroll": [11, 12, 13, 14],
                 "windreaper": [14, 15, 16, 17], "dawnfist_wraps": [14, 15, 16, 17]}
OLD_DAMAGE = {"galewing_recurve": [11, 12, 13, 14], "staff": [17, 18, 19, 20], "last_rite_sceptre": [20, 21, 22, 23],
              "rimeblood_kris": [18, 19, 21, 22], "litany_scroll": [9, 11, 13, 14], "dawnfist_wraps": [15, 16, 18, 19]}
# The folder holding a rescaled family's moves, when it is not the family's own.
MOVE_FOLDER = {"galewing_recurve": "hunting_bow"}
# The most a tier 1 set weighs: what a level 1 character can carry with the heaviest tier 1 weapon in hand.
TIER_1_MAX_WEIGHT = _rule("base_carry_capacity", RULES_TEXT) - WEAPON_WEIGHT_SHIELD[0]


def effective_milli(points):
    """StatRules.effective_milli: no diminishing returns, a point is a point."""
    return points * 1000


def old_effective_milli(points):
    """The old StatRules.effective_milli (diminishing returns), frozen for the old model."""
    total, below = 0, 0
    for k, pct in enumerate(PERCENTS):
        top = THRESHOLDS[k] if k < len(THRESHOLDS) else points
        n = min(max(points, below), max(top, below)) - below
        total += n * pct * 10
        below = max(top, below)
        if points <= below:
            break
    return total


def hit(damage, weight, points, two_handed, flat_bonus, percents, stats=1):
    """The light, medium and heavy attacks' damage (x1000) added up, by a
    wielder with `points` in each of the weapon's `stats` main stats (those
    of the top `weight`; CombatSim._hit_damage_base_milli for its own moves,
    the attack's base rounded to whole points as in WeaponData.attack_damage).
    `flat_bonus`: Strength's flat melee bonus counts (a Melee weapon of a
    Strength archetype)."""
    eff = old_effective_milli(points)
    flat = eff * MELEE_FLAT // 1000 if flat_bonus else 0
    bonus = eff * weight // 1000 * stats
    if two_handed:
        bonus = bonus * TWO_HANDED // 100
    return sum(((damage * pct + 50) // 100 * 1000 + flat * pct // 100) * (10000 + bonus) // 10000 for pct in percents)


# --- Weapons ---

def _field(text, name, default=None):
    m = re.search(r"^%s = (.+)$" % name, text, re.M)
    return m.group(1) if m else default


def weapon_ladder(damage, weight, two_handed, flat_bonus, percents, stats, requirement, spell):
    """Base damage and top scaling weight per tier, tier 2 being (damage,
    weight); `percents` are its attacks' damage percents. Each tier's weight
    starts at WEAPON_SCALING of tier 2's, its base damage is solved for the
    10% step and rounded, then the weight is solved again on that base. A
    spell weapon (Magic or Holy) keeps its base damage on every tier: its
    spells deal their own damage, grown only by the scaling, so the scaling
    alone makes the 10% step for its attacks and spells alike."""
    bases = [damage] * 4
    weights = [weight] * 4

    def at(base, w, points):
        return hit(base, w, points, two_handed, flat_bonus, percents, stats)
    for t in (0, 2, 3):
        if t == 0:
            target = at(damage, weight, requirement[1]) * 100 / WEAPON_STEP
            points = requirement[1]
        else:
            target = at(bases[t - 1], weights[t - 1], requirement[t]) * WEAPON_STEP / 100
            points = requirement[t]
        if not spell:
            guess = round(weight * WEAPON_SCALING[t] / 100)
            bases[t] = min(range(1, damage * 3), key=lambda b: abs(at(b, guess, points) - target))
        weights[t] = min(range(weight * 10), key=lambda w: abs(at(bases[t], w, points) - target))
    return bases, weights


# What a player who puts GROWTH_POINTS_PER_LEVEL points a level into the weapon's
# stats deals at level 30 compared with level 1, from the weapon's scaling alone
# (decided 2026-10-30, docs/design/progression.md): the growth of a soldier's Health
# (a brigand's 120 plus health_per_level a level, x6.3) less a tenth, since gear
# (upgrade levels, gems, tiers) evolves too. Everything a character deals scales
# through Power, so this one number sets attacks and typed Skills alike.
MAX_LEVEL = _rule("max_level", RULES_TEXT)
HEALTH_PER_LEVEL = _rule("health_per_level", RULES_TEXT)
SOLDIER_BASE_HEALTH = 120
PLAYER_SHARE_PERCENT = 90
GROWTH_POINTS_PER_LEVEL = 4
START_POINTS = 6


def _eff(points):
    return old_effective_milli(round(points)) / 1000


def _bonus(weight, points, stats, two_handed):
    """The damage bonus (as a fraction) of `points` in each of `stats` stats at `weight`."""
    b = _eff(points) * weight * stats / 10000
    return b * TWO_HANDED / 100 if two_handed else b


def _growth_target():
    mob = (SOLDIER_BASE_HEALTH + HEALTH_PER_LEVEL * (MAX_LEVEL - 1)) / SOLDIER_BASE_HEALTH
    return mob * PLAYER_SHARE_PERCENT / 100


def _bisect(f, lo, hi):
    """The x in [lo, hi] where the increasing f(x) crosses 0."""
    for _ in range(80):
        mid = (lo + hi) / 2
        if f(mid) < 0:
            lo = mid
        else:
            hi = mid
    return (lo + hi) / 2


def curve_ladder(damage, weight, two_handed, flat_bonus, percents, stats, requirement, spell):
    """Base damage and scaling weight per tier so that a player's damage grows
    like a soldier's Health (GROWTH_POINTS_PER_LEVEL points a level): one scaling
    weight for every tier of a weapon, the base growing a step a tier (the
    base alone makes the step, solved from the points that tier needs); a
    spell weapon's base is unused, so its weight grows a step a tier instead.
    Level 1's damage stays what the old ladder gave. Returns (bases, weights)
    for the four tiers."""
    step = WEAPON_STEP / 100
    n = stats
    p0 = requirement[0]
    p30 = (START_POINTS + GROWTH_POINTS_PER_LEVEL * (MAX_LEVEL - 1)) / n
    target = _growth_target()

    def flat(points):
        return _eff(points) * MELEE_FLAT / 1000 if flat_bonus else 0

    if spell:
        def weights_for(w2):
            w = [0.0, w2, 0, 0]
            e1 = _eff(requirement[1]) * n * (TWO_HANDED / 100 if two_handed else 1) / 10000
            w[0] = ((1 + e1 * w2) / step - 1) / e1
            for t in (2, 3):
                e = _eff(requirement[t]) * n * (TWO_HANDED / 100 if two_handed else 1) / 10000
                w[t] = ((1 + e * w[t - 1]) * step - 1) / e
            return w

        def ratio(w2):
            w = weights_for(w2)
            return ((damage + flat(p30)) * (1 + _bonus(w[3], p30, n, two_handed))
                    / ((damage + flat(p0)) * (1 + _bonus(w[0], p0, n, two_handed))) - target)
        w = weights_for(_bisect(ratio, 1, 3000))
        return [damage] * 4, [round(x) for x in w]
    old_b, old_w = weapon_ladder(damage, weight, two_handed, flat_bonus, percents, stats, requirement, False)
    d1 = (old_b[0] + flat(p0)) * (1 + _bonus(old_w[0], p0, n, two_handed))

    def bases_for(w):
        b = [d1 / (1 + _bonus(w, p0, n, two_handed)) - flat(p0), 0, 0, 0]
        for t in (1, 2, 3):
            b[t] = step * b[t - 1] + (step - 1) * flat(requirement[t])
        return b

    def ratio(w):
        b = bases_for(w)
        return (b[3] + flat(p30)) * (1 + _bonus(w, p30, n, two_handed)) / d1 - target
    w = _bisect(ratio, 1, 3000)
    bases = [max(1, round(x)) for x in bases_for(w)]
    # Without the old flat melee bonus a small base can round to the tier below's: each tier
    # keeps at least one point more (the weight below takes up the difference).
    for t in (1, 2, 3):
        bases[t] = max(bases[t], bases[t - 1] + 1)
    weights = [round(w)] * 4

    def hit_of(t, weight, points):
        return hit(bases[t], weight, points, two_handed, flat_bonus, percents, n)
    # Whole-point bases miss the step by a few percent: the weight takes up the difference,
    # counted on the attacks' whole-point damage like the tier test.
    for t, below in ((0, None), (2, 1), (3, 2)):
        points = requirement[1] if below is None else requirement[t]
        goal = hit_of(1, weights[1], points) / step if below is None else hit_of(below, weights[below], points) * step
        weights[t] = min(range(1, 5000), key=lambda x, t=t, points=points, goal=goal: abs(hit_of(t, x, points) - goal))
    return bases, weights


# --- The trinity rework (2026-11-26): the school stat, not per-weapon weights, grows damage ---

# Each archetype's weapons all share one school (WeaponData.School): hybrids keep their Combo and Unique in one.
SCHOOLS = {"barbarian": 0, "crusader": 0, "druid": 0, "gladiator": 0,
           "ranger": 1, "assassin": 1, "monk": 1,
           "wizard": 2, "scholar": 2, "cleric": 3}
# The caster weapons carry Spell power (docs/design/roles-and-stats.md): staff, wand, sceptre, tome, scroll.
CASTER_FAMILIES = ("staff", "wand", "last_rite_sceptre", "codex_of_ages", "litany_scroll")
# The Skill damage a tier's Spell power is solved on (the middle of the Magic and Holy Skills' own damage).
SPELL_REFERENCE = 10


def school_mult(points, hybrid):
    """The permille factor of `points` in total (all of a hybrid's two stats together): the pure rate, or the
    hybrid's base and rate (StatRules.action_permille)."""
    if hybrid:
        return (1000 + effective_milli(points) * HYBRID_RATE // 1000) * HYBRID_BASE // 100
    return 1000 + effective_milli(points) * SCHOOL_RATE // 1000


def school_hit(damage, points, percents, hybrid=False):
    """The light, medium and heavy attacks' damage (x1000) added up for a wielder with `points` in the school stat
    (`points` in all, for a hybrid's two): each attack's base grown by the action's factor (CombatSim._hit_damage_base_milli)."""
    mult = school_mult(points, hybrid)
    return sum((damage * pct + 50) // 100 * 1000 * mult // 1000 for pct in percents)


# The stat points (all combat stats together) a character typically has when it wields each tier: level 1's 6, then
# the points a character of the tier's requirement has grown into, up to a level 30 preset's 160 or so. The new
# bases and Spell power are solved to deal what the old model dealt at these points (Proposed; the check is the
# calibration table, docs/content/trinity-stats-calibration.md).
TYPICAL_POINTS = [6, 50, 105, 160]
# The old Strength Increase of Combo and Unique damage (tenths of a percent per effective point), frozen like TWO_HANDED.
OLD_STRENGTH_TENTHS = 5


# Each archetype's last correction (percent of the base at tier 4; 0 at tier 1, a third and two thirds between): the level 30
# presets spend their Speed points on their main stat now and some keep more points than the typical 160, so the
# solved bases are trimmed until the presets' Combo hits land near today's (docs/content/trinity-stats-calibration.md).
# A trim on top of the archetype's for a family whose level 30 preset's Combo hit sat off the old number
# (trinity step 2 calibration, docs/content/trinity-stats-calibration.md): the weapons of one archetype differ in
# how much of their old damage came from the Strength Combo bonus and from the second stat of a hybrid.
FAMILY_FIT = {"war_hammer": 90, "wand": 50, "kestrel_knives": 20, "penitent_lash": 89, "colosseum_halberd": 95, "dawnbreaker": 100, "elderthorn_spear": 95, "gloamfrost_spellblade": 80, "codex_of_ages": 95, "windreaper": 90, "greatmaul": 105, "staff": 80, "galewing_recurve": 20, "last_rite_sceptre": 75, "bloodsand_axe": 99, "censer_flail": 101, "thornroot_cudgel": 95, "rimeblood_kris": 95, "litany_scroll": 105, "dawnfist_wraps": 90}
ARCHETYPE_FIT = {"barbarian": 100, "wizard": 88, "cleric": 94, "ranger": 80, "crusader": 105, "gladiator": 87,
                 "monk": 83, "scholar": 90, "druid": 100, "assassin": 78}


def school_bases(old_bases, old_weights, two_handed, flat_bonus, percents, stats_list, requirement, archetype, family="", hybrid=False):
    """The base damage per tier that deals, with the points a character of the tier typically has spread over the
    archetype's stats, what the old model dealt there (its weights on every stat and Strength's Combo bonus),
    when only the school stat grows it now. A pure archetype comes out near the old bases; a hybrid, whose
    second stat no longer counts, gets a higher base."""
    n = len(stats_list)
    out = []
    for t in range(4):
        q = max(TYPICAL_POINTS[t] // n, 1)
        qs = q * n if hybrid else q  # a hybrid's two stats add up
        target = hit(old_bases[t], old_weights[t], q, two_handed, flat_bonus, percents, n)
        if "strength" in stats_list:
            target = target * (1000 + old_effective_milli(q) * OLD_STRENGTH_TENTHS // 1000) // 1000
        fit = 100 + (ARCHETYPE_FIT[archetype] - 100) * t // 3
        target = target * fit // 100 * (100 + (FAMILY_FIT.get(family, 100) - 100) * (15, 100, 100, 100)[t] // 100) // 100
        out.append(min(range(1, 600), key=lambda b: abs(school_hit(b, qs, percents, hybrid) - target)))
    for t in (1, 2, 3):
        out[t] = max(out[t], out[t - 1] + 1)
    return out


def spell_powers(old_weights, two_handed, stats, requirement, hybrid=False):
    """A weapon's Spell power per tier: what lifts SPELL_REFERENCE damage of a Skill to what the old weights gave it
    at the tier's typical points, once the school stat's rate grows it."""
    out = []
    for t in range(4):
        q = max(TYPICAL_POINTS[t] // stats, 1)
        old_mult = 1 + _bonus(old_weights[t], q, stats, two_handed)
        new_mult = school_mult(q * stats if hybrid else q, hybrid) / 1000
        out.append(max(1, round(SPELL_REFERENCE * (old_mult / new_mult - 1))))
    for t in (1, 2, 3):
        out[t] = max(out[t], out[t - 1] + 1)
    return out


def _set(text, name, value, after):
    """Sets `name = value` in a resource's [resource] section, adding it after
    the line `after` if missing."""
    if re.search(r"^%s = " % name, text, re.M):
        return re.sub(r"^%s = .*$" % name, "%s = %s" % (name, value), text, count=1, flags=re.M)
    return re.sub(r"^(%s = .*)$" % after, r"\g<1>\n%s = %s" % (name, value), text, count=1, flags=re.M)


# Trinity step 4b (2026-11-27): the Hammer, Axe, Flail and Club families come with a shield attached. Y blocks (the
# shared guard) and the shield is drawn from `shield_look`: the Round Shield's tiers for the Strength fighters, a holy
# shield for the Crusader's Flail and a bark shield for the Druid's Club (art/weapons/<id>/).
SHIELD_FAMILIES = {"war_hammer", "bloodsand_axe", "censer_flail", "thornroot_cudgel"}
SHIELD_LOOKS = {"barbarian": ["hide_shield", "round_shield", "bloodbear_shield", "jotun_bulwark"],
                "gladiator": ["hide_shield", "round_shield", "bloodbear_shield", "jotun_bulwark"],
                "crusader": ["holy_shield"] * 4, "druid": ["bark_shield"] * 4}
GUARD = "res://data/weapons/shield_guard/guard.tres"


def _shield(text, archetype, tier):
    """`text` of a shield weapon with its shield flag, look and Block."""
    if 'path="%s"' % GUARD not in text:
        text = re.sub(r'^(\[ext_resource type="Script" path="res://scripts/sim/weapon_data.gd" id="[^"]+"\])$',
                      lambda m: m.group(1) + '\n[ext_resource type="Resource" path="%s" id="shield_guard"]' % GUARD,
                      text, count=1, flags=re.M)
    text = _set(text, "shield", "true", "tier")
    text = _set(text, "shield_look", '&"%s"' % SHIELD_LOOKS[archetype][tier - 1], "shield")
    return _set(text, "defense", 'ExtResource("shield_guard")', "shield_look")


SCALING_STATS = r"^(strength|intelligence|dexterity|spirit) = (\d+)$"


def weapons(spec_name, spec, requirement_main):
    out = []
    for family, others in spec["weapons"]:
        requirement = requirement_main
        path = "data/weapons/%s/%s.tres" % (family, family)
        text = open(os.path.join(ROOT, path)).read()
        source = json.load(open(TIER_2_SOURCE)) if os.path.exists(TIER_2_SOURCE) else {}
        if family not in source:
            source[family] = {"damage": int(_field(text, "damage")),
                              "scaling": {k: int(v) for k, v in re.findall(SCALING_STATS, text, re.M)}}
            json.dump(source, open(TIER_2_SOURCE, "w"), indent=1, sort_keys=True)
        damage = source[family]["damage"]
        scaling = source[family]["scaling"]
        weight = max(scaling.values())
        main = [k for k, v in scaling.items() if v == weight]
        two_handed = _field(text, "two_handed") == "true"
        flat_bonus = _field(text, "melee") == "true" and "strength" in main
        spell = _field(text, "magic") == "true" or _field(text, "holy") == "true"
        percents = []
        # The chain's three hits (the Unique is not counted); a weapon that never attacks (a
        # Buckler, since the combat rework) is solved on one notional hit of its base damage.
        for move in ("light_attack", "medium_attack", "heavy_attack"):
            found = re.search(r'^%s = ExtResource\("([^"]+)"\)' % move, text, re.M)
            if not found:
                continue
            ref = found.group(1)
            move_path = re.search(r'path="res://([^"]+)" id="%s"' % re.escape(ref), text).group(1)
            percents.append(int(_field(open(os.path.join(ROOT, move_path)).read(), "damage_percent", "100")))
        school = SCHOOLS[spec_name]
        powers = [0, 0, 0, 0]
        if percents:
            ladder = curve_ladder
            bases, weights = ladder(damage, weight, two_handed, flat_bonus, percents, len(main), requirement, spell)
            if ladder is curve_ladder:
                # The old weights and bases still give each tier's strength; the new bases (one rate for every
                # weapon) deal the same at the requirement. Spell power takes the spells' share.
                old_weights = weights
                hybrid = sum(_field(text, k) == "true" for k in ("melee", "ranged", "magic", "holy")) == 2
                bases = school_bases(bases, old_weights, two_handed, flat_bonus, percents, spec["stats"], requirement, spec_name, family, hybrid)
        else:  # no attack to solve a step on: the other tiers' files stay as they are
            bases, weights = [damage] * 4, [weight] * 4
        if family in SHARED_DAMAGE and percents:
            bases = SHARED_DAMAGE[family]
        powers = SPELL_POWER.get(spec_name, [0, 0, 0, 0])
        weapon_weights = WEAPON_WEIGHT_SHIELD if spec_name in SHIELD_CLASSES else WEAPON_WEIGHT_OTHER
        names = [others[0], (family, _field(text, "display_name").strip('"')), others[1], others[2]]
        for t, (wid, name) in enumerate(names):
            path = "data/weapons/%s/%s.tres" % (family, wid)
            if not percents and t != 1:  # kept as it is
                kept = _set(open(os.path.join(ROOT, path)).read(), "requirement", requirement[t], "damage")
                kept = _set(kept, "school", school, "tier")
                kept = re.sub(r"^spell_power = .*\n", "", kept, flags=re.M)
                if powers[t]:
                    kept = _set(kept, "spell_power", powers[t], "school")
                kept = _set(kept, "weight", weapon_weights[t], "school")
                out.append((path, kept, t + 1, wid))
                continue
            w = _set(text, "requirement", requirement[t], "damage")
            w = _set(w, "tier", t + 1, "requirement")
            if t == 1 and percents and ladder is curve_ladder:
                w = _set(w, "damage", bases[1], "id")
                w = re.sub(SCALING_STATS, lambda m: "%s = %d" % (m.group(1), round(scaling[m.group(1)] * weights[1] / weight)),
                           w, flags=re.M)
            if t != 1:
                w = _set(w, "id", '&"%s"' % wid, "script")
                w = _set(w, "family", '&"%s"' % family, "tier")
                w = _set(w, "display_name", '"%s"' % name, "requirement")
                w = _set(w, "damage", bases[t], "id")
                # Every stat of the scaling grows alike (a Wand's Dexterity share too).
                w = re.sub(SCALING_STATS, lambda m: "%s = %d" % (m.group(1), round(scaling[m.group(1)] * weights[t] / weight)),
                           w, flags=re.M)
            w = _set(w, "school", school, "tier")
            w = re.sub(r"^spell_power = .*\n", "", w, flags=re.M)
            if powers[t]:
                w = _set(w, "spell_power", powers[t], "school")
            w = _set(w, "weight", weapon_weights[t], "school")
            if family in SHIELD_FAMILIES:
                w = _shield(w, spec_name, t + 1)
            out.append((path, w, t + 1, wid))
    return out


# --- Armor ---

def _tier_2_pieces(folder):
    """The existing tier 2 set: (path, text) per slot."""
    pieces = [None] * 4
    base = os.path.join(ROOT, "data/armor", folder)
    for f in sorted(os.listdir(base)):
        if f.endswith(".tres"):
            text = open(os.path.join(base, f)).read()
            pieces[int(_field(text, "slot"))] = ("data/armor/%s/%s" % (folder, f), text)
    return pieces


def armor(spec, requirement, cut=""):
    """Every tier's set. Tier 2's pieces are kept (ids, names, values and
    art); tier 1's totals are 100 / 125 of them, the other tiers' grow from
    tier 1's. Tier 1's weight is at most the carry capacity a level 1
    character has, and tier 2's follows it then (spread over the slots
    again)."""
    tier_2 = [p for p in spec["sets"] if p[1] is None][0][0]
    old = _tier_2_pieces(tier_2)
    totals = {k: sum(int(_field(text, k, "0")) for _, text in old) for k in ARMOR_STATS}
    totals = {k: v for k, v in totals.items() if v}
    weight_2 = sum(int(_field(text, "weight", "0")) for _, text in old)
    first = {k: round(v * ARMOR_VALUES[0] / ARMOR_VALUES[1]) for k, v in totals.items()}
    first_weight = min(round(weight_2 * ARMOR_WEIGHT[0] / ARMOR_WEIGHT[1]), TIER_1_MAX_WEIGHT)
    out = []
    for t, (folder, pieces) in enumerate(spec["sets"]):
        if t == 1:
            values = None
            weight = weight_2 if first_weight < TIER_1_MAX_WEIGHT else round(first_weight * ARMOR_WEIGHT[1] / 100)
        else:
            values = {k: split(round(v * ARMOR_VALUES[t] / ARMOR_VALUES[0])) for k, v in first.items()}
            if "health_percent" in totals:
                table = HEALTH_PERCENT_PURE if totals["health_percent"] >= HEALTH_PERCENT_PURE[1] else HEALTH_PERCENT_HYBRID
                values["health_percent"] = split(table[t])
            weight = round(first_weight * ARMOR_WEIGHT[t] / ARMOR_WEIGHT[0])
        weights = split(weight)
        for slot in range(4):
            if pieces is None:
                path, text = old[slot]
                kept = "requirement|tier|scaling|cut" + ("" if weight == weight_2 else "|weight")
                lines = [l for l in text.rstrip("\n").split("\n") if not re.match(r"^(%s) = " % kept, l)]
                pid = _field(text, "id").split('"')[1]
            else:
                pid, name = pieces[slot]
                path = "data/armor/%s/%s.tres" % (folder, pid)
                lines = ['[gd_resource type="Resource" script_class="ArmorData" format=3]', "",
                         '[ext_resource type="Script" path="res://scripts/sim/armor_data.gd" id="1_script"]', "",
                         "[resource]", 'script = ExtResource("1_script")', 'id = &"%s"' % pid,
                         'display_name = "%s"' % name, "slot = %d" % slot, "rarity = 0",
                         "armor_type = %d" % spec["armor_type"]]
            lines += ["requirement = %d" % requirement[t], "tier = %d" % (t + 1)]
            if cut:
                lines.append('cut = &"%s"' % cut)
            for k in ARMOR_STATS:
                if values and k in values:
                    lines.append("%s = %d" % (k, values[k][slot]))
            if values or weight != weight_2:
                lines.append("weight = %d" % weights[slot])
            lines.append("scaling = %d" % ARMOR_SCALING)
            out.append((path, "\n".join(lines) + "\n", t + 1, pid))
    return out


def default_cut(archetype):
    """The class's default cut (tools/data/cuts.json, written into data/loot/cut_table.tres by gen_cuts.py): what its
    armor pieces carry in their data files (docs/content/gear-cuts-spec.md)."""
    for c in json.load(open(os.path.join(ROOT, "tools/data/cuts.json")))["cuts"]:
        if c["archetype"] == archetype and c.get("default"):
            return c["id"]
    return ""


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


def move_scale(family):
    """The factor on a family's Combo and Unique damage_percent: old / new damage averaged over the tiers."""
    old, new = OLD_DAMAGE[family], SHARED_DAMAGE[family]
    return sum(o / n for o, n in zip(old, new)) / 4


def rescale_moves():
    """The families that took another's damage ladder keep what their Combo and Unique deal: each move's
    damage_percent is the original (kept in the source json, so a second run changes nothing) times move_scale."""
    source = json.load(open(TIER_2_SOURCE))
    kept = source.setdefault("_moves", {})
    for family in OLD_DAMAGE:
        folder = os.path.join(ROOT, "data/weapons", MOVE_FOLDER.get(family, family))
        scale = move_scale(family)
        for name in sorted(os.listdir(folder)):
            if not name.endswith(".tres") or "projectile" in name:
                continue
            if name not in ("light.tres", "medium.tres", "heavy.tres") and not name.startswith(family + "_"):
                continue
            path = os.path.join(folder, name)
            text = open(path).read()
            if not re.search(r"^damage_percent = \d+$", text, re.M):
                continue
            key = os.path.relpath(path, ROOT)
            kept.setdefault(key, int(_field(text, "damage_percent")))
            value = max(1, round(kept[key] * scale))
            open(path, "w").write(_set(text, "damage_percent", value, "damage"))
    json.dump(source, open(TIER_2_SOURCE, "w"), indent=1, sort_keys=True)


def main():
    items = []
    by_archetype = {}
    for name, spec in ARCHETYPES.items():
        requirement = [r // len(spec["stats"]) for r in REQUIREMENT]
        mine = [i + ("weapons",) for i in weapons(name, spec, requirement)]
        mine += [i + ("armor",) for i in armor(spec, requirement, default_cut(name))]
        by_archetype[name] = mine
        items += mine
    for path, text, _, _, _ in items:
        full = os.path.join(ROOT, path)
        os.makedirs(os.path.dirname(full), exist_ok=True)
        open(full, "w").write(text)
    rescale_moves()
    add_to_catalog(items)
    write_pool(by_archetype)
    print("Wrote %d tiered weapons and armor pieces for %s" % (len(items), ", ".join(ARCHETYPES)))


if __name__ == "__main__":
    main()
