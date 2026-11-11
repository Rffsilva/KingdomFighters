#!/usr/bin/env python3
"""Writes data/quests.json: the Kingdom quest chain (docs/design/quests.md).

Main quests are an ordered chain, each taken by itself when the one before it finishes (2026-11-11);
side quests are taken at the Helper and never block it. Every quest is
playable alone and offline: there are no quests that need other players. A goal is (kind, key, target):
see scripts/game/quest_book.gd for what each kind measures. Rewards are modest
(Proposed): gold and jewels [Power, Chance, Chaos] into the account chest.
"""
import json
import os

CHAPTERS = [
    ("welcome", "Welcome"),
    ("first_descent", "The first descent"),
    ("road_out", "The road out"),
    ("forge", "Attributes and the forge"),
    ("skills", "Skills and the Bank"),
    ("arena", "Survive"),
    ("graveyard", "The Graveyard (levels 6 to 10)"),
    ("warcamp", "The Warcamp (levels 11 to 15)"),
    ("trolls", "The Troll Caverns (levels 16 to 20)"),
    ("ember", "The Ember Forge (levels 21 to 25)"),
    ("roost", "The Dragon's Roost (levels 26 to 30)"),
    ("legend", "Maxed out"),
    ("tutorials", "Fight tutorials (optional)"),
    ("gem_craft", "Attributes (side questline)"),
    ("gear_evolve", "Evolve your gear (side questline)"),
    ("open_world", "The Open World (side quests)"),
]

M = []  # main chain
S = []  # side quests


def q(into, chapter, id_, title, text, hint, goal, key, target, gold, jewels=(0, 0, 0)):
    into.append({"id": id_, "chapter": chapter, "title": title, "text": text, "hint": hint,
                 "goal": goal, "key": key, "target": target, "gold": gold, "jewels": list(jewels),
                 "side": into is S})


# --- Welcome ---
q(M, "welcome", "meet_helper", "Meet the Helper",
  "The Helper, west of where you arrive and just below the keep wall, teaches the fighting, walks you through the Kingdom and hands out side quests. Go and say hello.",
  "The Helper, west of where you arrive, below the keep wall.", "flag", "met_helper", 1, 25)
q(M, "welcome", "tour", "Walk the Kingdom",
  "Take the Kingdom tour: the Helper walks you past every place in the castle.",
  "Talk to the Helper and pick Kingdom.", "tour", "", 1, 50)
q(M, "welcome", "visit_armory", "Open the Armory",
  "The Armory holds your gear and picks your weapons and Skills. Have a look at what you carry.",
  "The chest by the keep's west wall.", "flag", "visit_armory", 1, 50)
q(M, "welcome", "visit_pen", "Try your kit in the pen",
  "Step into the training pen and hit the dummy with your Combo, your Unique and your Skills.",
  "The fenced pen in the courtyard.", "flag", "visit_pen", 1, 50)

# --- The first descent ---
q(M, "first_descent", "crypt_1", "Into the Crypt",
  "Clear floor 1 of the Crypt, the goblins' dungeon.",
  "Speak to the Gatekeeper in the gate hall (the Dungeon door).", "floors", "crypt", 1, 100, (2, 0, 0))
q(M, "first_descent", "first_loot", "Your first loot",
  "Leave a dungeon through its exit gate: the loot you earned lands in the Armory.",
  "The exit gate opens in the last room once its guard is dead.", "armory", "", 1, 100)
q(M, "first_descent", "level_2", "Level 2",
  "Fights give XP. Reach level 2.", "Dungeon kills and the exit gate, or Survivor mode.", "level", "", 2, 100)
q(M, "first_descent", "spend_level_2", "Spend your level",
  "A level waits for you at the Trainer: spend its 6 stat points.",
  "The Trainer's rack in the courtyard.", "spent", "", 2, 100)
q(M, "first_descent", "crypt_2", "The Crypt, floor 2",
  "Clear floor 2 of the Crypt. It ends with an Elite.", "The Gatekeeper.", "floors", "crypt", 2, 150)
q(M, "first_descent", "crypt_3", "The goblin boss",
  "Clear floor 3 of the Crypt and beat its boss. Bosses are slow and hit hard: read their telegraphs.",
  "The Gatekeeper.", "floors", "crypt", 3, 250, (3, 0, 0))

