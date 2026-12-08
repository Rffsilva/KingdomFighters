// The keep's view-models on a real saved Kingdom: throne, Great Tree, estate, roll; the retry rule and the guide's stops.
import { describe, expect, it } from 'vitest';
import { haveData, setup } from '../game/setup';
import { demoGame } from '../../src/ui/views/demo';
import { estateData, ledgerLine, rollData, throneData, treeData, treeOpen, amountText } from '../../src/ui/views/keep';
import { retryTarget } from '../../src/modes/kingdom_mode';
import { DungeonRun } from '../../src/game/dungeon_run';
import { nextText, spotOf, arrowAngle } from '../../src/modes/guidance';

(haveData ? describe : describe.skip)('keep view-models', () => {
  setup();

  it('throne: gifts reach the treasury and the ledger, newest first', () => {
    const g = demoGame();
    g.chest.gold = 5000;
    const t = throneData(g), before = t.treasury;
    expect(t.give(1000)).toBe('');
    expect(throneData(g).treasury).toBe(before + 1000);
    expect(throneData(g).ledger[0]).toMatch(/gave 1,000 gold/);
    expect(t.give(10 ** 9)).not.toBe('');
  });

  it('ledger lines read like the Godot page', () => {
    const e = (o: any) => ({ get: (k: string) => o[k] });
    expect(ledgerLine(e({ kind: 'spend', who: 'Ana', amount: 5, what: 'a wall' }))).toBe('Ana spent 5 gold on a wall.');
    expect(ledgerLine(e({ kind: 'income', amount: 7, what: '' }))).toBe("7 gold came in from the Kingdom's holdings.");
    expect(amountText('percent', 15, true)).toBe('+15%');
  });

  it('tree: spend after renown, the gate holds, refund gives them back', () => {
    const g = demoGame();
    const tr = treeData(g, () => []);
    const first = tr.branches[0].passives[0], second = tr.branches[0].passives[1];
    expect(tr.branches.reduce((n, b) => n + b.passives.length, 0)).toBe(27);
    g.kingdom.renown = 10 ** 7;
    const t2 = treeData(g, () => []);
    expect(t2.points).toBeGreaterThan(0);
    expect(treeOpen(g, [])).toBe(true);
    expect(t2.buy(second.id)).toMatch(/Needs/);
    expect(t2.buy(first.id)).toBe('');
    expect(treeData(g).spent).toBe(1);
    expect(t2.recommend()).toBe('');
    expect(treeData(g).points).toBe(0);
    expect(t2.refund()).toBe('Every point is back.');
    expect(treeData(g).spent).toBe(0);
  });

  it('estate: six plots, a plot opens with the Keep, a build is ordered', () => {
    const g = demoGame();
    g.chest.realm.goods.set('timber', 100000); g.chest.realm.goods.set('stone', 100000); g.chest.realm.treasury = 10 ** 6;
    const e = estateData(g);
    expect(e.plots.length).toBe(6);
    const open = e.plots.findIndex((p) => !p.opensAt);
    expect(open).toBeGreaterThanOrEqual(0);
    const closed = e.plots.findIndex((p) => p.opensAt);
    if (closed >= 0) expect(e.detail(closed, 'mill').problem).toMatch(/Opens at Keep/);
    expect(e.build(open, 'mill')).toBe('');
    expect(estateData(g).plots[open].id).toBe('mill');
  });

  it('roll: swear a level 10 fighter, two at most, a low one is refused', () => {
    const g = demoGame();
    const mk = (name: string, level: number) => { const s = g.sheet.constructor.from_dict(g.sheet.to_dict(true)); s.name = name; s.level = level; return s; };
    const sheets = [mk('Ana', 12), mk('Bo', 12), mk('Cy', 12), mk('Di', 3)];
    const r = rollData(g, () => sheets);
    expect(r.toggle('Di')).toMatch(/level/);
    expect(r.toggle('Ana')).toMatch(/sworn in/);
    expect(r.toggle('Bo')).toMatch(/sworn in/);
    expect(r.toggle('Cy')).toMatch(/already/);
    expect(rollData(g, () => sheets).count).toBe(2);
    expect(r.toggle('Ana')).toMatch(/off the roll/);
    expect(rollData(g, () => sheets).rows.find((x) => x.name === 'Bo')!.sworn).toBe(true);
  });

  it('retry goes to the same floor or Depth', () => {
    const t = DungeonRun.THEMES[2];
    expect(retryTarget(new DungeonRun(t, t.level_of_floor(2), 5, [], 0))).toEqual({ theme: 2, floor: 2, deep: 0 });
    expect(retryTarget(DungeonRun.deep(3, 5, [])).deep).toBe(3);
  });

  it('guide: a quest names its stop, a words line, an arrow angle', () => {
    expect(spotOf({ spot: 'trainer' })).toBe('trainer');
    expect(spotOf({ goal: 'flag', key: 'visit_bank' })).toBe('');
    expect(nextText('table')).toBe("Next: the builders' table");
    expect(spotOf(null)).toBe('');
    expect(nextText('armory')).toBe('Next: the Armory');
    expect(nextText('')).toBe('');
    expect(Math.round(arrowAngle({ x: 0, y: 0 }, { x: 10, y: 0 }) * 100)).toBe(0);
    expect(arrowAngle({ x: 0, y: 0 }, { x: 0, y: 10 })).toBeGreaterThan(1.5);
  });
});
