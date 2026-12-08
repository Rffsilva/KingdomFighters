import { beforeEach, describe, expect, it } from 'vitest';
import { PORTRAIT_RATIO, wantsCover } from '../../src/client/orientation';
import { touchLayout } from '../../src/client/touch_layout';
import * as prefs from '../../src/client/touch_prefs';

describe('the turn-your-phone card (orientation_guard.gd)', () => {
  it('covers a touch screen that is taller than wide, by the ratio', () => {
    expect(wantsCover(390, 844, true)).toBe(true);
    expect(wantsCover(844, 390, true)).toBe(false);
    expect(wantsCover(800, 800 * PORTRAIT_RATIO, true)).toBe(false); // a nearly square window (a tablet split screen) is left alone
    expect(wantsCover(800, 800 * PORTRAIT_RATIO + 1, true)).toBe(true);
  });
  it('never covers a screen without touch', () => expect(wantsCover(390, 844, false)).toBe(false));
});

describe('the left-handed layout', () => {
  it('mirrors the buttons into the bottom left corner, keeping their ring shape', () => {
    const a = touchLayout(844, 390, { right: 0, bottom: 0, left: 0 }), b = touchLayout(844, 390, { right: 0, bottom: 0, left: 0 }, true);
    expect(a.normal!.x).toBeGreaterThan(422);
    expect(b.normal!.x).toBeLessThan(422);
    expect(a.normal!.y).toBe(b.normal!.y);
    expect(a.normal!.x + b.normal!.x).toBeCloseTo(844, 5);
    for (const k of Object.keys(a) as (keyof typeof a)[]) expect(a[k]!.x + b[k]!.x).toBeCloseTo(844, 5);
  });
});

class Mem { m = new Map<string, string>(); getItem(k: string) { return this.m.get(k) ?? null; } setItem(k: string, v: string) { this.m.set(k, v); } }
describe('touch preferences', () => {
  beforeEach(() => { (globalThis as any).localStorage = new Mem(); });
  it('the opacity never goes below its floor and is kept', async () => {
    const { vi } = await import('vitest');
    vi.resetModules();
    const p = await import('../../src/client/touch_prefs');
    expect(p.readTouchPrefs()).toEqual({ opacity: 1, haptics: true, leftHanded: false, allGauges: false });
    p.setTouchPref('opacity', 0.05);
    expect(p.readTouchPrefs().opacity).toBe(p.TOUCH_OPACITY_MIN);
    p.setTouchPref('leftHanded', true);
    expect(JSON.parse((globalThis as any).localStorage.getItem(p.TOUCH_PREFS_KEY))).toEqual({ opacity: p.TOUCH_OPACITY_MIN, haptics: true, leftHanded: true, allGauges: false });
  });
});
void prefs;
