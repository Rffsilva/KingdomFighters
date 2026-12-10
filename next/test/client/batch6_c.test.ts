// Batch 6, bundle C: shell, input, Online.
import { describe, expect, it } from 'vitest';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { SoundDirector } from '../../src/client/sound_director';
import { ActionData } from '../../src/sim/action_data';
import { FighterState } from '../../src/sim/fighter_state';
import { OnlineSession } from '../../src/online/session';
import { OnlineAccount } from '../../src/online/client';
import { AccountClient } from '../../netcode/src/accountClient';

const root = resolve(__dirname, '../..');

describe('batch 6 C', () => {
  it('a shield weapon raises its guard sound only once the hold is sure, not on a tap', () => {
    const data: any = { map: { start_overrides: {}, hit_overrides: {}, weapon_swings: {}, pitch_overrides: {}, pitch_range: 0, status_sounds: {}, voiced_races: [], default_status: '' }, looks: { elements: {}, projectile_shapes: {}, area_shapes: {}, melee_shapes: {}, defense_shapes: {} } };
    const d = new SoundDirector(data);
    const guard: any = { id: 'shield_guard', kind: ActionData.Kind.BLOCK, startup: 3, telegraphed: false, cast_shape: ActionData.CastShape.INSTANT, super_cost: 0, poise: 0 };
    const f: any = { status: FighterState.Status.ACTION, action: guard, action_serial: 1, action_tick: 0, guard_ticks: 0, pos: { x: 0, y: 0 }, stats: {} };
    const sim: any = { tick: 0, events: [], fighters: [f], config: { block_tap_ticks: 10 }, weapon_of: () => ({ defense: guard, unique_action: () => ({}) }) };
    const names = (): string[] => { sim.tick++; return d.cues(sim).map((c) => c.sound); };
    expect(names()).not.toContain('guard_raise');
    f.guard_ticks = 5; expect(names()).not.toContain('guard_raise');
    f.guard_ticks = 11; expect(names()).toContain('guard_raise');
    f.guard_ticks = 12; expect(names()).not.toContain('guard_raise');
  });

  it('a guard of a weapon with no Unique sounds at once', () => {
    const data: any = { map: { start_overrides: {}, hit_overrides: {}, weapon_swings: {}, pitch_overrides: {}, pitch_range: 0, status_sounds: {}, voiced_races: [], default_status: '' }, looks: { elements: {}, projectile_shapes: {}, area_shapes: {}, melee_shapes: {}, defense_shapes: {} } };
    const d = new SoundDirector(data);
    const guard: any = { id: 'g', kind: ActionData.Kind.BLOCK, startup: 3, cast_shape: ActionData.CastShape.INSTANT, super_cost: 0, poise: 0 };
    const f: any = { status: FighterState.Status.ACTION, action: guard, action_serial: 1, action_tick: 0, guard_ticks: 0, pos: { x: 0, y: 0 }, stats: {} };
    const sim: any = { tick: 1, events: [], fighters: [f], config: { block_tap_ticks: 10 }, weapon_of: () => ({ defense: guard, unique_action: () => null }) };
    expect(d.cues(sim).map((c) => c.sound)).toContain('guard_raise');
  });

  it('online.html fills the window: no body padding, the canvas is a block', () => {
    const html = readFileSync(resolve(root, 'online.html'), 'utf8');
    expect(html).not.toMatch(/padding:\s*16px/);
    expect(html).toMatch(/margin:\s*0/);
    expect(html).toMatch(/canvas\s*{\s*display:\s*block/);
  });

  it('the hosted server keeps its wake time; only a local server answers at once', () => {
    AccountClient.wakeMs = 30000;
    new OnlineAccount({ url: 'wss://api.example.dev' });
    expect(AccountClient.wakeMs).toBe(30000);
    new OnlineAccount({ url: 'ws://127.0.0.1:8793' });
    expect(AccountClient.wakeMs).toBe(0);
    AccountClient.wakeMs = 30000;
  });

  it('a second press while the room is being entered does not enter a second room', async () => {
    const s: any = new OnlineSession('ws://127.0.0.1:1', () => ({}), false, () => { throw new Error('down'); });
    const k = { code: 'ABCD1234', name: 'K', members: 1, online: 0, role: 'owner' };
    const first = s.enter(k);
    expect(await s.enter(k)).toBe(false);
    await first;
    expect(s.entering).toBe(false);
  });

  it('the run view puts device legends on the skill slots and the worker catches a full cache', () => {
    expect(readFileSync(resolve(root, 'src/online/run_view.ts'), 'utf8')).toContain('slotLegends(s.hud.slots, this.input)');
    expect(readFileSync(resolve(root, 'public/sw.js'), 'utf8')).toMatch(/cache\.put\(req, res\.clone\(\)\)\.catch/);
  });
});
