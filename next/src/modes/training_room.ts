// The Training Room mode: port of scripts/game/training_room.gd (the logic half; the view is src/client). One player fighter with a
// chosen loadout against one dummy (standing, firing every 2 s, or the full AI), a race, a unit type, a level, weapon and drops.
// Everything the Godot room's menu sets is a field of `TrainingOptions`; `reset()` builds a fresh deterministic-per-seed sim.
import * as G from "../gd/runtime";
import { ArmorData } from "../sim/armor_data";
import { CombatSim } from "../sim/combat_sim";
import { DungeonRunner } from "../sim/dungeon_runner";
import { FighterStats } from "../sim/fighter_stats";
import { RaceFighters } from "../sim/race_fighters";
import { SimInput } from "../sim/sim_input";
import { WeaponPicks } from "../sim/weapon_picks";

export const DummyType = { STANDING: 0, INTERVAL: 1, FULL_AI: 2 } as const;
export const DropMode = { OFF: 0, BY_UNIT: 1, MINI_BOSS: 2 } as const;
export const SuperMode = { EMPTY: 0, FULL: 1, INFINITE: 2 } as const;
export const DUMMY_TYPE_NAMES = ["Standing", "Attacks every 2 s", "Full AI (Brigand)"];
export const DROP_NAMES = ["Off", "By unit", "Mini-boss"];
export const SUPER_MODE_NAMES = ["Empty at start", "Full at start", "Infinite"];
export const RACE_IDS = ["human", "goblin", "skeleton", "orc", "troll", "demon", "dragonkin"];
/** Index 0 is a plain Fighter (no unit type). */
export const UNIT_IDS = [null, "grunt", "champion", "elite", "goblin_warlord", "goblin_hexmaster", "goblin_bomb_king", "hex_acolyte", "skeleton_bone_king", "skeleton_lich", "skeleton_grave_knight", "lich_thrall", "orc_warchief", "troll_mountain", "demon_forgelord", "dragonkin_wyrm", "orc_bonecaller", "orc_siegebreaker", "troll_bog", "troll_frost", "demon_ashwitch", "demon_pitwarden", "dragonkin_ember", "dragonkin_frost"];
export const UNIT_NAMES = ["Fighter", "Grunt", "Champion", "Elite", "Boss: Warlord", "Boss: Hexmaster", "Boss: Bomb King", "Hex Acolyte", "Boss: Bone King", "Boss: Lich", "Boss: Grave Knight", "Soul Thrall", "Boss: Warchief", "Boss: Mountain Troll", "Boss: Forgelord", "Boss: Elder Wyrm", "Boss: Bonecaller", "Boss: Siegebreaker", "Boss: Bog Troll", "Boss: Frost Troll", "Boss: Ashwitch", "Boss: Pitwarden", "Boss: Ember Wyrm", "Boss: Frost Wyrm"];
export const SOLDIER_WEAPON_IDS = ["goblin_cleaver", "scrap_bow", "notched_cleaver", "warcleaver", "rusted_sword", "bone_bow", "grave_blade", "bone_halberd", "orc_hatchet", "orc_waraxe", "orc_greataxe", "troll_club", "troll_maul", "troll_treetrunk", "demon_cinderblade", "demon_hellblade", "demon_glaive", "drake_fang", "drake_saber", "drake_wyrmspear", "orc_hornbow", "troll_stakebow", "demon_hellbow", "drake_recurve"];
export const STAT_NAMES = ["Strength", "Intelligence", "Precision", "Spirit", "Carry Weight", "Health"];
export const STAT_KEYS = ["strength", "intelligence", "dexterity", "spirit", "carry_weight", "vitality"];
/** A boss dummy and the soldiers it calls are on one team (the player is on nobody's), so they never hurt each other. */
export const BOSS_TEAM = 2;
export const INTERVAL_TICKS = 120;
const MINI_BOSS = { coins: 10, coinValue: 8, potions: 2 };

