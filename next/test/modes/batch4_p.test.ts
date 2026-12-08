// Bundle P of the fourth batch of fixes (2026-12-08): the new player on a phone. Logic only; layout is checked in a browser.
import { describe, expect, it } from 'vitest';
import { setup, haveData } from '../game/setup';
import * as G from '../../src/gd/runtime';
import * as Quests from '../../src/modes/quests';
import { newSheet } from '../../src/client/local_save';
import { AccountChest } from '../../src/sim/account_chest';

const memory = (init: Record<string, string> = {}) => { const m: Record<string, string> = { ...init }; (globalThis as any).localStorage = { getItem: (k: string) => m[k] ?? null, setItem: (k: string, v: string) => { m[k] = String(v); }, removeItem: (k: string) => { delete m[k]; } }; return m; };

(haveData ? describe : describe.skip)('batch 4, bundle P', () => {
  it('a second character of a family is not paid again for a Kingdom quest, and sees it done', () => {
    setup(); memory();
    const chest = new AccountChest(); chest.realm.add_renown(500000, G.res('res://data/kingdom/kingdom_config.tres'));
    const first = newSheet('barbarian', 5), second = newSheet('wizard', 5, 'Second');
    const q = Quests.find('k_level_2')!;
    const env = (sheet: any) => ({ sheet, chest, kingdom: chest.realm });
    Quests.refresh(env(first));
    const gold = Number(chest.gold);
    expect(Quests.isDone(first, q)).toBe(true);
    const out = Quests.refresh(env(second));
    expect(out.some((x) => x.id === 'k_level_2')).toBe(false);
    expect(Number(chest.gold)).toBe(gold);
    expect(Quests.isDone(second, q)).toBe(true);
  });

  it('a save from before the paid list counts what the characters did as paid', () => {
    setup();
    const doc = { slots: [{ name: 'Old', archetype: 'barbarian', quests_done: ['k_level_2'] }, null, null, null, null], chest: null, active: 0 };
    memory({ 'kf.next.save.v2': JSON.stringify(doc) });
    const chest = new AccountChest(), sheet = newSheet('wizard', 5, 'New'); chest.realm.add_renown(500000, G.res('res://data/kingdom/kingdom_config.tres'));
    const before = Number(chest.gold);
    Quests.refresh({ sheet, chest, kingdom: chest.realm });
    expect(Number(chest.gold)).toBe(before);
    expect(Quests.isDone(sheet, Quests.find('k_level_2')!)).toBe(true);
  });
});
