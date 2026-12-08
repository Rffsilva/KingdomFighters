// The Open World, Survivor and Battles modes play on the real sim in Node (no page): the maps build, the runners tick, the painters and the snapshot hooks
// give what the client draws. Needs `npm run data` (skipped without it).
import { beforeAll, describe, expect, it } from 'vitest';
import * as G from '../../src/gd/runtime';
import { SimInput } from '../../src/sim/sim_input';
import { WorldMode } from '../../src/modes/world_mode';
import { SurvivorMode } from '../../src/modes/survivor_mode';
import { BattleMode } from '../../src/modes/battle_mode';
import { monsterLook } from '../../src/modes/monster_look';
import { WorldPaint } from '../../src/modes/world_paint';
import { haveData, setup } from '../game/setup';
import { newSheet } from '../../src/client/local_save';
import { KingdomState } from '../../src/sim/kingdom_state';
import { AccountChest } from '../../src/sim/account_chest';
const mkSave = (lv: number) => ({ sheet: newSheet('barbarian', lv), chest: new AccountChest() });

const idle = () => new SimInput();

describe.skipIf(!haveData)('Open World mode', () => {
  beforeAll(() => setup());
  for (const land of ['scrapmoor', 'barrowfields', 'ember_marches', 'warcamp', 'cinderspine', 'deepmoss']) {
    it(`${land}: the map paints (ground, props, lights) and the outing ticks`, () => {
      const m = new WorldMode({ region: land, level: 20 });
      m.restart();
      for (let t = 0; t < 120; t++) m.step(idle());
      const s = m.snapshot();
      expect(s.area.ground).toBeDefined();
      expect(s.area.groundTextures!.length).toBeGreaterThan(10);
      expect(s.props.length).toBeGreaterThan(50);
      const tile = s.area.ground!.at(0, 0);
      expect(tile.tex).toMatch(/^terrain\/ground_\w+_\d+$/);
      expect(s.fighters.map((f) => f.id)).toContain(0);
      // every sleeping camp stays parked out of the picture
      expect(s.fighters.every((f) => Math.abs(f.x) < 2_000_000 && Math.abs(f.y) < 2_000_000)).toBe(true);
    });
  }
  it('every ground texture the painter names is a real picture', async () => {
    const fs = await import('node:fs');
    const m = new WorldMode({ region: 'scrapmoor' });
    m.restart();
    const names = new Set<string>(m.snapshot().area.groundTextures);
    for (const p of m.snapshot().props) if (p.texture) names.add(p.texture);
    for (let cx = -30; cx < 30; cx++) for (let cy = -30; cy < 30; cy++) { names.add(m.paint.area.ground!.at(cx, cy).tex); for (const c of m.paint.area.ground!.clutter!(cx, cy)) names.add(c.tex); }
    const missing = [...names].filter((n) => !fs.existsSync(`../art/${n}.png`));
    expect(missing).toEqual([]);
  });
  it('the god arenas hold their god in its own look and a camera that sees it', () => {
    for (const land of ['hoard_arena', 'hollow_arena', 'ember_arena', 'warcamp_arena', 'sky_roost', 'ulgrim_arena']) {
      const m = new WorldMode({ region: land, level: 30 });
      m.restart();
      for (let t = 0; t < 30; t++) m.step(idle());
      const gods = m.sim.fighters.filter((f: any) => f.stats.unit && f.stats.effective_rank() >= 3);
      expect(gods.length, land).toBeGreaterThan(0);
      const i = m.sim.fighters.indexOf(gods[0]);
      const look = monsterLook(m.sim, i);
      expect(look.parts.some((p) => p.slot === 'body'), land).toBe(true);
      const s = m.snapshot();
      expect(s.zoom, land).toBeLessThanOrEqual(0.85);
    }
  });
  it('a camp wakes, its chest opens, a fall wakes the party at the outpost', () => {
    const m = new WorldMode({ region: 'scrapmoor', level: 12 });
    m.restart();
    const camp = m.map.camps[0], c = camp.get('center');
    const p = m.sim.fighters[m.me];
    p.pos = new G.V2i((c.x - 100) * 100, c.y * 100);
    for (let t = 0; t < 60; t++) m.step(idle());
    expect(m.runner.camps[0].get('state')).toBe(1);
    // clear the camp, the chest is ready, Interact opens it
    for (let i = 0; i < m.sim.fighters.length; i++) if (i !== m.me && m.sim.fighters[i].stats.team !== m.sim.fighters[m.me].stats.team) m.sim.hazard_hit(i, 100000000);
    for (let t = 0; t < 30; t++) { m.sim.fighters[m.me].health_milli = m.sim.fighters[m.me].max_health() * 1000; m.step(idle()); }
    expect(m.runner.camps[0].get('chest')).toBe(1);
    p.pos = new G.V2i(camp.get('chest').x * 100, camp.get('chest').y * 100);
    m.onInput({ pressed: { interact: true } } as any);
    m.cooldown = 0;
    m.step(idle());
    expect(m.runner.camps[0].get('chest')).toBe(2);
    expect(m.message).toMatch(/Chest/);
    // a fall
    m.sim.hazard_hit(m.me, 100000000);
    for (let t = 0; t < 400; t++) m.step(idle());
    expect(m.message).toMatch(/outpost/);
  });
  it('paints the same props for the same land', () => {
    const a = new WorldMode({ region: 'warcamp' }); a.restart();
    const b = new WorldMode({ region: 'warcamp' }); b.restart();
    expect(a.snapshot().props.length).toBe(b.snapshot().props.length);
    expect(a.paint).toBeInstanceOf(WorldPaint);
  });
});

