// DungeonGenerator in TypeScript against the maps Godot built (tools/golden/trace_dungeon.gd).
import * as path from 'node:path';
import { beforeAll, describe, expect, it } from 'vitest';
import * as G from '../../src/gd/runtime';
import { DungeonGenerator } from '../../src/sim/dungeon_generator';
import { haveData, setup } from '../game/setup';
import { diff } from './compare';
import { loadGolden } from './load';


describe.skipIf(!haveData)('DungeonGenerator parity', () => {
  const golden = loadGolden('dungeon');
  beforeAll(() => setup());
  it('builds the same maps as Godot', () => {
    const failures: string[] = [];
    for (const c of golden.cases) {
      const i = c.in;
      const theme = G.res(`res://data/dungeons/themes/${i.theme}.tres`);
      const map = DungeonGenerator.generate(theme, i.level, i.seed, i.party, i.monster_level, i.seats, i.depth);
      const d = diff(map, c.map);
      if (d) failures.push(`${JSON.stringify(i)} ${d}`);
    }
    expect(failures.slice(0, 5)).toEqual([]);
  });
});
