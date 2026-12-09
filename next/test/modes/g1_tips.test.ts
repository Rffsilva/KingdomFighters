import { beforeAll, beforeEach, describe, expect, it } from 'vitest';
import { SimInput } from '../../src/sim/sim_input';
import { SurvivorMode } from '../../src/modes/survivor_mode';
import { RunCoach, MIN_TICKS } from '../../src/modes/run_coach';
import { TipTracker, SETTLE_TICKS, SHOW_TICKS, takeLegendRun, resetTips } from '../../src/modes/tip_tracker';
import { combatAskDue, markCombatAsked } from '../../src/modes/combat_ask';
import { haveData, setup } from '../game/setup';

class Mem { m = new Map<string, string>(); getItem(k: string) { return this.m.get(k) ?? null; } setItem(k: string, v: string) { this.m.set(k, v); } removeItem(k: string) { this.m.delete(k); } }
beforeEach(() => { (globalThis as any).localStorage = new Mem(); });

describe('the run lesson', () => {
  const coach = (o: Partial<RunCoach>) => Object.assign(new RunCoach(), { enabled: true, ticks: MIN_TICKS }, o);
  it('a run under thirty seconds teaches nothing', () => expect(coach({ ticks: MIN_TICKS - 1, hits_taken: 0 }).lesson()).toBe(''));
  it('a Super ready and never used comes first', () => {
    expect(coach({ has_super: true, supers_used: 0, super_ready_ticks: 900, hits_taken: 20, hits_while_acting: 20 }).lesson()).toMatch(/never used your Super.*15 seconds/);
  });
  it('then hits taken mid swing, then no block, then no dash, then too little Stamina to dodge, then no Special, else a clean run', () => {
    expect(coach({ hits_taken: 10, hits_while_acting: 5 }).lesson()).toMatch(/5 of the 10 hits/);
    expect(coach({ hits_taken: 10, hits_while_acting: 1, blocks: 0 }).lesson()).toMatch(/never blocked/);
    expect(coach({ hits_taken: 10, hits_while_acting: 1, blocks: 3, dashes: 0 }).lesson()).toMatch(/never dashed/);
    expect(coach({ hits_taken: 4, no_dodge_ticks: 600 }).lesson()).toMatch(/too little Stamina to dodge for 10 seconds/);
    expect(coach({ hits_taken: 4, has_special: true }).lesson()).toMatch(/never used a Special/);
    expect(coach({ hits_taken: 1 }).lesson()).toBe('A clean run: you took only 1 hit. Keep fighting like this.');
    expect(coach({ hits_taken: 5 }).lesson()).toBe('');
  });
  it('never speaks of a Perfect Block (the reward is gone)', () => {
    expect(coach({ hits_taken: 10, hits_while_acting: 0 }).lesson()).not.toMatch(/perfect|parry/i);
  });
});

describe('the legend and the hints', () => {
  it('the legend shows in the first three runs of a device, once the Hints switch is on', () => {
    expect([takeLegendRun(), takeLegendRun(), takeLegendRun(), takeLegendRun()]).toEqual([true, true, true, false]);
    resetTips();
    expect(takeLegendRun()).toBe(true);
  });
  it('a tracker with Hints off shows no legend and no tip', () => {
    const t = new TipTracker(() => false); t.enabled = true; t.startRun();
    expect(t.legend).toBe(false);
  });
});

describe('the Combat options card', () => {
  it('is asked once after a run, and never again once asked', () => {
    Object.defineProperty(globalThis, 'navigator', { value: { webdriver: false }, configurable: true });
    (globalThis as any).location = { search: '' };
    expect(combatAskDue(true, 1, [])).toBe(true);
    expect(combatAskDue(false, 1, [])).toBe(false);
    expect(combatAskDue(false, 2, [])).toBe(true);
    markCombatAsked();
    expect(combatAskDue(true, 5, [])).toBe(false);
  });
  it('a script-driven browser is not asked unless the address says so', () => {
    Object.defineProperty(globalThis, 'navigator', { value: { webdriver: true }, configurable: true });
    (globalThis as any).location = { search: '' };
    expect(combatAskDue(true, 1, [])).toBe(false);
    (globalThis as any).location = { search: '?ask=1' };
    expect(combatAskDue(true, 1, [])).toBe(true);
  });
});

describe.skipIf(!haveData)('in a fight', () => {
  beforeAll(() => setup());
  it('tips: too little Stamina to dodge after the state settles, one at a time, each once per device, none with Hints off', () => {
    const m = new SurvivorMode({ preset: 'barbarian', level: 12, seed: 5 });
    m.restart();
    const sim = m.sim, f = sim.fighters[0];
    const t = new TipTracker(() => true); t.enabled = true;
    f.stamina_milli = 0;
    for (let i = 0; i < SETTLE_TICKS - 1; i++) t.observe(sim, 0);
    expect(t.text).toBe('');
    t.observe(sim, 0);
    expect(t.text).toMatch(/Not enough Stamina to dodge/);
    expect(t.ticks).toBe(SHOW_TICKS);
    const first = t.text;
    for (let i = 0; i < SHOW_TICKS + 5; i++) t.observe(sim, 0); // gone after six seconds; the same tip is not told again
    expect(t.text === first).toBe(false);
    const off = new TipTracker(() => false); off.enabled = true;
    f.stamina_milli = 0;
    for (let i = 0; i < 100; i++) off.observe(sim, 0);
    expect(off.text).toBe('');
  });
  it('the Survivor mode feeds its coach and tracker each tick', () => {
    const m = new SurvivorMode({ preset: 'barbarian', level: 12, seed: 5 });
    m.restart();
    for (let i = 0; i < 40; i++) m.step(new SimInput());
    expect(m.lesson.ticks).toBe(40);
  });
});
