// The quest set of the new client (docs/design/quests.md, redone 2026-12-08): a short story that walks the core loop once, then optional
// lists by area. Data only: a quest is a goal kind, a key and a target (quests.ts measures them). Rewards are Proposed.
// Ids are new on purpose (none of the old chain's), so an old save starts the set from what the character already is.

export interface QuestDef {
  id: string;
  title: string;
  /** What to do, one or two sentences. */
  text: string;
  /** Where to go, one short line. */
  hint: string;
  goal: string;
  key?: string;
  target: number;
  gold: number;
  /** Jewels of Power, Chance, Chaos. */
  jewels?: [number, number, number];
  /** Renown for the Kingdom (the Kingdom and Friends lists). */
  renown?: number;
  /** The courtyard stop the guide arrow points at. */
  spot: string;
}
export interface QuestList { id: string; name: string; blurb: string; quests: QuestDef[] }

const q = (id: string, title: string, text: string, hint: string, goal: string, key: string, target: number, spot: string, gold: number, extra: Partial<QuestDef> = {}): QuestDef =>
  ({ id, title, text, hint, goal, key, target, spot, gold, ...extra });

/** The story: in order, each taken by itself when the one before it is done. */
export const STORY: QuestList = {
  id: "story", name: "Story", blurb: "The way into your Kingdom, one step at a time.",
  quests: [
    // The first fight (a new family starts on the Crypt's first floor)
    q("s_crypt_1", "The first floor", "Clear the first floor of the Crypt and open the chest at its end.", "The Gatekeeper sends you down.", "floors", "crypt", 1, "gatekeeper", 100),
    q("s_armory", "What you carry", "The chest's loot waits in the Armory. A better piece is put on for you; have a look.", "The Armory, by the keep's west wall.", "flag", "visit_armory", 1, "armory", 50),
    q("s_level_2", "Level 2", "Fights give XP. Reach level 2.", "Any floor at the Gatekeeper.", "level", "", 2, "gatekeeper", 100),
    q("s_trainer", "Spend your level", "A level gives stat points. Spend them at the Trainer with the + buttons.", "The Trainer's rack.", "spent", "", 2, "trainer", 100),
    q("s_crypt_boss", "The goblin boss", "Clear floor 3 of the Crypt. Its boss is slow and hits hard: step off the red ground.", "The Gatekeeper.", "floors", "crypt", 3, "gatekeeper", 250, { jewels: [2, 0, 0] }),
    // Your fighter
    q("s_book", "The Skill book", "Skills are learned by playing. The Skill book shows what each one asks of you.", "The lectern in the courtyard.", "flag", "visit_book", 1, "book", 50),
    q("s_skill_3", "A Skill that grows", "Skills level up as you use them. Bring one to level 3.", "Use your Skills on any floor.", "skill_level", "", 3, "gatekeeper", 150),
    q("s_plus_1", "Your first +1", "The Celestial Blacksmith makes a piece stronger with a Jewel of Power. Upgrade one to +1.", "The Celestial Blacksmith.", "gear_level", "", 1, "blacksmith", 150),
    q("s_survive", "Hold out", "Take the Survive door and last two minutes against the horde.", "The Warden at the sally port.", "flag", "survivors_best_seconds", 120, "arena", 150),
    // Your Kingdom
    q("s_work", "Work a yard", "Anyone can work for the Kingdom. Swing ten times at a work yard to fill its stores.", "The threshing floor, the woodyard or the stoneyard.", "flag", "work_strokes", 10, "work_farm", 100, { renown: 300 }),
    q("s_build", "Order a building", "Buildings are paid from the Kingdom's treasury and stores. Give gold at the Kingdom Bank, then order one at the builders' table; it rises on its own.", "The Kingdom Bank, then the builders' table in the great hall.", "flag", "orders_placed", 1, "table", 150, { renown: 300 }),
    q("s_throne", "The throne", "The throne shows your Kingdom's level, its Renown and its treasury. Everything you do adds to it.", "The throne in the great hall.", "flag", "visit_throne", 1, "throne", 50),
    q("s_herald", "The Herald's tower", "Friends join your Kingdom with one link. See where it is handed out.", "The Herald's tower.", "flag", "visit_online", 1, "online", 50),
    // Further out
    q("s_road", "The road out", "Take the big gate in the south wall into the open lands. No timer; the waypoint brings you home.", "The Open World gate.", "flag", "world_outings", 1, "open_world", 100),
    q("s_camp", "A camp chest", "Wake a camp out there, win, and open its chest.", "The Open World gate.", "flag", "world_chests", 1, "open_world", 150),
    q("s_level_6", "Level 6", "Reach level 6. The Graveyard waits below the Crypt.", "Any floor, the horde or the open lands.", "level", "", 6, "gatekeeper", 150),
    q("s_graveyard_1", "Into the Graveyard", "Clear floor 1 of the Graveyard.", "The Gatekeeper.", "floors", "graveyard", 1, "gatekeeper", 200),
    q("s_tier_2", "Tier 2 gear", "Wear tier 2 on every slot: weapon, helm, gloves, chest and pants.", "Graveyard chests drop it. The Armory wears it.", "worn_tier", "", 2, "armory", 300),
    q("s_graveyard_boss", "The Graveyard's master", "Clear floor 3 of the Graveyard and beat its boss.", "The Gatekeeper.", "floors", "graveyard", 3, "gatekeeper", 400, { jewels: [1, 1, 0] }),
    q("s_field_boss", "A field boss", "A field boss stands at the end of each road in the open lands. Bring one down.", "The Open World gate.", "world_bosses", "", 1, "open_world", 300),
    q("s_level_10", "Level 10", "Reach level 10. From here the lists in this log are yours to pick from.", "Anywhere there is a fight.", "level", "", 10, "gatekeeper", 300, { jewels: [1, 1, 1] }),
  ],
};

