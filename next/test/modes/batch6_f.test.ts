// Bug batch 6, bundle F (runs, round 2): what each fix of next/BATCH6_F.md holds.
import { afterEach, describe, expect, it, vi } from 'vitest';
import { haveData, setup } from './../game/setup';

const sfxCalls: string[] = [];
vi.mock('../../src/client/sfx', async (orig) => {
  const real: any = await orig();
  return { ...real, sfx: (n: string) => { sfxCalls.push(n); }, fall: (n: string) => { sfxCalls.push(n); } };
});

import { CardOverlay } from '../../src/modes/card_overlay';
import { ResultOverlay } from '../../src/modes/result_overlay';
import { SurvivorMode } from '../../src/modes/survivor_mode';
import { SimInput } from '../../src/sim/sim_input';
import { newSheet } from '../../src/client/local_save';
import { AccountChest } from '../../src/sim/account_chest';

/** A page with just enough in it for the two overlays: elements that take children and styles, a pad that tests move. */
function fakePage() {
  const mk = (): any => {
    const el: any = { style: { cssText: '' }, dataset: {}, children: [] as any[], textContent: '', innerHTML: '',
      append(...c: any[]) { el.children.push(...c); }, prepend(...c: any[]) { el.children.unshift(...c); }, appendChild(c: any) { el.children.push(c); },
      remove() {}, focus() { (globalThis as any).document.activeElement = el; }, addEventListener() {}, removeEventListener() {},
      querySelectorAll: (sel: string) => (sel === '[data-card]' ? el.children.flatMap((r: any) => r.children ?? []).filter((c: any) => c.dataset?.card !== undefined) : []),
      querySelector: () => null, contains: () => false, setAttribute() {}, getAttribute: () => null };
    return el;
  };
  const pad: any = { connected: true, mapping: 'standard', id: 'pad', index: 0, axes: [0, 0, 0, 0], buttons: Array.from({ length: 17 }, () => ({ pressed: false, value: 0 })) };
  const raf: Array<() => void> = [];
  (globalThis as any).document = { createElement: mk, body: { append() {}, appendChild() {} }, activeElement: null, querySelector: () => null };
  (globalThis as any).window = { addEventListener() {}, removeEventListener() {} };
  (globalThis as any).requestAnimationFrame = (f: () => void) => { raf.push(f); return raf.length; };
  Object.defineProperty(globalThis, 'navigator', { value: { getGamepads: () => [pad] }, configurable: true });
  return { pad, raf };
}
afterEach(() => { delete (globalThis as any).document; delete (globalThis as any).window; delete (globalThis as any).requestAnimationFrame; });

const card = (title: string): any => ({ get: (k: string) => (k === 'title' ? title : k === 'text' ? 't' : k === 'kind' ? 'empower' : undefined) });

describe('batch 6 F: a stick held when a card opens does not pick the next card', () => {
  it('the cards open on the first card although the stick was held right, and move once it is let go and pushed again', () => {
    const { pad } = fakePage();
    const cards = new CardOverlay();
    pad.axes[0] = 1; // the stick that was running the fighter
    cards.show([card('a'), card('b'), card('c')], 'Run level 1', () => {});
    cards.pollPad();
    expect((cards as any).index).toBe(0);
    pad.axes[0] = 0; cards.pollPad();
    pad.axes[0] = 1; cards.pollPad();
    expect((cards as any).index).toBe(1);
  });
  it('the pad A held at the moment the cards open does not pick at once', () => {
    const { pad } = fakePage();
    const picked: number[] = [];
    const cards = new CardOverlay();
    pad.buttons[0].pressed = true;
    cards.show([card('a'), card('b')], 'Run level 1', (i) => picked.push(i));
    (cards as any).lockedUntil = 0;
    cards.pollPad();
    expect(picked).toEqual([]);
  });
});

describe('batch 6 F: a stick held when the result card opens does not move its focus to Back', () => {
  it('Play again keeps the focus, then a new push moves it', () => {
    const { pad, raf } = fakePage();
    const res = new ResultOverlay();
    pad.axes[0] = 1; // still running right when the fighter fell
    res.show('You fell', false, ['Act 1'], [{ label: 'Play again', run() {} }, { label: 'Back', run() {} }]);
    expect((res as any).padHeld).toBe(true);
    raf.shift()!();
    expect((res as any).padHeld).toBe(true);
    pad.axes[0] = 0; raf.shift()!();
    expect((res as any).padHeld).toBe(false);
  });
});

(haveData ? describe : describe.skip)('batch 6 F: Survivor jingles', () => {
  setup();
  it('leaving or restarting in the middle of a run pays quietly (no defeat jingle); a fall still has one', () => {
    const m: Record<string, string> = {};
    (globalThis as any).localStorage = { getItem: (k: string) => m[k] ?? null, setItem: (k: string, v: string) => { m[k] = v; }, removeItem: (k: string) => { delete m[k]; } };
    const save = { sheet: newSheet('barbarian', 1), chest: new AccountChest() };
    const run = new SurvivorMode({ save, seed: 3 });
    run.restart();
    for (let i = 0; i < 300; i++) run.step(new SimInput());
    sfxCalls.length = 0;
    run.restart(); // the pause menu's Restart settles the old run
    expect(sfxCalls).not.toContain('jingle_defeat');
    expect(sfxCalls).not.toContain('jingle_victory');
    // A run that really ended plays its jingle.
    run.run.fell = true;
    (run as any).settled = false;
    (run as any).settle();
    expect(sfxCalls).toContain('jingle_defeat');
  });
});

describe('batch 6 F: the HUD hint on a phone', () => {
  it('the top-centre line sits below the tracked quest note (source layout)', async () => {
    const fs = await import('node:fs');
    const src = fs.readFileSync(new URL('../../src/client/hud.ts', import.meta.url), 'utf8');
    expect(src).toContain(': 70) * ui');
  });
});
