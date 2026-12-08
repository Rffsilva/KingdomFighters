// Bug batch 5, bundle B (runs): the Kingdom's Great Tree reaches Survivor's and the Open World's chests, and run result lines read with separators.
import { describe, expect, it } from 'vitest';
import * as G from '../../src/gd/runtime';
import { haveData, setup } from '../game/setup';
import { AccountChest } from '../../src/sim/account_chest';
import { survivorChestTicks, survivorPerks, worldPerks } from '../../src/modes/feast';
import { line } from '../../src/modes/rewards';
import { SimInput } from '../../src/sim/sim_input';
import { DungeonRun } from '../../src/game/dungeon_run';
import { DungeonScene } from '../../src/modes/dungeon';
import { newSheet } from '../../src/client/local_save';

const withRanks = (ranks: Record<string, number>): any => {
  const chest: any = new AccountChest();
  const d = new G.GDDict();
  for (const [k, v] of Object.entries(ranks)) d.set(k, v);
  chest.realm.tree.set('ranks', d);
  return chest;
};

(haveData ? describe : describe.skip)('batch 5 B: the tree reaches the run chests', () => {
  setup();
  it('Early chest shortens the Survivor chest time, never below zero', () => {
    expect(survivorChestTicks(new AccountChest(), 18000)).toBe(18000);
    expect(survivorChestTicks(withRanks({ survivor_chest: 2 }), 18000)).toBe(18000 - 2 * 20 * 60);
    expect(survivorChestTicks(withRanks({ survivor_chest: 5 }), 3000)).toBe(0);
  });
  it('Lucky find and Loot sack are Survivor chest perks; Camp raider is a camp chest perk', () => {
    const s = survivorPerks(withRanks({ survivor_rarity: 2, survivor_lump: 3 }));
    expect(Number(s.get('rare'))).toBe(6);
    expect(Number(s.get('gold'))).toBe(15);
    expect(Number(survivorPerks(new AccountChest()).get('gold'))).toBe(0);
    expect(Number(worldPerks(withRanks({ wanderer_camp: 4 })).get('gold'))).toBe(20);
  });
});

describe('batch 5 B: a run result line', () => {
  it('writes big XP and gold with separators', () => {
    expect(line({ xp: 44501, levels: 2, gold: 3808, items: ['Hammer'] })).toBe('+44,501 XP (level up x2), +3,808 gold, Hammer');
    expect(line({ xp: 0, levels: 0, gold: 120, items: [] })).toBe('+120 gold');
  });
});

(haveData ? describe : describe.skip)('batch 5 B: a fall after the floor is cleared', () => {
  setup();
  it('a fighter who falls on the way to the chest gets the fall card, not a clear floor with a chest that cannot open', () => {
    const sheet = newSheet('barbarian', 3);
    const run = new DungeonRun(DungeonRun.THEMES[0], 1, 12, [G.dict([['name', 'Hero'], ['level', 3]])]);
    const d = new DungeonScene(run, sheet.to_preset(G.res('res://data/training_catalog.tres').presets, G.res('res://data/fighters/player.tres')));
    d.step(new SimInput());
    for (const r of d.runner.rooms) r.set('cleared', true);
    d.step(new SimInput());
    expect(d.outcome).toBe('cleared');
    const me = d.sim.fighters[0];
    me.health_milli = 0; me.status = 4;
    d.step(new SimInput()); d.step(new SimInput());
    expect(d.outcome).toBe('fell');
    expect(d.hint).toMatch(/^You fell/);
  });
});
