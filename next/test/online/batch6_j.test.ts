// Batch 6, bundle J: Online play of the new client, played with real rooms on a local server.
import { afterEach, describe, expect, it, vi } from 'vitest';
import * as G from '../../src/gd/runtime';
import { NetInput } from '../../src/game/net_input';
import { SimInput } from '../../src/sim/sim_input';
import { AccountChest } from '../../src/sim/account_chest';
import { newSheet } from '../../src/client/local_save';
import { openWorldChest, settle } from '../../src/online/results';
import { CourtyardRoom } from '../../src/modes/courtyard_room';
import { haveData, startServer, twoFriends, sheetOf, until, OnlineRoom, wsf, type Server } from './harness';

let server: Server | null = null;
afterEach(async () => { await server?.stop(); server = null; });

const walker = (x: number, y: number) => ({ sim: { fighters: [{ pos: new G.V2i(x * 100, y * 100), facing: 2 }] }, friends: null as any });
const save = () => ({ sheet: newSheet('barbarian', 5), chest: new AccountChest() });

async function twoIn(at: [number, number]) {
  server = await startServer();
  const { ann, bob, code } = await twoFriends(server);
  const ra = new OnlineRoom({ url: server.url, wsFactory: wsf }, sheetOf('Ann', 'ranger', 12), 0);
  const rb = new OnlineRoom({ url: server.url, wsFactory: wsf }, sheetOf('Bob', 'cleric', 12), 0);
  await ra.enter(code, ann.token); await rb.enter(code, bob.token);
  ra.startPump(); rb.startPump();
  await until(() => ra.remoteIds().length === 1 && rb.remoteIds().length === 1);
  for (const r of [ra, rb]) r.link.set_position(new G.V2i(at[0] * 100, at[1] * 100), 0);
  await new Promise((r) => setTimeout(r, 300));
  return { ra, rb };
}
async function play(ra: OnlineRoom, rb: OnlineRoom, ticks: number) {
  ra.stopPump(); rb.stopPump();
  for (let n = 0; n < ticks; n++) {
    ra.stepDescent(NetInput.pack(new SimInput())); rb.stepDescent(NetInput.pack(new SimInput()));
    if (n % 20 === 0) await new Promise((r) => setTimeout(r, 5));
  }
}

(haveData ? describe : describe.skip)('batch 6 J: Online runs', () => {
  it('a player who leaves a Survivors run that is still on is paid what it earned, as the solo run pays', async () => {
    const { ra, rb } = await twoIn([-640, 660]);
    ra.link.request_survivors();
    await until(() => ra.descent !== null && rb.descent !== null, 8000);
    await play(ra, rb, 60);
    const g = ra.descent.game, s = save();
    g.sim.gold = 200;
    expect(settle('survivors', g, 0, s, 2, ra.descent)).toBeNull();
    const out = settle('survivors', g, 0, s, 2, ra.descent, { xp: 0 }, true)!;
    expect(out.title).toBe('You left the run');
    expect(Number(s.chest.gold)).toBeGreaterThanOrEqual(100);
    ra.close(); rb.close();
  }, 60000);

  it('an Open World chest opens for the player who stands at it, once, and pays them', async () => {
    const { ra, rb } = await twoIn([0, 960]);
    ra.link.request_world(0, 5);
    await until(() => ra.descent !== null && rb.descent !== null, 8000);
    await play(ra, rb, 60);
    const g = ra.descent.game, r = g.runner, s = save();
    expect(openWorldChest(g, s, 0)).toBe('');
    const at = g.map.camps[0].get('chest');
    r.camps[0].set('chest', 1);
    const f = g.sim.fighters[r.players[0]];
    f.pos = new G.V2i(at.x * 100, at.y * 100);
    const said = openWorldChest(g, s, 0);
    expect(said).toMatch(/^Chest opened/);
    expect(openWorldChest(g, s, 0)).toBe('');
    expect(s.sheet.quest_flags.$get('world_chests', 0)).toBe(1);
    ra.close(); rb.close();
  }, 60000);

  it('a friend out on a run leaves no figure standing at the gate, and a late friend joins the party from the gate', async () => {
    server = await startServer();
    const { ann, bob, code } = await twoFriends(server);
    const mk = (who: any, name: string, arch: string) => {
      const sheet = sheetOf(name, arch, 7);
      const r = new CourtyardRoom({ url: server!.url, token: who.token, code, wsFactory: wsf, direct: false, save: () => ({ sheet, chest: null as any }) });
      r.viewless = true;
      return r;
    };
    const a = mk(ann, 'Ann', 'barbarian'), b = mk(bob, 'Bob', 'wizard');
    expect(await a.start()).toBe(true); expect(await b.start()).toBe(true);
    const wa = walker(610, 740), wb = walker(300, 900);
    const tick = setInterval(() => { a.sync(wa); b.sync(wb); }, 16);
    await until(() => a.figures().fighters.length === 1 && b.figures().fighters.length === 1, 8000);
    await new Promise((r) => setTimeout(r, 800));
    expect(a.descend(2, 1)).toBe(true);
    await until(() => !!a.room!.descent && b.room!.link.delving.has(a.room!.myId), 8000);
    await until(() => b.figures().fighters.length === 0, 4000);
    // Bob walks into the hall late: the Gatekeeper sends him after Ann, not to a second dungeon.
    wb.sim.fighters[0].pos = new G.V2i(610 * 100, 740 * 100);
    await new Promise((r) => setTimeout(r, 600));
    expect(b.descend(2, 1)).toBe(true);
    await until(() => !!b.room!.descent, 8000);
    expect(b.room!.refusals.length).toBe(0);
    clearInterval(tick);
    a.stop(); b.stop();
  }, 60000);
});

describe('batch 6 J: the courtyard keeps trying to win the room back', () => {
  it('after the last of the four waits it tries again at the longest wait, for ever; a list of its own still ends', () => {
    vi.useFakeTimers();
    try {
      const mk = (extra: any) => { const r: any = new CourtyardRoom({ url: 'ws://x', token: 't', code: 'c', direct: false, save: () => ({}) as any, wsFactory: (() => { throw new Error('no network'); }) as any, ...extra }); r.start = vi.fn(async () => false); return r; };
      const room = mk({});
      for (let i = 0; i < 9; i++) { room.retry(); vi.advanceTimersByTime(46000); }
      expect(room.start).toHaveBeenCalledTimes(9);
      const own = mk({ retryMs: [5] });
      for (let i = 0; i < 4; i++) { own.retry(); vi.advanceTimersByTime(46000); }
      expect(own.start).toHaveBeenCalledTimes(1);
      const refused = mk({});
      refused.giveUp('no', 'signed_out');
      refused.retry(); vi.advanceTimersByTime(46000);
      expect(refused.start).not.toHaveBeenCalled();
    } finally { vi.useRealTimers(); }
  });
});