export interface TrainingOptions {
  dummyType: number;
  dummyRank: number;
  dummyRace: number;
  dummyUnit: number;
  /** 0 a plain Fighter; 1 to 4 the race's named Fighter, when the unit is Fighter. */
  dummyFighter: number;
  dummyLevel: number;
  dummyDrops: number;
  /** 0 the unit's own weapon, else index into SOLDIER_WEAPON_IDS plus 1. */
  dummyWeapon: number;
  infiniteDodges: boolean;
  infiniteSpecials: boolean;
  superMode: number;
  frameByFrame: boolean;
}

export const defaultOptions = (): TrainingOptions => ({
  dummyType: DummyType.STANDING, dummyRank: FighterStats.Rank.NORMAL, dummyRace: 0, dummyUnit: 0, dummyFighter: 0, dummyLevel: 1,
  dummyDrops: DropMode.OFF, dummyWeapon: 0, infiniteDodges: false, infiniteSpecials: false, superMode: SuperMode.FULL, frameByFrame: false,
});

/** The player's loadout: a preset's weapon, armor, Skills and stats, or a saved sheet's. */
export interface Loadout {
  weapon: any;
  /** helm, gloves, chest, pants */
  armor: any[];
  specials: any[];
  supers: any[];
  stats: number[];
  level: number;
  /** The preset or sheet stats the Skills were learned on (kept for the HUD and menus, not equipped). */
  learned: any;
  /** Look of the fighter (a saved character's), or null for the player template's. */
  appearance: any;
}

export function loadoutOfPreset(p: any): Loadout {
  const pad = (a: any, n: number) => { const out = [...a]; while (out.length < n) out.push(null); return out; };
  return {
    weapon: WeaponPicks.baked(p.weapon, p.ender_pick, p.unique_pick),
    armor: [p.helm, p.gloves, p.chest, p.pants],
    specials: pad(p.specials, 3),
    supers: pad(p.supers, 2),
    stats: STAT_KEYS.map((k) => Number(p[k])),
    level: p.level,
    learned: p,
    appearance: p.appearance ?? null,
  };
}

/** A saved character (CharacterSheet) as the loadout: its worn gear, Skills, stats, level and looks. */
export function loadoutOfSheet(sheet: any): Loadout {
  return loadoutOfPreset(sheet.fighter_stats(res("res://data/fighters/player.tres")));
}

const res = (p: string) => G.res(p);

export class TrainingRoom {
  sim: any;
  options: TrainingOptions = defaultOptions();
  loadout: Loadout;
  /** Seed of the current round (a new one each reset so the AI plays differently). */
  seed = 1;
  constructor(preset: any = res("res://data/presets/barbarian_war_hammer.tres"), private nextSeed: () => number = () => (Math.random() * 2 ** 31) | 0) {
    this.loadout = loadoutOfPreset(preset);
    this.reset();
  }

  loadPreset(p: any): void {
    this.loadout = loadoutOfPreset(p);
  }

  loadSheet(sheet: any): void {
    this.loadout = loadoutOfSheet(sheet);
  }

  applyLoadout(player: any): void {
    const l = this.loadout;
    player.weapon = l.weapon;
    player.helm = l.armor[0]; player.gloves = l.armor[1]; player.chest = l.armor[2]; player.pants = l.armor[3];
    player.specials = [...l.specials];
    player.supers = [...l.supers];
    STAT_KEYS.forEach((k, i) => { player[k] = l.stats[i]; });
    player.level = l.level;
    if (l.appearance) player.appearance = l.appearance;
    if (l.learned) {
      player.learned_specials = l.learned.learned_specials?.$duplicate ? l.learned.learned_specials.$duplicate() : l.learned.learned_specials;
      player.learned_supers = l.learned.learned_supers?.$duplicate ? l.learned.learned_supers.$duplicate() : l.learned.learned_supers;
    }
  }

