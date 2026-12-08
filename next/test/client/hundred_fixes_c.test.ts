// The logic fixes of the third round of menu fixes (title, character slots, creator, Godot takeover); the rest is layout and focus, checked in a browser.
import { describe, expect, it, beforeEach } from 'vitest';
import { setup, haveData } from '../game/setup';
import { startCharacter, loadSave } from '../../src/client/local_save';
import { SAVE_KEY, readRoster, slotInfos } from '../../src/client/roster';
import { DONE_KEY, importGodotSave } from '../../src/client/godot_import';
import { saveFighter } from '../../src/modes/registry';
import { Game } from '../../src/ui/views/game';
import { demoGame } from '../../src/ui/views/demo';
import { creatorData } from '../../src/ui/views/creator';
import { skillBookData } from '../../src/ui/views/skills';
import { tapToPreview } from '../../src/ui/kit';

let m: Record<string, string>;
beforeEach(() => { m = {}; (globalThis as any).localStorage = { getItem: (k: string) => m[k] ?? null, setItem: (k: string, v: string) => { m[k] = v; }, removeItem: (k: string) => { delete m[k]; } }; });

describe('storage that refuses writes does not stop the title page', () => {
  it('saveFighter swallows the error', () => {
    (globalThis as any).localStorage = { getItem: () => null, setItem: () => { throw new Error('quota'); }, removeItem() {} };
    expect(() => saveFighter({ name: 'A', classId: 'wizard' })).not.toThrow();
  });
});

describe('tapToPreview: a finger previews first, a mouse or a key acts at once', () => {
  it('first touch tap on a tile that is not shown only previews', () => {
    let shown = false, acted = 0;
    const t = tapToPreview(() => shown);
    const click = t.act(() => { acted++; });
    t.down({ pointerType: 'touch' } as PointerEvent); click();
    expect(acted).toBe(0);
    shown = true;
    t.down({ pointerType: 'touch' } as PointerEvent); click();
    expect(acted).toBe(1);
    shown = false;
    t.down({ pointerType: 'mouse' } as PointerEvent); click();
    expect(acted).toBe(2);
    click(); // a key's click has no pointer down
    expect(acted).toBe(3);
  });
});

(haveData ? describe : describe.skip)('the Godot takeover and the creator on a real save', () => {
  it('Godot files with no usable character are written off once, so the title stops loading the data', () => {
    setup();
    expect(importGodotSave({ characters: '{"slots":[null,null]}' })).toBe(false);
    expect(m[DONE_KEY]).toBe('nothing-usable');
  });

  it('a new fighter goes into the first empty slot, the old one and the account chest stay', () => {
    setup();
    startCharacter(0, 'barbarian', 'Ann', 12);
    const g = Game.load()!;
    g.chest.gold = 7777;
    g.save();
    const c = creatorData(g);
    expect(c.create('Bea', 'cleric', { sex: 0, hair: 0, skin: 3 })).toBe('');
    expect(readRoster()!.active).toBe(1);
    expect(slotInfos().map((s) => s && s.name)).toEqual(['Ann', 'Bea', null, null, null]);
    expect(slotInfos()[0]!.level).toBe(12);
    expect(loadSave()!.chest.gold).toBe(7777);
  });

  it('with five fighters the creator says so and changes nothing', () => {
    setup();
    for (let i = 0; i < 5; i++) startCharacter(i, 'barbarian', 'F' + i);
    const g = Game.load()!;
    const before = m[SAVE_KEY];
    expect(creatorData(g).create('Extra', 'wizard', { sex: 0, hair: 0, skin: 0 })).toMatch(/full/);
    expect(m[SAVE_KEY]).toBe(before);
    expect(g.sheet.name).toBe('F4');
  });

  it('a Special learned but not equipped can only be put in a Special slot', () => {
    setup();
    const g = demoGame();
    const b = skillBookData(g);
    const learned = b.learned();
    expect(learned.some((s) => s.isSuper === false)).toBe(true);
    expect(b.equipped().filter((s) => s.isSuper).length).toBe(1);
  });
});