describe.skipIf(!haveData)('Survivor mode', () => {
  beforeAll(() => setup());
  it('runs, levels up through cards, and changes act', () => {
    const m = new SurvivorMode({ archetype: 'wizard', level: 14, seed: 5 });
    m.restart();
    for (let t = 0; t < 3000; t++) { m.sim.fighters[0].health_milli = m.sim.fighters[0].max_health() * 1000; m.step(idle()); }
    expect(m.run.kills).toBeGreaterThan(5);
    expect(m.run.run_level).toBeGreaterThan(0);
    const s = m.snapshot();
    expect(s.area.ground).toBeDefined();
    expect(s.fighters.length).toBeGreaterThan(1);
    expect(s.hud?.hint).toMatch(/Act 1/);
  });
});

describe.skipIf(!haveData)('Battles mode', () => {
  beforeAll(() => setup());
  it('a siege ticks: the army forms, waves come, the gate bar and the wall are there', () => {
    const m = new BattleMode({ threat: 2, seed: 7, level: 15 });
    m.restart();
    for (let t = 0; t < 1800; t++) { m.sim.fighters[0].health_milli = m.sim.fighters[0].max_health() * 1000; m.step(idle()); }
    const s = m.snapshot();
    expect(s.area.walls.length).toBeGreaterThan(0);
    expect(s.hud?.boss?.name).toBe('The Gate');
    expect(s.fighters.some((f) => f.id === m.run.gate)).toBe(false);
    expect(s.fighters.length).toBeGreaterThan(10);
  });
  it('orders cycle Push, Hold, Fall back', () => {
    const m = new BattleMode({ threat: 1, seed: 3 });
    m.restart();
    const before = (m as any).order;
    m.onInput({ pressed: { order: true } } as any);
    m.step(idle());
    expect((m as any).order).toBe(before % 3 + 1);
  });
});

describe.skipIf(!haveData)('rewards go into the save', () => {
  beforeAll(() => setup());
  it('an opened camp chest pays gold or gear, leaving pays the outing XP and coins', () => {
    const save = mkSave(12);
    const m = new WorldMode({ region: 'scrapmoor', level: 12, save });
    m.restart();
    const camp = m.map.camps[0], c = camp.get('center');
    const p = m.sim.fighters[m.me];
    p.pos = new G.V2i((c.x - 100) * 100, c.y * 100);
    for (let t = 0; t < 60; t++) m.step(idle());
    for (let i = 0; i < m.sim.fighters.length; i++) if (i !== m.me && m.sim.fighters[i].stats.team !== m.sim.fighters[m.me].stats.team) m.sim.hazard_hit(i, 100000000);
    for (let t = 0; t < 30; t++) { m.sim.fighters[m.me].health_milli = m.sim.fighters[m.me].max_health() * 1000; m.step(idle()); }
    p.pos = new G.V2i(camp.get('chest').x * 100, camp.get('chest').y * 100);
    m.onInput({ pressed: { interact: true } } as any);
    m.cooldown = 0;
    m.step(idle());
    expect(m.message).toMatch(/Chest opened: /);
    expect(save.chest.gold).toBeGreaterThan(0);
    const xp0 = save.sheet.xp + save.sheet.level * 1e6;
    m.sim.gold = 40;
    m.bank();
    expect(save.sheet.xp + save.sheet.level * 1e6).toBeGreaterThan(xp0);
    expect(m.bank()).toBe('');
  });
  it('a finished Survivor run and a lost siege pay XP', () => {
    const save = mkSave(14);
    const sv = new SurvivorMode({ save, seed: 5 });
    sv.restart();
    for (let t = 0; t < 1500; t++) { sv.sim.fighters[0].health_milli = sv.sim.fighters[0].max_health() * 1000; sv.step(idle()); }
    sv.sim.hazard_hit(0, 100000000);
    for (let t = 0; t < 200; t++) sv.step(idle());
    expect(sv.log.join('|')).toMatch(/Paid: /);
    expect(save.sheet.xp + save.sheet.level * 1e6).toBeGreaterThan(14 * 1e6);
    const bs = mkSave(15);
    const k = new KingdomState();
    k.army.set('grunt', 10);
    k.treasury = 500;
    const b = new BattleMode({ save: bs, kingdom: k, threat: 1, seed: 7 });
    b.restart();
    for (let t = 0; t < 900; t++) { b.sim.fighters[0].health_milli = b.sim.fighters[0].max_health() * 1000; b.step(idle()); }
    b.run.lost = true;
    b.step(idle());
    expect(b.log.join('|')).toMatch(/Paid: /);
    expect(b.log.join('|')).toMatch(/Kingdom: /);
  });
});
