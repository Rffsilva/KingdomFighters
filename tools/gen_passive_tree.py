#!/usr/bin/env python3
"""Writes the castle's passive tree (docs/design/castle-management.md, section 5; numbers Proposed):

  python3 tools/gen_passive_tree.py     -> data/kingdom/passive_tree.tres (PassiveTreeConfig, scripts/sim/passive_tree_config.gd)

Five branches of five or six passives (the Kingdom's courtyard stops had levels until 2026-12-03: their perks live here now); per_rank is the percent (or seconds) one rank adds. Rank 5 is five times it.
"""
OUT = "data/kingdom/passive_tree.tres"
POINTS_PER_KINGDOM_LEVEL = 5   # points = this x (Kingdom level - 1), minus the ranks spent
GATE_RANKS = 3
OPEN_LEVEL = 30    # a level 30 character opens the Great Tree

# (id, name, ArtStyle colour property, mode it is for)
BRANCHES = [
    ("delver", "Delver", "mana", "Dungeons and the Deep"),
    ("wanderer", "Wanderer", "stamina", "The six lands"),
    ("survivor", "Survivor", "timing", "Survivor runs"),
    ("warlord", "Warlord", "health", "Battles and the realm"),
    ("artisan", "Artisan", "grace", "Blacksmith and Gambler"),
]
# (id, branch, name, per_rank, unit, text with {n} the amount at rank 5)
PASSIVES = [
    ("delver_rare", "delver", "Keen eye", 3, "percent", "Rare or better gear in chests"),
    ("delver_jewel", "delver", "Jewel hunter", 5, "percent", "Jewel drop chance"),
    ("delver_gold", "delver", "Deep pockets", 5, "percent", "Gold in chests"),
    ("delver_potion", "delver", "Pack mule", 4, "percent", "Goods in dungeon carts"),   # the id stays: a save may hold it
    ("delver_sand", "delver", "Sand scribe", 4, "percent", "Deep gold pay"),
    ("delver_study", "delver", "Eager pupil", 2, "percent", "XP for fighters under level 30"),   # was the Training yard
    ("wanderer_camp", "wanderer", "Camp raider", 5, "percent", "Gold in camp chests"),
    ("wanderer_renown", "wanderer", "Herald", 5, "percent", "Renown from field bosses and gods"),
    ("wanderer_unique", "wanderer", "Trophy hunter", 2, "percent", "A boss's unique drop chance"),
    ("wanderer_cart", "wanderer", "Caravan", 6, "percent", "Goods in carts"),
    ("wanderer_boss_jewel", "wanderer", "Hoard breaker", 5, "percent", "Jewel chance from field bosses"),
    ("survivor_coins", "survivor", "Coin purse", 6, "percent", "Coins in a run"),
    ("survivor_lump", "survivor", "Loot sack", 5, "percent", "The run's gold lump"),
    ("survivor_rarity", "survivor", "Lucky find", 3, "percent", "The chest's rarity roll"),
    ("survivor_quest", "survivor", "Quick study", 5, "percent", "Skill quest progress from a run"),
    ("survivor_chest", "survivor", "Early chest", 20, "seconds", "The chest comes sooner"),
    ("warlord_gold", "warlord", "Cheap recruits", 4, "percent", "Troops cheaper in gold"),
    ("warlord_food", "warlord", "Lean rations", 6, "percent", "Less Food to hire"),
    ("warlord_repair", "warlord", "Mason's pride", 8, "percent", "Gate repairs cheaper"),
    ("warlord_spoils", "warlord", "Plunder", 5, "percent", "Siege spoils"),
    ("warlord_fallen", "warlord", "Field surgeons", 4, "percent", "Of the fallen return after a won siege"),
    ("warlord_drill", "warlord", "Drill master", 4, "percent", "Weapon mastery earned"),   # was the School of arms
    ("artisan_success", "artisan", "Steady hand", 1, "percent", "Upgrade success on steps that can fail"),
    ("artisan_insure", "artisan", "Fair premium", 6, "percent", "Chaos insurance cheaper"),
    ("artisan_gamble", "artisan", "Gambler's luck", 3, "percent", "The Gambler's rarity roll"),
    ("artisan_price", "artisan", "Sweet talker", 4, "percent", "The Gambler cheaper"),
    ("artisan_salvage", "artisan", "Salvage", 10, "percent", "Of a failed upgrade's gold back"),
    ("artisan_vault", "artisan", "Deep vault", 8, "slots", "Shared Bank slots"),   # was the Vault
]


def q(s):
    return '"%s"' % s


def main():
    L = ['[gd_resource type="Resource" script_class="PassiveTreeConfig" load_steps=2 format=3]', "",
         '[ext_resource type="Script" path="res://scripts/sim/passive_tree_config.gd" id="1"]', "", "[resource]",
         'script = ExtResource("1")', "points_per_kingdom_level = %d" % POINTS_PER_KINGDOM_LEVEL, "gate_ranks = %d" % GATE_RANKS, "open_level = %d" % OPEN_LEVEL]
    b = ['{"id": %s, "name": %s, "color": %s, "mode": %s}' % (q(i), q(n), q(c), q(m)) for i, n, c, m in BRANCHES]
    L.append("branches = [\n" + ",\n".join(b) + "\n]")
    p = ['{"id": %s, "branch": %s, "name": %s, "per_rank": %d, "unit": %s, "text": %s}' % (q(i), q(br), q(n), v, q(u), q(t))
         for i, br, n, v, u, t in PASSIVES]
    L.append("passives = [\n" + ",\n".join(p) + "\n]")
    with open(OUT, "w") as f:
        f.write("\n".join(L) + "\n")
    print("wrote", OUT)


main()
