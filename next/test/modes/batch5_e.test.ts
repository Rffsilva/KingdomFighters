// Bug batch 5, helper E (leftovers): the cleared-floor card, the Online Survivor chest, the cut text, old quest ids, courtyard run start.
import { describe, expect, it } from 'vitest';
import * as fs from 'node:fs';
import * as G from '../../src/gd/runtime';
import { haveData, setup } from '../game/setup';
import { AccountChest } from '../../src/sim/account_chest';
import { DungeonRun } from '../../src/game/dungeon_run';
import { DungeonScene } from '../../src/modes/dungeon';
import { payChest } from '../../src/modes/kingdom_mode';
import { newSheet } from '../../src/client/local_save';
import { combatAskDue } from '../../src/modes/combat_ask';
import { wantsCover } from '../../src/client/orientation';

const preset = (sheet: any) => sheet.to_preset(G.res('res://data/training_catalog.tres').presets, G.res('res://data/fighters/player.tres'));

(haveData ? describe : describe.skip)('batch 5 E: the cleared-floor card', () => {
  setup();
  it('a level 30 fighter is shown no XP the chest did not give', () => {
    const save = { sheet: newSheet('barbarian', 30), chest: new AccountChest() };
    const t = DungeonRun.THEMES[0];
    const run = new DungeonRun(t, t.level_of_floor(1), 7, [G.dict([['name', 'Hero'], ['level', 30]])], 0);
    const d = new DungeonScene(run, preset(save.sheet));
    d.runner.finished = true;
    const sum = payChest(save, d);
    expect(sum.xp).toBe(0);
    expect(save.sheet.level).toBe(30);
  });
  it('a low level fighter is still shown the chest XP, and a Deep clear says whether it was in time', () => {
    const save = { sheet: newSheet('barbarian', 5), chest: new AccountChest() };
    const t = DungeonRun.THEMES[0];
    const run = new DungeonRun(t, t.level_of_floor(1), 7, [G.dict([['name', 'Hero'], ['level', 5]])], 0);
    const d = new DungeonScene(run, preset(save.sheet));
    d.runner.finished = true;
    const sum = payChest(save, d);
    expect(sum.xp).toBeGreaterThan(0);
    expect(typeof sum.inTime).toBe('boolean');
    expect(sum.opened).toBe(false);
  });
});

describe('batch 5 E: the cut table text', () => {
  const tres = fs.readFileSync(new URL('../../../data/loot/cut_table.tres', import.meta.url), 'utf8');
  const json = fs.readFileSync(new URL('../../../tools/data/cuts.json', import.meta.url), 'utf8');
  it('every "next ... hit" bonus line says how much harder', () => {
    for (const src of [tres, json]) {
      expect(src).not.toMatch(/a Spell hit your next Melee hit\./);
      expect(src).toContain('a Spell hit your next Melee hit {0}% harder.');
    }
  });
});

describe('batch 5 E: old quest ids and the phone card', () => {
  it('the combat card is due once the new log has the first Crypt floor', () => {
    expect(combatAskDue(false, 1, ['s_crypt_1'])).toBe(true);
    expect(combatAskDue(false, 1, [])).toBe(false);
  });
  it('the turn card shows on a touch screen held upright only', () => {
    expect(wantsCover(390, 844, true)).toBe(true);
    expect(wantsCover(844, 390, true)).toBe(false);
    expect(wantsCover(390, 844, false)).toBe(false);
  });
});
