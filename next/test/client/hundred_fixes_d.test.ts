// Fixes of the 100 fixes round (bundle D): input held through a menu, a pad that went away, settings read back out of range, the
// Duel Pit's card, the tutorial's Restart, the vault sync trying again.
import { describe, expect, it } from 'vitest';
import { setup, haveData } from '../game/setup';
import { Input } from '../../src/client/input';
import { SettingsStore } from '../../src/ui/views/settings';
import { GameAudio } from '../../src/client/audio';
import { DuelMode } from '../../src/modes/duel_pit';
import { TutorialMode } from '../../src/modes/tutorial_mode';
import { OnlineSession, TOKEN_KEY } from '../../src/online/session';
import { SimInput } from '../../src/sim/sim_input';

const fakeWindow = (): any => {
  const L: Record<string, ((e: any) => void)[]> = {};
  return { addEventListener: (t: string, f: any) => { (L[t] ??= []).push(f); }, fire: (t: string, e: any = {}) => (L[t] ?? []).forEach((f) => f({ preventDefault() {}, ...e })) };
};
const withPads = (pads: any[]) => { Object.defineProperty(globalThis, 'navigator', { value: { getGamepads: () => pads }, configurable: true }); };

describe('Input', () => {
  it('a key held through a menu does not fire when the menu closes', () => {
    withPads([]);
    const w = fakeWindow(), input = new Input(w);
    input.enabled = false;
    w.fire('keydown', { code: 'KeyP' });
    input.poll();
    input.enabled = true;
    expect(input.poll().pressed.interact).toBe(false);
    w.fire('keyup', { code: 'KeyP' });
    input.poll();
    w.fire('keydown', { code: 'KeyP' });
    expect(input.poll().pressed.interact).toBe(true);
  });
  it('a pad that is gone (connected false) is not read', () => {
    const buttons = Array.from({ length: 16 }, () => ({ pressed: false, value: 0 }));
    buttons[2] = { pressed: true, value: 1 };
    withPads([{ connected: false, axes: [1, 0], buttons }]);
    const input = new Input(fakeWindow());
    const r = input.poll();
    expect(r.held.normal).toBe(false);
    expect(r.moveX).toBe(0);
  });
  it('focus lost lets go of keys and touch buttons', () => {
    withPads([]);
    const w = fakeWindow(), input = new Input(w);
    w.fire('keydown', { code: 'KeyD' });
    input.setTouchButton('dodge', true);
    input.setTouchMove(1, 0);
    w.fire('blur');
    const r = input.poll();
    expect(r.moveX).toBe(0);
    expect(r.held.dodge).toBe(false);
  });
  it('letting go of the stick does not make a keyboard player a touch player', () => {
    withPads([]);
    const input = new Input(fakeWindow());
    input.device = 'keyboard';
    input.setTouchMove(0, 0);
    input.setTouchButton('normal', false);
    expect(input.device).toBe('keyboard');
  });
});

describe('Settings and audio', () => {
  it('a saved volume out of range is brought back to 0..1', () => {
    const store: any = { getItem: () => JSON.stringify({ music: 7, effects: -2, hints: false }), setItem() {} };
    const s = new SettingsStore(store);
    expect(s.values.music).toBe(1);
    expect(s.values.effects).toBe(0);
    expect(s.values.hints).toBe(false);
  });
  it('closing audio that never started is harmless', () => {
    expect(() => new GameAudio().close()).not.toThrow();
  });
});

(haveData ? describe : describe.skip)('Duel Pit and Tutorial', () => {
  setup();
  it('under the result card the fighter stands still', () => {
    const duel = new DuelMode(() => 1);
    duel.restart();
    duel.outcome = 'won';
    const before = duel.sim.fighters[0].pos.x;
    const inp = new SimInput(); inp.move_dir = 0;
    for (let i = 0; i < 30; i++) duel.step(inp);
    expect(duel.sim.fighters[0].pos.x).toBe(before);
  });
  it('the tutorial\'s Restart starts the lesson again, it does not play the demo', () => {
    const t = new TutorialMode(0);
    t.restart();
    const first = t.runner;
    t.restart();
    expect(t.runner).not.toBe(first);
    expect((t as any).demo).toBeNull();
    expect(t.restartLabel()).toBe('Restart the lesson');
  });
});

describe('Online sign-in kept when the server is out of reach', () => {
  it('a server that cannot be reached keeps the saved sign-in and says why', async () => {
    const m: Record<string, string> = { [TOKEN_KEY]: 'tok' };
    Object.defineProperty(globalThis, 'localStorage', { value: { getItem: (k: string) => m[k] ?? null, setItem: (k: string, v: string) => { m[k] = v; }, removeItem: (k: string) => { delete m[k]; } }, configurable: true });
    const s = new OnlineSession('ws://x', () => null, false, () => { throw new Error('down'); });
    expect(await s.resume()).toBe(false);
    expect(m[TOKEN_KEY]).toBe('tok');
    expect(s.notice).toContain('Could not reach');
  });
});
