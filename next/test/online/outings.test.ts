import { afterEach, describe, expect, it } from 'vitest';
import { V2i } from '../../src/gd/runtime';
import { NetInput } from '../../src/game/net_input';
import { SimInput } from '../../src/sim/sim_input';
import { haveData, startServer, twoFriends, sheetOf, until, OnlineRoom, wsf, type Server } from './harness';

let server: Server | null = null;
afterEach(async () => { await server?.stop(); server = null; });

async function twoInRoom(at: [number, number]) {
  server = await startServer();
  const { ann, bob, code } = await twoFriends(server);
  const ra = new OnlineRoom({ url: server.url, wsFactory: wsf }, sheetOf('Ann', 'ranger', 12), 0);
  const rb = new OnlineRoom({ url: server.url, wsFactory: wsf }, sheetOf('Bob', 'cleric', 12), 0);
  await ra.enter(code, ann.token);
  await rb.enter(code, bob.token);
  ra.startPump(); rb.startPump();
  await until(() => ra.remoteIds().length === 1 && rb.remoteIds().length === 1);
  for (const r of [ra, rb]) r.link.set_position(new V2i(at[0] * 100, at[1] * 100), 0);
  await new Promise((r) => setTimeout(r, 300));
  return { ra, rb };
}

async function play(ra: OnlineRoom, rb: OnlineRoom, ticks: number) {
  ra.stopPump(); rb.stopPump();
  let n = 0;
  await new Promise<void>((done) => {
    const t = setInterval(() => {
      const input = new SimInput();
      ra.stepDescent(NetInput.pack(input)); rb.stepDescent(NetInput.pack(input));
      if (++n >= ticks) { clearInterval(t); done(); }
    }, 1000 / 60);
  });
}

(haveData ? describe : describe.skip)('Survivors and Open World outings from the room, two clients', () => {
  it('the Warden takes two friends onto a Survivors field together', async () => {
    const { ra, rb } = await twoInRoom([-640, 660]);
    ra.link.request_survivors();
    await until(() => ra.descent !== null && rb.descent !== null, 8000);
    expect(ra.descentKind).toBe('survivors');
    expect(rb.descentKind).toBe('survivors');
    await play(ra, rb, 360);
    expect(ra.descent.ready).toBe(true);
    expect(rb.descent.ready).toBe(true);
    expect(ra.descent.game.sim.tick).toBeGreaterThan(300);
    expect(rb.descent.game.sim.fighters.length).toBe(ra.descent.game.sim.fighters.length);
    ra.close(); rb.close();
  }, 60000);

  it('the gate sends two friends into the Open World together', async () => {
    const { ra, rb } = await twoInRoom([0, 960]);
    ra.link.request_world(1, 12);
    await until(() => ra.descent !== null && rb.descent !== null, 8000);
    expect(ra.descentKind).toBe('world');
    expect(rb.descentKind).toBe('world');
    await play(ra, rb, 360);
    expect(ra.descent.ready).toBe(true);
    expect(rb.descent.ready).toBe(true);
    expect(ra.descent.game.sim.tick).toBeGreaterThan(300);
    ra.close(); rb.close();
  }, 60000);
});