# --- The road out (the Open World joins the main chain, 2026-11-11; the ids and rewards stay from the side
# questline, so a character that finished them keeps them done). Counted by world.gd and WorldRun. ---
q(M, "road_out", "world_1", "The road out",
  "Take the big gate in the south wall: an outing into the goblins' lands, the Scrapmoor, with no timer. Interact at the outpost's waypoint brings you home.",
  "The big gate in the south wall.", "flag", "world_outings", 1, 50, (1, 0, 0))
q(M, "road_out", "world_2", "Camp chests",
  "Wake a camp, win, and open its chest with Interact. Open three chests over your outings.",
  "The south gate.", "flag", "world_chests", 3, 100, (1, 0, 0))
q(M, "road_out", "world_5", "Light a brazier",
  "Beat a field boss in its yard. Its brazier burns at the outpost.",
  "The south gate.", "world_bosses", "", 1, 150, (1, 0, 0))

# --- Gems and the forge ---
q(M, "forge", "first_attribute", "A piece with an attribute",
  "Uncommon and Rare gear comes with attributes that set it apart from the plain white pieces. Have one piece of gear with an attribute.",
  "Dungeon chests drop them; look in the Armory.", "geared", "", 1, 150)
q(M, "forge", "three_geared", "Three pieces with attributes",
  "Have attributes on three pieces of gear (worn, in the Armory or in the Bank).",
  "Rarer gear has more attributes.", "geared", "", 3, 200)
q(M, "forge", "visit_blacksmith", "Meet the Celestial Blacksmith",
  "The Blacksmith spends jewels to raise a piece's upgrade level: each level Increases everything the piece gives by 5%.",
  "The counter on the far side of the forge, in the crafting quarter.", "flag", "visit_blacksmith", 1, 50)
q(M, "forge", "plus_1", "Your first +1",
  "Raise a piece of gear to +1 with a Jewel of Power. Levels to +5 never fail.",
  "The Blacksmith, Upgrade tab.", "gear_level", "", 1, 150, (2, 0, 0))
q(M, "forge", "plus_5", "A piece at +5",
  "Raise one piece to +5.", "Jewels of Power come from chests.", "gear_level", "", 5, 250, (3, 0, 0))

# --- Skills and the Bank ---
q(M, "skills", "level_3", "Level 3",
  "Every level gives 6 stat points to spend at the Trainer. Reach level 3.", "Dungeons and Survivor mode.",
  "level", "", 3, 100)
# (The id stays from the Skill upgrade quest it replaced, 2026-11-03.)
q(M, "skills", "first_upgrade", "Shape your Super",
  "Change your Super's modifiers: each Super has 6, the first one free, each further one a bar more and harder hitting.",
  "The Armory's Skills tab, on the Super slot.", "flag", "super_mod_set", 1, 150)
q(M, "skills", "visit_bank", "Meet the Kingdom Bank",
  "The Bank stores 200 pieces, kept in the Kingdom and shared with friends in an Online Kingdom.",
  "The stone strongroom by the road south of the well.", "flag", "visit_bank", 1, 50)
q(M, "skills", "bank_piece", "Put a piece away",
  "Move a piece you don't wear from the Armory to the Bank, to make room.",
  "The Armory's Bank button or the Bank itself.", "bank", "", 1, 100)

# --- Survive (the Arena door became the Survive door into Survivor mode, 2026-11-01) ---
# The quest ids stay, so a character that finished them keeps them done.
q(M, "arena", "arena_1", "Hold out",
  "Last 2 minutes in a Survivor mode run.", "The Survive door, in the keep's wall.",
  "flag", "survivors_best_seconds", 120, 150)
q(M, "arena", "arena_3", "The first boss",
  "Last 5 minutes in one run: past the end of the first act and its boss.",
  "A run of 5 minutes or more also brings loot home.", "flag", "survivors_best_seconds", 300, 250, (2, 0, 0))
