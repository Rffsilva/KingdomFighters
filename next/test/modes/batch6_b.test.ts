// Bug batch 6, bundle B (runs): what each fix of next/BATCH6_B.md holds.
import { describe, expect, it } from 'vitest';
import { haveData, setup } from './../game/setup';
import { RunCoach } from '../../src/modes/run_coach';
import { FightNotes } from '../../src/modes/fight_notes';
import { TutorialMode } from '../../src/modes/tutorial_mode';
import { SurvivorMode } from '../../src/modes/survivor_mode';
import { SimInput } from '../../src/sim/sim_input';
import { newSheet } from '../../src/client/local_save';
import { AccountChest } from '../../src/sim/account_chest';

const memory = () => { const m: Record<string, string> = {}; (globalThis as any).localStorage = { getItem: (k: string) => m[k] ?? null, setItem: (k: string, v: string) => { m[k] = v; }, removeItem: (k: string) => { delete m[k]; } }; };

describe('batch 6 B: the run coach counts a shield that held as a block', () => {
  it('a "parry" event on me is a block, so a shield player is never told "never blocked"', () => {
    const coach = new RunCoach();
    coach.enabled = true;
    const fighter = { status: 0, supers: () => [], specials: () => [], stamina_milli: 100000, action_serial: 0 };
    const sim = { fighters: [fighter], super_cost_milli: () => 0, dodge_cost_milli: () => 0 };
    const ev = (type: string) => ({ type, target: 0 });
    coach.observe(sim, 0, [ev('parry'), ev('block'), ev('hit')]);
    expect(coach.blocks).toBe(2);
    expect(coach.hits_taken).toBe(1);
  });
});

describe('batch 6 B: the tip note follows the device', () => {
  it('the place of the tip is set for touch and set back for keys', () => {
    const els: any[] = [];
    const mk = () => { const el: any = { style: { cssText: '' }, replaceChildren() {}, textContent: '' }; els.push(el); return el; };
    (globalThis as any).document = { createElement: mk, body: { appendChild() {} } };
    const notes = new FightNotes();
    const t: any = { text: 'a tip', ticks: 30, legend: false };
    notes.update(t, (a) => a, true);
    expect(els[0].style.left).toBe('14px');
    expect(els[0].style.top).toBe('92px');
    notes.update(t, (a) => a, false);
    expect(els[0].style.left).toBe('50%');
    expect(els[0].style.top).toBe('auto');
    expect(els[0].style.bottom).toBe('150px');
    delete (globalThis as any).document;
  });
});

(haveData ? describe : describe.skip)('batch 6 B: the Tutorial names the Skill buttons', () => {
  setup();
  it('{special_1} is a key or a name, never the raw word', () => {
    const mode = new TutorialMode(0, undefined);
    mode.legend = () => 'Q';
    expect(mode.text('Press {special_1}, then {special_2} and {special_3}.')).toBe('Press Q, then Q and Q.');
    mode.legend = () => '';
    expect(mode.text('Press {special_1}.')).toBe('Press Special 1.');
    expect(mode.text('{super} {dodge} {unique}')).toBe('Super Dodge Unique');
    mode.destroy();
  });
});

(haveData ? describe : describe.skip)('batch 6 B: shield classes and Survivor', () => {
  setup();
  it('a shield class has the AUTO tag on its Unique (the game fires its tap strike)', () => {
    const m = new SurvivorMode({ archetype: 'barbarian', level: 10, seed: 3 });
    m.restart();
    m.step(new SimInput());
    const hud: any = m.snapshot().hud;
    expect(hud.uniqueBlocks).toBeUndefined();
    expect(hud.autoMask & 2).toBe(2);
  });
  it('a tab closed in the middle of a run pays what it earned, once', () => {
    memory();
    const save = { sheet: newSheet('barbarian', 1), chest: new AccountChest() };
    const m = new SurvivorMode({ save, seed: 3 });
    m.restart();
    for (let i = 0; i < 600; i++) m.step(new SimInput());
    m.settleOnClose();
    expect(m.log.filter((l) => l.startsWith('Paid:')).length).toBe(1);
    m.settleOnClose();
    m.leave();
    expect(m.log.filter((l) => l.startsWith('Paid:')).length).toBe(1);
  });
});

describe('batch 6 B: the HUD', () => {
  it('the XP strip sits under the Stamina bar (source layout), and gold reads with separators', async () => {
    const fs = await import('node:fs');
    const src = fs.readFileSync(new URL('../../src/client/hud.ts', import.meta.url), 'utf8');
    // Stamina ends at 2.2 bars + 9 px under the top of Health; the XP strip starts below that.
    expect(src).toContain('const yx = by + bh * 2.2 + 12 * ui;');
    expect(src).toContain('Number(v.gold).toLocaleString("en-US")');
  });
});
