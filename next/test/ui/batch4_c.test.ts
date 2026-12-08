// Bug batch 4, bundle C: the menus say what the character has. Pure parts and view-models only (src/ui has no DOM test environment).
import { describe, expect, it } from 'vitest';
import { haveData, setup } from '../game/setup';
import { demoGame } from '../../src/ui/views/demo';
import { armoryData } from '../../src/ui/views/armory';
import { skillBookData } from '../../src/ui/views/skills';
import { trainerData } from '../../src/ui/views/npcs';
import { UiGate } from '../../src/client/ui_sounds';

(haveData ? describe : describe.skip)('batch 4 C: menu truth', () => {
  setup();

  it('the Trainer says how many points a level gives (the rule, not a fixed 3)', () => {
    const g = demoGame();
    const t = trainerData(g);
    expect(t.perLevel()).toBe(g.rules.stat_points_per_level);
    expect(t.perLevel()).toBeGreaterThan(0);
  });

  it('a Super card names its bars, a Special its Mana', () => {
    const g = demoGame();
    const book = skillBookData(g);
    const supers = book.equipped().filter((s) => s.isSuper);
    expect(supers.length).toBeGreaterThan(0);
    for (const s of supers) expect(s.bars).toBeGreaterThanOrEqual(1);
    for (const s of book.equipped().filter((x) => !x.isSuper)) expect(s.bars).toBe(0);
  });

  it('the Armory lists the set bonuses on now', () => {
    const g = demoGame();
    const lines = armoryData(g).bonuses();
    expect(Array.isArray(lines)).toBe(true);
    for (const l of lines) expect(l).toMatch(/\d+: /);
  });
});

describe('batch 4 C: one sound for one press', () => {
  it('a press sound closes the quiet window of the focus step that follows', () => {
    const gate = new UiGate();
    expect(gate.allowed('ui_select', 1000, 100)).toBe(true);
    expect(gate.allowed('ui_move', 1010, 101)).toBe(false);
    expect(gate.allowed('ui_move', 1300, 120)).toBe(true);
  });
});