q(M, "arena", "level_5", "Level 5", "Reach level 5.", "Survivor mode and the Crypt both give XP.", "level", "", 5, 150)
q(M, "arena", "arena_6", "Two acts",
  "Last 7 minutes in one run: the second act and its boss.", "Dash and parry the bosses.",
  "flag", "survivors_best_seconds", 420, 400, (0, 1, 0))

# --- The Graveyard ---
q(M, "graveyard", "level_6", "Level 6", "Reach level 6. The Graveyard is recommended from here.", "",
  "level", "", 6, 150)
q(M, "graveyard", "full_tree", "A full gauge",
  "Carry three modifiers on your Super: it costs the whole gauge and hits much harder.",
  "The Armory's Skills tab, on the Super slot.", "mods", "", 3, 250)
q(M, "graveyard", "graveyard_1", "Into the Graveyard",
  "Clear floor 1 of the Graveyard, the skeletons' dungeon. Skeletons rise again unless a hit breaks their bones.",
  "The Gatekeeper opens it once the Crypt's boss is beaten.", "floors", "graveyard", 1, 200)
q(M, "graveyard", "tier_2", "Tier 2 gear",
  "Wear a tier 2 weapon and tier 2 armor on every slot. A tier needs points in your stat: 30 for tier 2.",
  "Gear comes home from dungeons and Survivor runs; the Armory lets you wear what you qualify for.", "worn_tier", "", 2, 300)
q(M, "graveyard", "graveyard_2", "The Graveyard, floor 2", "Clear floor 2 of the Graveyard.", "The Gatekeeper.",
  "floors", "graveyard", 2, 250)
q(M, "graveyard", "graveyard_3", "The Bone King, the Lich or the Grave Knight",
  "Clear floor 3 of the Graveyard and beat its boss.", "The Gatekeeper.", "floors", "graveyard", 3, 400, (3, 1, 0))
q(M, "graveyard", "level_10", "Level 10", "Reach level 10.", "", "level", "", 10, 200)
q(M, "graveyard", "geared_all", "Attributes on five pieces",
  "Have attributes on at least 5 pieces of gear.", "Uncommon and Rare gear has them.", "geared", "", 5, 300)
q(M, "graveyard", "world_6", "Boss hunter",
  "Beat four field bosses, in any lands. Four braziers in one land open the gate to its god.",
  "The south gate. The gate lets you pick the land.", "world_bosses", "", 4, 300, (0, 1, 0))
q(M, "graveyard", "world_7", "Break a god",
  "Light a land's four braziers, open its gate and beat its god. You take its title.",
  "The south gate.", "world_gods", "", 1, 400, (0, 0, 1))

# --- The Warcamp ---
q(M, "warcamp", "warcamp_1", "Into the Warcamp",
  "Clear floor 1 of the Warcamp, the orcs' dungeon (levels 11 to 15). Orcs hit hard when enraged.",
  "The Gatekeeper opens it once the Graveyard's boss is beaten.", "floors", "warcamp", 1, 300)
q(M, "warcamp", "tier_3", "Tier 3 gear",
  "Wear a tier 3 weapon and tier 3 armor on every slot. Tier 3 needs 60 points in your stat.", "",
  "worn_tier", "", 3, 500, (0, 1, 0))
q(M, "warcamp", "warcamp_2", "The Warcamp, floor 2", "Clear floor 2 of the Warcamp.", "The Gatekeeper.",
  "floors", "warcamp", 2, 350)
q(M, "warcamp", "warcamp_3", "Beat the orc boss", "Clear floor 3 of the Warcamp.", "The Gatekeeper.",
  "floors", "warcamp", 3, 500, (4, 1, 0))
q(M, "warcamp", "plus_9", "A piece at +9",
  "Raise one piece to +9. From +6 a failure drops it back to +6.", "Jewels of Chance come from chests.",
  "gear_level", "", 9, 500, (0, 3, 0))
q(M, "warcamp", "level_15", "Level 15", "Reach level 15.", "", "level", "", 15, 300)

# --- The Troll Caverns ---
q(M, "trolls", "trolls_1", "Into the Troll Caverns",
  "Clear floor 1 of the Troll Caverns (levels 16 to 20). Trolls regenerate: keep the pressure on.",
  "The Gatekeeper.", "floors", "troll_caverns", 1, 400)
