// Batch 3, bundle E round 3: a refused courtyard room stops, an unreadable roster is kept, the boss bar in an arena, the right gamepad.
import { afterEach, describe, expect, it, vi } from 'vitest';
import { BROKEN_KEY, SAVE_KEY, readRoster, writeRoster, emptyDoc } from '../../src/client/roster';
import { visibleSnapshot } from '../../src/modes/mode_kit';
import { connectedPads, firstPad } from '../../src/client/pads';
import { CourtyardRoom } from '../../src/modes/courtyard_room';
import { haveData, startServer, twoFriends, sheetOf, wsf, type Server } from '../online/harness';

afterEach(() => { vi.unstubAllGlobals(); });

const mem = () => { const m: Record<string, string> = {}; vi.stubGlobal('localStorage', { getItem: (k: string) => m[k] ?? null, setItem: (k: string, v: string) => { m[k] = v; }, removeItem: (k: string) => { delete m[k]; } }); return m; };

describe('batch 3 E round 3', () => {
  it('an unreadable roster is kept under a backup key once, before a write replaces it', () => {
    const m = mem();
    m[SAVE_KEY] = '{"slots":[{"name":"Ann"';
    expect(readRoster()).toBeNull();
    expect(m[BROKEN_KEY]).toBe('{"slots":[{"name":"Ann"');
    writeRoster(emptyDoc());
    m[SAVE_KEY] = '{another broken';
    readRoster();
    expect(m[BROKEN_KEY]).toBe('{"slots":[{"name":"Ann"'); // the first copy is not overwritten
  });

  it('the boss bar shows in an arena however far the god stands, and only near in an open field', () => {
    const boss = { id: 1, faction: 'boss', flags: { ko: false }, x: 170000, y: 0, hp: 5, maxHp: 9, poise: 0, name: 'God' };
    const me = { id: 0, faction: 'player', flags: {}, x: 0, y: 0, hp: 1, maxHp: 1 };
    const snap: any = { fighters: [me, boss], ground: [], hud: {} };
    const sim: any = { fighters: [{ pos: { x: 0, y: 0 }, stats: { title: () => 'God' } }, { pos: { x: 170000, y: 0 }, stats: { title: () => 'The God' } }] };
    expect(visibleSnapshot(snap, sim, 0).hud!.boss).toBeUndefined();
    expect(visibleSnapshot(snap, sim, 0, undefined, true).hud!.boss?.name).toBe('The God');
  });

  it('a pad with another mapping is read only when no standard pad is connected', () => {
    const pad = (id: string, mapping: string) => ({ id, mapping, connected: true, buttons: [], axes: [] });
    vi.stubGlobal('navigator', { getGamepads: () => [pad('odd', ''), pad('std', 'standard')] });
    expect(firstPad()!.id).toBe('std');
    vi.stubGlobal('navigator', { getGamepads: () => [pad('odd', '')] });
    expect(connectedPads().map((p) => p.id)).toEqual(['odd']);
    vi.stubGlobal('navigator', { getGamepads: () => [null, { ...pad('gone', 'standard'), connected: false }] });
    expect(firstPad()).toBeUndefined();
  });

  (haveData ? it : it.skip)('a refused entry of the courtyard room stops for good and says why', async () => {
    const server: Server = await startServer();
    try {
      const { ann } = await twoFriends(server);
      const said: string[] = [];
      const r = new CourtyardRoom({ url: server.url, token: ann.token, code: 'ZZZZZZZZ', wsFactory: wsf, direct: false, retryMs: [50, 50, 50], save: () => ({ sheet: sheetOf('Ann'), chest: null as any }) });
      r.say = (t) => said.push(t);
      (r as any).kingdom = 'ZZZZZZZZ';
      expect(await (r as any).enter()).toBe(false);
      expect(said.join(' ')).toMatch(/not in that Kingdom|Sign in again/);
      expect(r.problem).toBe('signed_out');
      await new Promise((x) => setTimeout(x, 300));
      expect(said).toHaveLength(1); // no retry
      r.stop();
    } finally { await server.stop(); }
  }, 30000);
});