  reset(): void {
    const o = this.options;
    let config = res("res://data/sim_config.tres");
    if (o.dummyDrops === DropMode.OFF) { config = config.$duplicate(); config.loot = null; }
    this.seed = this.nextSeed();
    this.sim = new CombatSim(config, this.seed);
    const player = res("res://data/fighters/player.tres").$duplicate();
    this.applyLoadout(player);
    this.sim.add_fighter(player, new G.V2i(-120, 0), 0);

    const base = o.dummyType === DummyType.FULL_AI ? res("res://data/fighters/brigand.tres") : res("res://data/fighters/dummy.tres");
    const race = res(`res://data/races/${RACE_IDS[o.dummyRace]}.tres`);
    const unitId = UNIT_IDS[o.dummyUnit];
    const unit = unitId ? res(`res://data/units/${unitId}.tres`) : null;
    let opp = base.with_race(race, unit).equipped_as_soldier();
    const named = RaceFighters.of_race(RACE_IDS[o.dummyRace]);
    if (o.dummyUnit === 0 && o.dummyFighter > 0 && o.dummyFighter <= named.length) {
      opp = RaceFighters.build(named[o.dummyFighter - 1], o.dummyLevel, base, race, null);
    }
    opp.level = o.dummyLevel;
    if (unit && unit.category === unit.constructor.Category?.BOSS) opp.team = BOSS_TEAM;
    if (o.dummyWeapon > 0) { const id = SOLDIER_WEAPON_IDS[o.dummyWeapon - 1]; opp.weapon = res(`res://data/weapons/${id}/${id}.tres`); }
    if (o.dummyType !== DummyType.FULL_AI) opp.ai_attack_interval = o.dummyType === DummyType.INTERVAL ? INTERVAL_TICKS : 0;
    if (o.dummyDrops === DropMode.MINI_BOSS) { opp.drop_coins = MINI_BOSS.coins; opp.coin_value = MINI_BOSS.coinValue; opp.drop_potions = MINI_BOSS.potions; }
    this.sim.add_fighter(opp, new G.V2i(80, 0), 4);
    this.applyOptions();
    this.fillSuperGauges();
  }

  /** The options that need no reset. */
  applyOptions(): void {
    const o = this.options;
    const p = this.sim.fighters[0].stats;
    p.infinite_dodges = o.infiniteDodges;
    p.infinite_specials = o.infiniteSpecials;
    p.infinite_super = o.superMode === SuperMode.INFINITE;
    this.sim.fighters[1].stats.rank = o.dummyRank;
  }

  fillSuperGauges(): void {
    for (const f of this.sim.fighters) f.super_milli = this.options.superMode === SuperMode.EMPTY ? 0 : this.sim.super_max_milli(f);
  }

  /** One tick: the player's input, then the boss's calls for soldiers. */
  step(player: SimInput): void {
    this.sim.step([player]);
    reinforce(this.sim);
  }
}

/** Every `summon` event of `sim` this tick: the soldiers come in on the summoner's side (TrainingRoom.reinforce). */
export function reinforce(sim: any): void {
  const spots = [new G.V2i(0, -260), new G.V2i(240, 140), new G.V2i(-240, 140), new G.V2i(0, 260)];
  for (const e of sim.events.slice()) {
    if (e.get ? e.get("type") !== "summon" : e.type !== "summon") continue;
    const ev = (k: string) => (e.get ? e.get(k) : e[k]);
    const boss = sim.fighters[ev("fighter")];
    for (let k = 0; k < ev("count"); k++) {
      const stats = DungeonRunner.soldier_stats(boss.stats.race, ev("unit"), Math.max(1, boss.stats.level - 3), k);
      stats.team = BOSS_TEAM;
      stats.refill_on_ko = true;
      const spot = spots[(k + sim.tick) % spots.length];
      let at = boss.pos.div(CombatSim.UNITS_PER_PX).add(spot);
      const given = e.get ? e.get("at") : e.at;
      if (given) at = new G.V2i(given.x + k * 48, given.y);
      sim.add_fighter(stats, at, 0);
    }
  }
}
export { ArmorData };
