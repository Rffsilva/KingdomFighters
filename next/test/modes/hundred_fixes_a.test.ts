// The courtyard, castle, trades and quests fixes of 2026-12-08 (bundle A) that have logic to hold; the rest are focus and layout, checked in a browser.
import { describe, expect, it } from 'vitest';
import * as fs from 'node:fs';
import { setup, haveData } from '../game/setup';
import { KingdomMode } from '../../src/modes/kingdom_mode';
import { DungeonScene } from '../../src/modes/dungeon';
import { TradeDeskLocal } from '../../src/modes/work';
import { courtyardTip } from '../../src/modes/guidance';
import { signViews } from '../../src/client/signs_view';
import { facadeProps } from '../../src/client/courtyard_view';
import { courtyardArea } from '../../src/client/courtyard_view';
import { SharedKingdom } from '../../src/modes/shared_kingdom';
import { newSheet } from '../../src/client/local_save';
import { AccountChest } from '../../src/sim/account_chest';
import { SimInput } from '../../src/sim/sim_input';
import * as G from '../../src/gd/runtime';

const cast = () => JSON.parse(fs.readFileSync(new URL('../../../data/kingdom/npc_cast.json', import.meta.url), 'utf8'));
const memory = () => { const m: Record<string, string> = {}; (globalThis as any).localStorage = { getItem: (k: string) => m[k] ?? null, setItem: (k: string, v: string) => { m[k] = v; }, removeItem: (k: string) => { delete m[k]; } }; };
const fakeDocument = () => {
  const el = (): any => ({ style: {}, className: '', classList: { add() {} }, setAttribute() {}, addEventListener() {}, append() {} });
  (globalThis as any).document = { createElement: el, createTextNode: (t: string) => t };
};
const fakeShell = () => ({ menu: { closeAll() {}, push() {} }, prepare: async () => {}, settings: { values: { hints: true } }, input: { device: 'keyboard', enabled: true, legend: () => 'P' } }) as any;

(haveData ? describe : describe.skip)('bundle A fixes', () => {
  it('trying the floor again after the chest was opened does not pay the chest XP a second time', () => {
    setup(); memory(); fakeDocument();
    const save = { sheet: newSheet('barbarian', 5), chest: new AccountChest() };
    const mode = new KingdomMode(fakeShell(), cast(), {}, save);
    mode.enterDungeon(0, 1, 12);
    const sc = (mode as any).scene as DungeonScene;
    for (const r of sc.runner.rooms) r.set('cleared', true);
    sc.step(new SimInput());
    (mode as any).finish(sc);
    const xp = Number(save.sheet.xp), level = Number(save.sheet.level);
    expect(Number(sc.runner.chest_xp[0] ?? 0)).toBeGreaterThan(0);
    mode.retry();
    expect([Number(save.sheet.level), Number(save.sheet.xp)]).toEqual([level, xp]);
    delete (globalThis as any).document;
  });

  it('a yard that pays under one unit a minute says what it pays an hour, never "about 0"', () => {
    setup(); memory();
    const desk = new TradeDeskLocal(new AccountChest());
    for (const y of ['work_farm', 'work_lumber', 'work_quarry', 'work_pond', 'work_stall', 'work_forge']) {
      expect(desk.plate(y)).not.toMatch(/about 0 /);
    }
    expect(desk.plate('work_farm')).toMatch(/about \d+ food (a minute|an hour)/);
  });

  it('the Great Tree tip is only for a waiting point, not for standing at a sleeping tree', () => {
    expect(courtyardTip({ freeLevels: 0, treePoints: 0, spot: 'tree' })).toBe('');
    expect(courtyardTip({ freeLevels: 0, treePoints: 2, spot: '' })).toBe('tree_point');
  });

  it('the castle signs and the buildings never share a picture id', () => {
    setup();
    const layout = G.res('res://data/kingdom/courtyard.tres');
    const facades = facadeProps(courtyardArea(layout)).props.map((p) => p.id);
    const signs = Array.from({ length: 30 }, (_, i) => ({ id: `s${i}`, kind: 'banner' as const, x: i, y: i, step: 1, title: 't', line: 'l' }));
    const workers = Array.from({ length: 8 }, (_, i) => ({ member: `m${i}`, name: `n${i}`, yard: 'work_farm', x: i, y: i, shift: false }));
    const v = signViews({ signs, workers, board: [], week: [], key: '' }, null);
    const ids = v.props.map((p) => p.id);
    expect(new Set([...facades, ...ids]).size).toBe(facades.length + ids.length);
  });

  it('a Kingdom feed that found the server down tries again by itself', async () => {
    setup();
    const feed = new SharedKingdom({ url: 'ws://none', token: 't', pollMs: 0 });
    let asked = 0;
    (feed as any).ask = async () => { asked++; return { ok: false, error: 'offline' }; };
    expect(await feed.start()).toBe(false);
    expect(feed.problem).toBe('offline');
    asked = 0;
    await feed.poll();
    expect(asked).toBe(1); // poll looks for the Kingdom again while there is none
  });
});
