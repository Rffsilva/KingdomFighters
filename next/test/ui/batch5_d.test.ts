// Bug batch 5, bundle D: menus, castle, quests. Pure parts and view-models only (src/ui has no DOM test environment).
import { describe, expect, it } from 'vitest';
import { haveData, setup } from '../game/setup';
import { Game } from '../../src/ui/views/game';
import { armoryData, cutName } from '../../src/ui/views/armory';

(haveData ? describe : describe.skip)('batch 5 D: menu truth', () => {
  setup();

  it('the Armory names the cut of a piece of class armor and its two stat lines (a hybrid too)', () => {
    for (const cls of ['monk', 'gladiator', 'druid']) {
      const g = Game.fresh(cls, 'Fam');
      const armor = armoryData(g).items().filter((i) => i.slot !== 'Weapon' && i.worn);
      expect(armor.length).toBeGreaterThan(0);
      for (const a of armor) {
        expect(a.cut).toBeTruthy();
        expect(a.cut).not.toBe('undefined');
        expect(a.card.attrs![0]).toMatch(/^[A-Z][a-z]+: .*\d/);
      }
      expect(cutName(g.sheet.armor[0])).toBeTruthy();
    }
  });
});

import { trainerData } from '../../src/ui/views/npcs';
import * as Quests from '../../src/modes/quests';

(haveData ? describe : describe.skip)('batch 5 D: the Trainer counts the levels it spent', () => {
  setup();

  it('spending every free point marks the levels picked, so "Spend your level" can finish', () => {
    const g = Game.fresh('monk', 'Fam');
    g.sheet.gain_xp(100000, g.rules, g.xpConfig);
    expect(g.sheet.level).toBeGreaterThan(2);
    expect(g.sheet.levels_to_pick()).toBeGreaterThan(0);
    const t = trainerData(g);
    while (t.free() > 0) t.add(0);
    expect(g.sheet.levels_to_pick()).toBe(0);
    const q = Quests.find('s_trainer')!;
    expect(Quests.value(q, { sheet: g.sheet, chest: g.chest, kingdom: g.chest.realm })).toBeGreaterThanOrEqual(q.target);
  });

  it('spending part of the points keeps the rest of the levels waiting', () => {
    const g = Game.fresh('gladiator', 'Fam');
    g.sheet.gain_xp(100000, g.rules, g.xpConfig);
    const lvl = g.sheet.level, per = g.rules.stat_points_per_level;
    const t = trainerData(g);
    for (let i = 0; i < per; i++) t.add(0);
    expect(g.sheet.levels_to_pick()).toBe(lvl - 2);
  });
});

import { isOpen, revealHint } from '../../src/modes/stop_reveal';
import { STORY, LISTS } from '../../src/modes/quest_data';

describe('batch 5 D: closed stops open by quests that exist', () => {
  it('the quest that opens a stop is a real quest of the log, and its sign says so', () => {
    const ids = new Set([...STORY.quests, ...LISTS.flatMap((l) => l.quests)].map((q) => q.id));
    const sheet = (level: number, done: string[] = []) => ({ level, quests_done: done });
    expect(ids.has('s_crypt_1') && ids.has('s_crypt_boss')).toBe(true);
    expect(isOpen('weapon_master', sheet(1, ['s_crypt_1']))).toBe(true);
    expect(isOpen('open_world', sheet(1, ['s_crypt_1']))).toBe(true);
    expect(isOpen('blacksmith', sheet(1, ['s_crypt_boss']))).toBe(true);
    expect(revealHint('weapon_master', sheet(1))).toMatch(/Crypt/);
  });
});

import { TipTracker } from '../../src/modes/tip_tracker';
import { beforeEach } from 'vitest';

describe('batch 5 D: a told tip is not read from storage on every tick', () => {
  class Mem { m = new Map<string, string>(); reads = 0; getItem(k: string) { this.reads++; return this.m.get(k) ?? null; } setItem(k: string, v: string) { this.m.set(k, v); } removeItem(k: string) { this.m.delete(k); } }
  let mem: Mem;
  beforeEach(() => { mem = new Mem(); (globalThis as any).localStorage = mem; });
  it('after a tip was told, asking for it again costs no storage read', () => {
    const t = new TipTracker(() => true); t.enabled = true;
    const tell = (t as any).tell.bind(t);
    tell('no_dodge'); t.ticks = 0; // shown once
    tell('no_dodge'); // told: noticed and remembered
    const reads = mem.reads;
    for (let i = 0; i < 100; i++) tell('no_dodge');
    expect(mem.reads).toBe(reads);
  });
});