q(M, "trolls", "tier_4", "Tier 4 gear",
  "Wear a tier 4 weapon and tier 4 armor on every slot. Tier 4 needs 90 points in your stat.", "",
  "worn_tier", "", 4, 800, (0, 1, 0))
q(M, "trolls", "trolls_2", "The Troll Caverns, floor 2", "Clear floor 2.", "The Gatekeeper.",
  "floors", "troll_caverns", 2, 450)
q(M, "trolls", "trolls_3", "Beat the troll boss", "Clear floor 3 of the Troll Caverns.", "The Gatekeeper.",
  "floors", "troll_caverns", 3, 600, (4, 2, 0))
q(M, "trolls", "level_20", "Level 20", "Reach level 20.", "", "level", "", 20, 400)
q(M, "trolls", "worn_gems", "Six attributes worn",
  "Wear attributes: 6 in total across the weapon and armor you wear.", "Rare gear has 2, Uncommon 1.",
  "worn_gems", "", 6, 500)

# --- The Ember Forge ---
q(M, "ember", "ember_1", "Into the Ember Forge",
  "Clear floor 1 of the Ember Forge (levels 21 to 25), the demons' dungeon.", "The Gatekeeper.",
  "floors", "ember_forge", 1, 500)
q(M, "ember", "worn_plus_5", "Everything at +5",
  "Raise your weapon and all 4 armor pieces to at least +5.", "The Blacksmith.", "worn_level", "", 5, 800, (0, 0, 0))
q(M, "ember", "ember_2", "The Ember Forge, floor 2", "Clear floor 2.", "The Gatekeeper.",
  "floors", "ember_forge", 2, 550)
q(M, "ember", "ember_3", "Beat the demon boss", "Clear floor 3 of the Ember Forge.", "The Gatekeeper.",
  "floors", "ember_forge", 3, 700, (4, 2, 1))
q(M, "ember", "level_25", "Level 25", "Reach level 25.", "", "level", "", 25, 500)
q(M, "ember", "plus_12", "A piece at +12",
  "Raise one piece to +12. From +10 a failure destroys the piece: extra jewels raise the odds.",
  "Jewels of Chaos come from chests, mostly from bosses.", "gear_level", "", 12, 1000, (0, 0, 2))

# --- The Dragon's Roost ---
q(M, "roost", "roost_1", "Into the Dragon's Roost",
  "Clear floor 1 of the Dragon's Roost (levels 26 to 30), the dragonkin's dungeon.", "The Gatekeeper.",
  "floors", "dragons_roost", 1, 600)
q(M, "roost", "roost_2", "The Dragon's Roost, floor 2", "Clear floor 2.", "The Gatekeeper.",
  "floors", "dragons_roost", 2, 650)
q(M, "roost", "roost_3", "Beat the dragon boss", "Clear floor 3 of the Dragon's Roost.", "The Gatekeeper.",
  "floors", "dragons_roost", 3, 900, (5, 2, 1))
q(M, "roost", "level_30", "Level 30", "Reach level 30, the peak.", "", "level", "", 30, 1000)
q(M, "roost", "spend_30", "Spend every level",
  "Spend all your stat points at the Trainer.", "The Trainer.", "spent", "", 30, 300)

# --- Maxed out ---
q(M, "legend", "worn_plus_9", "Everything at +9",
  "Raise your weapon and all 4 armor pieces to at least +9.", "The Blacksmith.", "worn_level", "", 9, 1500, (0, 3, 0))
q(M, "legend", "full_sockets", "A Rare kit",
  "Wear a Rare weapon and 4 Rare armor pieces: every one with its 2 attributes.", "Rare gear has 2 attributes.",
  "worn_full", "", 5, 1500)
q(M, "legend", "worn_plus_12", "Everything at +12",
  "Raise your weapon and all 4 armor pieces to +12: your gear is maxed out.", "The Blacksmith. It can destroy a piece.",
  "worn_level", "", 12, 3000, (0, 0, 3))

# --- Fight tutorials (optional side quests, one per difficulty) ---
q(S, "tutorials", "tutorial_beginner", "Learn to fight",
  "Finish the Beginner tutorial: moving, the Combo, the Unique, Stamina, the dodge and the parry.",
  "Talk to the Helper, west of where you arrive (or Battle, then Tutorial, in the main menu).", "tutorial", "0", 1, 50)
