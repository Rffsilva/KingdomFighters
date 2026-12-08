import { readFileSync } from 'node:fs';
import { describe, expect, it } from 'vitest';

// The menus are DOM code and the suite has no DOM: these check the source for the causes that were fixed (the browser checks are in BATCH3_C2.md).
const src = (p: string) => readFileSync(new URL(`../../src/${p}`, import.meta.url), 'utf8');

describe('batch 3 C round 2: menus', () => {
  it('Trainer, Gambler, Bank and the Blacksmith keep focusable buttons when they cannot act', () => {
    const s = src('ui/screens/npcs.ts');
    expect(s).not.toMatch(/\bdisabled:/);
    expect(s.match(/"aria-disabled"/g)?.length).toBeGreaterThanOrEqual(4);
  });
  it('the Blacksmith keeps its selection by id, not by a ref that an upgrade replaces', () => {
    const s = src('ui/screens/npcs.ts');
    expect(s).toContain('p.id === sel.id');
    expect(s).not.toContain('p.ref === sel.ref');
  });
  it('Info and the Quests tab show only Back (and Tab where it has tabs)', () => {
    expect(src('ui/screens/npcs.ts')).toMatch(/focus: "\.card", hints: \[\{ key: "LB", label: "Tab" \}, \{ key: "B", label: "Back" \}\]/);
    expect(src('ui/screens/skills.ts')).toContain('tab === 2 ? TABS_ONLY');
  });
  it('the creator ignores a click on the backdrop', () => {
    expect(src('ui/screens/creator.ts')).toContain('keepOnOutsideClick: true');
    expect(src('ui/stack.ts')).toContain('!this.top?.keepOnOutsideClick');
  });
  it('a hub page leaving does not turn the Fullscreen switch off', () => {
    expect(src('hub_main.ts')).toContain('!leaving');
  });
});
