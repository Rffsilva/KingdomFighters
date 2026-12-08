// Bundle M1: the creator's options go into the saved look and come back after a save, and the doll's layers follow the look.
import { describe, expect, it } from 'vitest';
import { haveData, setup } from '../game/setup';
import { Game } from '../../src/ui/views/game';
import { creatorData } from '../../src/ui/views/creator';
import { Appearance } from '../../src/game/appearance';
import * as G from '../../src/gd/runtime';
import { dollLayers, toneOf } from '../../src/ui/doll';

(haveData ? describe : describe.skip)('M1 creator options', () => {
  setup();
  const full = () => {
    const a = new Appearance();
    Object.assign(a, { sex: 1, face: 4, hair: 6, skin: 5, hair_color: 8, eye_color: 6, markings: 3, marking_color: 5, clothes_color: 4, armor_dye: 7, jewelry: 6, jewelry_color: 2 });
    return a;
  };
  it('every option lands in the saved look and survives a save and load', () => {
    const g = Game.fresh('cleric', 'Ann');
    g.persist = false;
    const c = creatorData(g);
    expect(c.create('Bea', 'ranger', full())).toBe('');
    const back = Game.fromJSON(JSON.parse(JSON.stringify(g.toJSON())));
    const d = G.toPlain(back.sheet.appearance.to_dict());
    expect(d).toMatchObject({ sex: 1, face: 4, hair: 6, skin: 5, hair_color: 8, eye_color: 6, markings: 3, marking_color: 5, clothes_color: 4, armor_dye: 7, jewelry: 6, jewelry_color: 2 });
  });
  it('a custom color is kept with its part', () => {
    const g = Game.fresh('cleric', 'Ann'); g.persist = false;
    const a = full(); a.set_custom('hair_color', { r: 1, g: 0, b: 0, a: 1, to_html: () => 'ff0000' } as any, 10);
    expect(creatorData(g).create('Cy', 'cleric', a)).toBe('');
    expect(g.sheet.appearance.custom.$get('hair_color')).toMatch(/#ff0000/i);
  });
  it('the weapon pick starts the fighter with that weapon, and the wardrobe changes the look only', () => {
    const g = Game.fresh('barbarian', 'Ann'); g.persist = false;
    const c = creatorData(g);
    const ws = c.weapons('barbarian');
    expect(ws.length).toBeGreaterThan(0);
    c.create('Dax', 'barbarian', new Appearance(), ws[ws.length - 1].id);
    expect(String(g.sheet.weapons[0].id)).toBe(ws[ws.length - 1].id);
    const level = g.sheet.level;
    const cur = c.current()!;
    expect(cur.name).toBe('Dax');
    const look = full(); c.restyle(look);
    expect(g.sheet.appearance.markings).toBe(3);
    expect(g.sheet.name).toBe('Dax'); expect(g.sheet.level).toBe(level);
  });
  it('the doll draws a layer for markings, jewelry and a beard, and takes tones from the look', () => {
    const l: any = { ...full() };
    const names = dollLayers(l, 'S', null).map((x) => x.name);
    expect(names).toContain('human/female/mark_3_S'); expect(names).toContain('human/female/jewel_6_S');
    const male = dollLayers({ ...l, sex: 0, facial_hair: 2, markings: 0 }, 'SW', null).map((x) => x.name);
    expect(male).toContain('human/male/beard_2_SE');
    expect(dollLayers(l, 'S', { helm: 'horned_helm' }).map((x) => x.name)).not.toContain('human/female/hair_6_S');
    expect(toneOf({ ...l, hair_color: 0 }, 'hair_color')).not.toBe(toneOf({ ...l, hair_color: 9 }, 'hair_color'));
  });
});
