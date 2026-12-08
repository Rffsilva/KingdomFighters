// Bundle M1: gear tiles show the tier as diamonds, one stone per attribute, the +level and a cut mark; the chest reveal and the Survivor card art.
import { beforeAll, describe, expect, it } from 'vitest';
import { installFakeDom, type FakeNode } from './fake_dom';
import { glyphOf } from '../../src/ui/card_icons';

describe('M1 tiles', () => {
  let tileMarks: any;
  beforeAll(async () => { installFakeDom(); ({ tileMarks } = await import('../../src/ui/kit')); });
  it('a tile shows tier diamonds, attribute stones, +level and a cut mark', () => {
    const wrap = { all: () => [] as FakeNode[] };
    const marks: FakeNode[] = tileMarks({ tier: 3, attrs: 2, level: 7, cut: 'Berserker' });
    const holder: any = { children: marks, all() { return marks.flatMap((m: any) => [m, ...m.all()]); } };
    void wrap;
    const classes = (c: string) => holder.all().filter((n: FakeNode) => n.className.split(' ').includes(c));
    expect(classes('pip').length).toBe(3);
    expect(classes('stone').length).toBe(2);
    expect(classes('lvl')[0].children[0].data).toBe('+7');
    expect(classes('cutmark')[0].children[0].data).toBe('B');
  });
  it('a plain tile carries no marks', () => {
    expect(tileMarks({}).length).toBe(0);
  });
  it('a card names its glyph: axis, boon, stat, magnet, upgrade, Second Breath', () => {
    expect(glyphOf({ kind: 'empower', axis: 'damage' })).toBe('axis_damage');
    expect(glyphOf({ kind: 'boon', boon: 'speed' })).toBe('boon_speed');
    expect(glyphOf({ kind: 'stat', stat: 5 })).toBe('stat_health');
    expect(glyphOf({ kind: 'stat', stat: 0 })).toBe('stat_strength');
    expect(glyphOf({ kind: 'magnet' })).toBe('magnet');
    expect(glyphOf({ kind: 'upgrade' })).toBe('mark_up');
    expect(glyphOf({ kind: 'evolve' })).toBe('mark_evolve');
    expect(glyphOf({ kind: 'heal' })).toBe('potion_health');
  });
});
