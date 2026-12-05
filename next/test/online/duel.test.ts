import { afterEach, describe, expect, it } from 'vitest';
import { V2i } from '../../src/gd/runtime';
import { NetInput } from '../../src/game/net_input';
import { Facing } from '../../src/sim/facing';
import { AutoFlags } from '../../src/sim/auto_flags';
import { SimInput } from '../../src/sim/sim_input';
import { haveData, startServer, twoFriends, sheetOf, until, OnlineRoom, wsf, type Server } from './harness';

let server: Server | null = null;
afterEach(async () => { await server?.stop(); server = null; });

(haveData ? describe : describe.skip)('a rollback duel between two clients through the room', () => {
  it('two friends stand on the marks, fight, and the room hears the same winner from both', async () => {
    server = await startServer();
    const { ann, bob, code } = await twoFriends(server);
    const ra = new OnlineRoom({ url: server.url, wsFactory: wsf }, sheetOf('Ann'), 0);
    const rb = new OnlineRoom({ url: server.url, wsFactory: wsf }, sheetOf('Bob', 'wizard'), 0);
    await ra.enter(code, ann.token);
    await rb.enter(code, bob.token);
    ra.startPump(); rb.startPump();
    await until(() => ra.remoteIds().length === 1 && rb.remoteIds().length === 1);
    // The Friends' yard (pit yard x 580..1210, y -380..-60 in pixels): each stands on a mark.
    ra.link.set_position(new V2i(830 * 100, -220 * 100), 0);
    rb.link.set_position(new V2i(1070 * 100, -220 * 100), 4);
    await new Promise((r) => setTimeout(r, 300));
    ra.link.ready_at(0);
    rb.link.ready_at(1);
    await until(() => ra.duel !== null && rb.duel !== null, 8000);
    ra.stopPump(); rb.stopPump();
    let tick = 0;
    await new Promise<void>((done) => {
      const t = setInterval(() => {
        for (const r of [ra, rb]) {
          const input = new SimInput();
          // Ann walks at Bob and swings; Bob stands.
          if (r === ra) { input.move_dir = Facing.from_offset(1, 0); input.auto_flags = AutoFlags.ALL; input.normal = (tick % 12) < 2; }
          r.stepDuel(NetInput.pack(input));
        }
        if (++tick > 2400 || (ra.duelResults.length && rb.duelResults.length)) { clearInterval(t); done(); }
      }, 1000 / 60);
    });
    expect(ra.duelResults.length).toBe(1);
    expect(rb.duelResults.length).toBe(1);
    expect(rb.duelResults[0].winner).toBe(ra.duelResults[0].winner);
    expect(ra.duelResults[0].winner).toBe(ra.myId);
    ra.close(); rb.close();
  }, 60000);
});