q(S, "tutorials", "tutorial_intermediate", "Links and cancels",
  "Finish the Intermediate tutorial: links, dash attacks, cancels, the shield block and your first Specials.",
  "The Helper.", "tutorial", "1", 1, 100)
q(S, "tutorials", "tutorial_advanced", "Supers, poise and statuses",
  "Finish the Advanced tutorial: Supers, the Super reversal, poise, the Barrier and status effects.", "The Helper.",
  "tutorial", "2", 1, 100)

# --- Attributes (side questline, all alone) ---
q(S, "gem_craft", "attributes_3", "Attributes I: three pieces",
  "Have attributes on 3 pieces of gear, in any place.", "Uncommon and Rare gear has them.",
  "geared", "", 3, 100)
q(S, "gem_craft", "worn_gems_10", "Attributes II: ten worn attributes",
  "Wear 10 attributes across your weapon and armor.", "Only Rare gear has 2 each: a Rare weapon and 4 Rare armor pieces.",
  "worn_gems", "", 10, 400, (0, 1, 0))

# --- Evolve your gear (side questline, all alone) ---
q(S, "gear_evolve", "upgrades_3", "Evolve I: three upgrades",
  "Raise your gear's upgrade level 3 times with the Celestial Blacksmith.", "The Blacksmith, Upgrade tab.",
  "flag", "upgrades_done", 3, 100, (1, 0, 0))
q(S, "gear_evolve", "evolve_plus_3", "Evolve II: a piece at +3",
  "Raise one piece to +3.", "Jewels of Power come from chests.", "gear_level", "", 3, 150)
q(S, "gear_evolve", "evolve_worn_3", "Evolve III: everything at +3",
  "Raise your weapon and all 4 armor pieces to at least +3.", "The Blacksmith.", "worn_level", "", 3, 250, (3, 0, 0))
q(S, "gear_evolve", "upgrade_failed", "Evolve IV: a failed jewel",
  "Lose a Jewel of Chance: from +6 a failure drops a piece back to +6. It happens to every smith.",
  "Try for +7 to +9 with a Jewel of Chance.", "flag", "upgrade_failed", 1, 200, (0, 1, 0))
q(S, "gear_evolve", "evolve_worn_7", "Evolve VI: everything at +7",
  "Raise your weapon and all 4 armor pieces to at least +7. From +7 your gear glints.", "The Blacksmith.",
  "worn_level", "", 7, 800, (0, 2, 0))
q(S, "gear_evolve", "evolve_plus_10", "Evolve VII: a piece at +10",
  "Raise one piece to +10. From +10 a failure can destroy it.", "Jewels of Chaos come from chests.",
  "gear_level", "", 10, 1000, (0, 0, 1))

# --- The Open World (side quests, all alone; counted by world.gd and WorldRun) ---
q(S, "open_world", "world_3", "Camp breaker",
  "Clear three camps in one outing.",
  "The south gate.", "flag", "world_camps_cleared", 3, 100)
q(S, "open_world", "world_4", "Take a bounty",
  "Finish a job from the bounty board at the outpost.",
  "The south gate, then the board.", "flag", "world_bounties", 1, 100, (0, 1, 0))
q(S, "open_world", "world_8", "Every land's god",
  "Beat the god of every land: goblins, skeletons, orcs, trolls, demons and dragonkin.",
  "The south gate. The Timeline Manager rewinds a yard if you want to do it again.", "world_gods", "", 6, 1000, (0, 0, 3))

out = {"chapters": [{"id": c, "name": n} for c, n in CHAPTERS], "quests": M + S}
path = os.path.join(os.path.dirname(__file__), "..", "data", "quests.json")
with open(path, "w") as f:
    json.dump(out, f, indent="\t")
    f.write("\n")
print("%d main quests, %d side quests" % (len(M), len(S)))
tg = sum(x["gold"] for x in M + S)
jw = [sum(x["jewels"][i] for x in M + S) for i in range(3)]
print("gold", tg, "jewels", jw)
