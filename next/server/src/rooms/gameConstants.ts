/**
 * The few game numbers a room's host needs (they live in Godot resources today: dungeon themes,
 * data/dungeons/deep_config.tres, battle_config.tres, world regions). When the sim's data is
 * ported, these come from there.
 */
export const UNITS_PER_PX = 100;
export const SURVIVOR_KIND = 101;
export const WORLD_KIND = 102;
export const SIEGE_KIND = 103;
export const MAX_PARTY = 4;
export const SIEGE_SEATS = 3;
export const THEME_COUNT = 6;
/** Floors of every dungeon theme (DungeonTheme.floor_levels is [2, 3, 4]). */
export const FLOOR_LEVELS = [2, 3, 4];
export const MAX_THREAT = 5;
export const WORLD_REGIONS = 12;
export const REGION_SCRAPMOOR = 0;
export const MAX_LEVEL = 30;

export const DEEP = {
  baseLevel: 30,
  lastDepth: 20,
  weeklyDepth: 5,
  floorNumber: 0,
  depthOf: (monsterLevel: number) => Math.max(monsterLevel - 30, 0),
  isBuilt: (depth: number) => depth >= 1 && depth <= 20,
  monsterLevel: (depth: number) => 30 + depth,
  /** The calendar week (weeks since Monday 1969-12-29, UTC) of `unix` seconds. */
  weekOf: (unix: number) => Math.trunc((Math.trunc(unix / 86400) + 3) / 7),
  weeklySeed: (week: number) => Number((BigInt(week * 104729 + 7919) * 2654435n) % 999983n) + 1,
  themeIndex: (seed: number, count: number) => new DungeonRng(seed * 64 + 9000011).rangeInt(0, count - 1),
};

export const maxMonsterLevel = (deep: boolean) => (deep ? DEEP.monsterLevel(DEEP.lastDepth) : MAX_LEVEL);

/** DungeonRun.daily_seed: the same for every player on `day` (days since 1970, UTC). */
export function dailySeed(day: number): number {
  return Number(((BigInt(day) * 7919n + 104729n) * 2654435n) % 999983n) + 1;
}

export function randomSeed(): number {
  return Math.floor(Math.random() * 999999) + 1;
}

const MASK = 0xffffffffn;

/** The dungeon generator's xorshift32 (scripts/sim/dungeon_rng.gd): a seed gives the same numbers everywhere. */
export class DungeonRng {
  private state: bigint;
  constructor(seed = 1) {
    this.state = DungeonRng.mix(BigInt(seed));
  }
  static mix(v: bigint): bigint {
    let x = (v * 2654435761n + 1013904223n) & MASK;
    x = (x ^ (x >> 15n)) & MASK;
    x = (x * 2246822519n) & MASK;
    x = (x ^ (x >> 13n)) & MASK;
    return x !== 0n ? x : 1n;
  }
  nextInt(): number {
    let x = this.state;
    x = (x ^ (x << 13n)) & MASK;
    x = x ^ (x >> 17n);
    x = (x ^ (x << 5n)) & MASK;
    this.state = x;
    return Number(x);
  }
  rangeInt(lo: number, hi: number): number {
    if (hi <= lo) return lo;
    return lo + (this.nextInt() % (hi - lo + 1));
  }
}
