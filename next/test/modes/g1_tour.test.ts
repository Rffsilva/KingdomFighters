import { describe, expect, it } from 'vitest';
import { closedIds, closedReason, isOpen } from '../../src/modes/stop_reveal';
import { TourFlow, type Stop, type TourEnv } from '../../src/modes/tour_flow';

const sheet = (level: number, done: string[] = []) => ({ level, quests_done: done });
const stop = (id: string, spot: string, first_step = 0): Stop => ({ id, spot, title: id, intro: 'i', instruction: 'go ' + id, hint: 'h', first_step });
function env(opts: { level?: number; done?: string[]; offered?: boolean } = {}) {
  const done = new Set(opts.done ?? []);
  let offered = !!opts.offered, welcomed = !!opts.done?.length;
  const e: TourEnv = {
    stops: [stop('quests', 'helper', 1), stop('armory', 'armory', 2), stop('blacksmith', 'blacksmith'), stop('pen', 'pen'), stop('trainer', 'trainer', 3), stop('marshal', 'marshal'), stop('dungeon', 'gatekeeper', 4)],
    text: { WELCOME_TITLE: 'w', WELCOME: 'w', WELCOME_GO: 'go', WELCOME_SKIP: 'no', FINISH_TITLE: 'f', FINISH: 'f', FINISH_GO: 'd', FIRST_STEPS: 'First steps', FIRST_STEPS_LAST: 'Go when you are ready.', SKIPPED: 's' },
    done: () => done, markDone: (id) => done.add(id), sheet: () => sheet(opts.level ?? 1), parked: (s) => s === 'marshal', offered: () => offered, markOffered: () => { offered = true; }, welcomed: () => welcomed, markWelcomed: () => { welcomed = true; },
  };
  return { e, done };
}

describe('stop reveal (first-hour.md)', () => {
  it('a level 1 character has the Smith, the bank and the gambler closed; the first stops are open', () => {
    expect(closedIds(sheet(1)).sort()).toEqual(['blacksmith', 'gambler', 'kingdom_bank', 'online', 'open_world', 'timeline', 'weapon_master']);
    for (const id of ['helper', 'armory', 'trainer', 'gatekeeper', 'arena', 'wardrobe', 'throne']) expect(isOpen(id, sheet(1)), id).toBe(true);
  });
  it('a stop opens by its level, by its quest, and everything opens at level 5', () => {
    expect(isOpen('kingdom_bank', sheet(3))).toBe(true);
    expect(isOpen('blacksmith', sheet(3))).toBe(false);
    expect(isOpen('blacksmith', sheet(1, ['first_attribute']))).toBe(true);
    expect(isOpen('weapon_master', sheet(1, ['first_loot']))).toBe(true);
    expect(closedIds(sheet(5))).toEqual([]);
  });
  it('the closed sign says what opens it', () => {
    expect(closedReason('kingdom_bank', sheet(1))).toBe('Closed for now. Reach level 3.');
    expect(closedReason('armory', sheet(1))).toBe('');
  });
});

describe('the Kingdom tour', () => {
  it('the first steps are offered once, in order, skipping closed stops, and finish at the Gatekeeper', () => {
    const { e, done } = env();
    const t = new TourFlow(e);
    expect(t.offerFirstSteps()).toBe(true);
    expect(t.firstList.map((s) => s.id)).toEqual(['quests', 'armory', 'trainer', 'dungeon']);
    expect(t.target()?.text).toContain('First steps 1 of 4');
    expect(t.tick('armory', false, false)).toBeNull(); // not the stop asked for
    t.tick('helper', false, false);
    expect(done.has('quests')).toBe(true);
    expect(t.target()?.spot).toBe('armory');
    t.tick('armory', false, true); // a menu is up: nothing counts
    expect(t.target()?.spot).toBe('armory');
    t.tick('armory', false, false); t.tick('trainer', false, false);
    const last = t.tick('gatekeeper', false, false);
    expect(last).toEqual({ kind: 'first_steps_done', line: 'Go when you are ready.' });
    expect(t.firstOn).toBe(false);
    expect(new TourFlow(e).offerFirstSteps()).toBe(false); // offered once
  });
  it('the offer is not made again to a device that already walked a stop', () => {
    expect(new TourFlow(env({ done: ['pen'] }).e).offerFirstSteps()).toBe(false);
  });
  it('the full tour opens on the welcome card, then a card at each open stop, then the finish card', () => {
    const { e } = env();
    const t = new TourFlow(e);
    expect(t.start()).toBe('welcome');
    expect(t.active).toBe(false);
    t.begin();
    expect(t.instruction()).toBe('Kingdom tour: go quests');
    expect(t.tick('armory', false, false)).toBeNull();
    const c = t.tick('helper', false, false);
    expect(c).toMatchObject({ kind: 'card', index: 1, total: 5 }); // 7 stops, the Smith closed and the Marshal parked
    expect(t.continueStop()).toBeNull();
    expect(t.target()?.spot).toBe('armory');
    t.tick('armory', false, false); t.continueStop(); // the Smith is passed over
    expect(t.target()?.spot).toBe('pen');
    expect(t.tick(null, true, false)).toMatchObject({ kind: 'card', stop: { id: 'pen' } });
    t.continueStop(); t.continueStop(); // trainer
    const fin = t.continueStop();
    expect(fin).toMatchObject({ kind: 'finish' });
    expect((fin as any).note).toContain('CLOSED');
    expect(t.active).toBe(false);
  });
  it('a tour with something finished goes straight to the first stop not finished', () => {
    const { e } = env({ level: 5, done: ['quests', 'armory'] });
    const t = new TourFlow(e);
    expect(t.start()).toBe('walk');
    expect(t.target()?.spot).toBe('blacksmith');
  });
});
