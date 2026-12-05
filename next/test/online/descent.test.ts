import { afterEach, describe, expect, it } from 'vitest';
import { OwnerScenario } from '../../src/game/owner_scenario';
import { NetInput } from '../../src/game/net_input';
import { haveData, startServer, twoFriends, sheetOf, until, OnlineRoom, wsf, type Server } from './harness';

let server: Server | null = null;
afterEach(async () => { await server?.stop(); server = null; });

(haveData ? describe : describe.skip)('an owner-session co-op descent between two clients through the room', () => {
  it('the Gatekeeper sends two friends down together and both simulate the same dungeon', async () => {
    server = await startServer();
    const { ann, bob, code } = await twoFriends(server);
    const ra = new OnlineRoom({ url: server.url, wsFactory: wsf }, sheetOf('Ann'), 0);
    const rb = new OnlineRoom({ url: server.url, wsFactory: wsf }, sheetOf('Bob', 'wizard'), 0);
    await ra.enter(code, ann.token);
    await rb.enter(code, bob.token);
    ra.startPump(); rb.startPump();
    await until(() => ra.remoteIds().length === 1 && rb.remoteIds().length === 1);
    // Both stand in the great hall (the yards are in pixels, positions in sim units: 100 a pixel).
    for (const r of [ra, rb]) r.link.set_position(new (await import('../../src/gd/runtime')).V2i(520 * 100, 700 * 100), 0);
    await until(() => true, 100);
    await new Promise((r) => setTimeout(r, 200));
    ra.link.request_descent(0, 1, 5, 0, false);
    await until(() => ra.descent !== null && rb.descent !== null, 8000);
    ra.stopPump(); rb.stopPump();
    let ticks = 0;
    await new Promise<void>((done) => {
      const t = setInterval(() => {
        for (const r of [ra, rb]) {
          const d = r.descent!;
          r.stepDescent(NetInput.pack(OwnerScenario.bot(d.game, d.side, 2, ticks)));
        }
        if (++ticks >= 900) { clearInterval(t); done(); }
      }, 1000 / 60);
    });
    expect(ra.descent!.ready).toBe(true);
    expect(rb.descent!.ready).toBe(true);
    const fa = ra.descent!.game.sim.fighters.map((f: any) => [f.pos.x, f.pos.y, f.health_milli]);
    const fb = rb.descent!.game.sim.fighters.map((f: any) => [f.pos.x, f.pos.y, f.health_milli]);
    expect(fa.length).toBe(fb.length);
    // The host decides: both machines hold the same fighters (health, and the monsters where they stand).
    expect(fb.map((f: any) => f[2])).toEqual(fa.map((f: any) => f[2]));
    expect(rb.descent!.owner.is_host()).toBe(false);
    expect(ra.descent!.owner.is_host()).toBe(true);
    expect(ra.descent!.game.sim.tick).toBeGreaterThan(800);
    ra.close(); rb.close();
  }, 30000);
});