/** The lists: optional, any order, all open from the start. */
export const LISTS: QuestList[] = [
  { id: "kingdom", name: "Kingdom", blurb: "Grow the castle. These also pay Renown to the Kingdom.", quests: [
    q("k_level_2", "Kingdom level 2", "Renown from fights and work raises the Kingdom's level.", "The throne shows how far it is.", "kingdom_level", "", 2, "throne", 300, { renown: 1000 }),
    q("k_tree", "The Great Tree", "A Kingdom level gives points for the Great Tree. Spend one.", "The Great Tree in the keep.", "tree_spent", "", 1, "tree", 200, { renown: 500 }),
    q("k_work_100", "A day's work", "Swing a hundred times at the work yards.", "Any work yard.", "flag", "work_strokes", 100, "work_farm", 300, { renown: 1000 }),
    q("k_feast", "Eat at the long table", "The cook's pot feeds the hall. Eat a serving: your next run pays more.", "The long table by the hearth.", "flag", "feasts_eaten", 1, "feast", 150, { renown: 500 }),
    q("k_orders_5", "Five orders", "Order five buildings or levels at the builders' table.", "The builders' table.", "flag", "orders_placed", 5, "table", 400, { renown: 1500 }),
    q("k_keep_2", "A bigger Keep", "Raise the Keep to level 2. It opens more of the estate.", "The builders' table.", "building", "keep", 2, "table", 500, { renown: 1500 }),
    q("k_estate", "The estate", "Build an outbuilding on an estate plot.", "The builders' table.", "estate", "", 1, "table", 400, { renown: 1500 }),
    q("k_tree_10", "Ten passives", "Spend ten points in the Great Tree.", "The Great Tree.", "tree_spent", "", 10, "tree", 600, { renown: 2000 }),
    q("k_level_5", "Kingdom level 5", "Bring the Kingdom to level 5.", "Fight, work and build.", "kingdom_level", "", 5, "throne", 1000, { renown: 3000, jewels: [1, 1, 1] }),
  ] },
  { id: "friends", name: "Friends", blurb: "Things to do together. These also pay Renown to the Kingdom.", quests: [
    q("f_link", "Hand out the link", "Share your Kingdom's link with a friend. One click and they are in.", "The Herald's tower.", "flag", "friend_link", 1, "online", 100, { renown: 500 }),
    q("f_floor", "Down together", "Clear a dungeon floor with a friend in your party.", "Gather at the Gatekeeper.", "flag", "party_floors", 1, "gatekeeper", 300, { renown: 1500 }),
    q("f_work", "Many hands", "Work a yard while a friend is in the courtyard.", "Any work yard.", "flag", "party_work", 1, "work_farm", 200, { renown: 1000 }),
    q("f_floors_10", "Ten floors together", "Clear ten floors with friends.", "The Gatekeeper.", "flag", "party_floors", 10, "gatekeeper", 1000, { renown: 3000, jewels: [1, 1, 1] }),
  ] },
  { id: "dungeons", name: "Dungeons", blurb: "The four dungeons below the Graveyard, and the Deep.", quests: [
    q("d_warcamp", "The Warcamp", "Clear floor 3 of the Warcamp and beat the orc boss.", "The Gatekeeper.", "floors", "warcamp", 3, "gatekeeper", 500),
    q("d_trolls", "The Troll Caverns", "Clear floor 3 of the Troll Caverns.", "The Gatekeeper.", "floors", "troll_caverns", 3, "gatekeeper", 600),
    q("d_level_20", "Level 20", "Reach level 20.", "Anywhere there is a fight.", "level", "", 20, "gatekeeper", 400),
    q("d_ember", "The Ember Forge", "Clear floor 3 of the Ember Forge.", "The Gatekeeper.", "floors", "ember_forge", 3, "gatekeeper", 700),
    q("d_roost", "The Dragon's Roost", "Clear floor 3 of the Dragon's Roost.", "The Gatekeeper.", "floors", "dragons_roost", 3, "gatekeeper", 900, { jewels: [2, 1, 0] }),
    q("d_level_30", "Level 30", "Reach level 30, a fighter's peak. The Deep opens.", "Anywhere there is a fight.", "level", "", 30, "gatekeeper", 1000, { jewels: [2, 2, 1] }),
    q("d_deep_1", "The Deep", "Clear Depth 1 of the Deep.", "The Gatekeeper.", "deep", "", 1, "gatekeeper", 500),
    q("d_deep_5", "Depth 5", "Clear Depth 5 of the Deep.", "The Gatekeeper.", "deep", "", 5, "gatekeeper", 1000),
    q("d_deep_10", "The bottom", "Clear Depth 10, the last one.", "The Gatekeeper.", "deep", "", 10, "gatekeeper", 2000, { jewels: [2, 2, 2] }),
  ] },
  { id: "gear", name: "Gear and Skills", blurb: "Better gear and stronger Skills.", quests: [
    q("g_plus_5", "A piece at +5", "Upgrade one piece to +5.", "The Celestial Blacksmith.", "gear_level", "", 5, "blacksmith", 250),
    q("g_skill_10", "A practiced Skill", "Bring a Skill to level 10.", "Use it.", "skill_level", "", 10, "book", 400),
    q("g_tier_3", "Tier 3 gear", "Wear tier 3 on every slot.", "The Warcamp and the Troll Caverns drop it.", "worn_tier", "", 3, "armory", 500),
    q("g_worn_5", "Everything at +5", "Bring every piece you wear to +5.", "The Celestial Blacksmith.", "worn_level", "", 5, "blacksmith", 800),
    q("g_tier_4", "Tier 4 gear", "Wear tier 4 on every slot.", "The Ember Forge and the Dragon's Roost drop it.", "worn_tier", "", 4, "armory", 800),
    q("g_plus_9", "A piece at +9", "Upgrade one piece to +9.", "The Celestial Blacksmith.", "gear_level", "", 9, "blacksmith", 500),
    q("g_skill_20", "A mastered Skill", "Bring a Skill to level 20, its last.", "Use it.", "skill_level", "", 20, "book", 1000),
    q("g_worn_9", "Everything at +9", "Bring every piece you wear to +9.", "The Celestial Blacksmith.", "worn_level", "", 9, "blacksmith", 1500, { jewels: [0, 2, 1] }),
  ] },
  { id: "survive", name: "Survive", blurb: "The horde behind the Survive door.", quests: [
    q("v_5", "Five minutes", "Last five minutes in one run. The run's chest is yours from there.", "The Warden at the sally port.", "flag", "survivors_best_seconds", 300, "arena", 250),
    q("v_10", "Ten minutes", "Last ten minutes in one run.", "The Warden at the sally port.", "flag", "survivors_best_seconds", 600, "arena", 400),
    q("v_win", "The last boss", "Last the whole run and beat its last boss.", "The Warden at the sally port.", "flag", "survivors_won", 1, "arena", 1000, { jewels: [1, 1, 1] }),
  ] },
  { id: "world", name: "Open World", blurb: "The lands past the south gate.", quests: [
    q("w_chests_3", "Three camp chests", "Open three camp chests over your outings.", "The Open World gate.", "flag", "world_chests", 3, "open_world", 200),
    q("w_bosses_4", "Boss hunter", "Beat four field bosses.", "The Open World gate.", "world_bosses", "", 4, "open_world", 500),
    q("w_god", "Break a god", "With a land's field bosses beaten, its god can be reached. Beat one.", "The Open World gate.", "world_gods", "", 1, "open_world", 800, { jewels: [1, 1, 1] }),
    q("w_gods_6", "Every land's god", "Beat the god of all six lands.", "The Open World gate.", "world_gods", "", 6, "open_world", 2000, { jewels: [2, 2, 2] }),
  ] },
  { id: "lessons", name: "Lessons", blurb: "The Helper's fight lessons. Never needed, always there.", quests: [
    q("l_0", "Learn to fight", "Finish the beginner lessons.", "The Helper.", "tutorial", "0", 1, "helper", 50),
    q("l_1", "More moves", "Finish the intermediate lessons.", "The Helper.", "tutorial", "1", 1, "helper", 100),
    q("l_2", "Supers, poise and statuses", "Finish the advanced lessons.", "The Helper.", "tutorial", "2", 1, "helper", 100),
  ] },
];
