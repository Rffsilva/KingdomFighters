import { afterEach, describe, expect, it } from 'vitest';
import * as G from '../../src/gd/runtime';
import { V2i } from '../../src/gd/runtime';
import { NetInput } from '../../src/game/net_input';
import { SimInput } from '../../src/sim/sim_input';
import { haveData, startServer, twoFriends, sheetOf, until, OnlineRoom, wsf, type Server } from './harness';

let server: Server | null = null;
afterEach(async () => { await server?.stop(); server = null; });

(haveData ? describe : describe.skip)('an attack siege from the map table, two clients, settled on the server', () => {
  it('the party marches on a land, plays some ticks, reports, and the Kingdom is settled once', async () => {
    server = await startServer();
    const { ann, bob, code } = await twoFriends(server);
    const ra = new OnlineRoom({ url: server.url, wsFactory: wsf }, sheetOf('Ann'), 0);
    const rb = new OnlineRoom({ url: server.url, wsFactory: wsf }, sheetOf('Bob', 'cleric', 8), 0);
    await ra.enter(code, ann.token);
    await rb.enter(code, bob.token);
    ra.startPump(); rb.startPump();
    await until(() => ra.remoteIds().length === 1 && rb.remoteIds().length === 1);
    for (const r of [ra, rb]) r.link.set_position(new V2i(-240 * 100, -660 * 100), 0);
    await new Promise((r) => setTimeout(r, 300));
    const map: any = await ann.realm(code, 'realm_map');
    expect(map.ok).toBe(true);
    expect(map.map.attacking).toBe(-1);
    // Try lands until the realm lets one be attacked (the ones beside the Kingdom's own).
    let started = false;
    for (let land = 0; land < 36 && !started; land++) {
      ra.link.request_attack(land);
      for (let i = 0; i < 40 && !started; i++) { await new Promise((r) => setTimeout(r, 10)); started = ra.descent !== null; }
    }
    expect(started, 'an attack started; refusals: ' + ra.refusals.join('|')).toBe(true);
    await until(() => rb.descent !== null, 8000);
    expect(ra.descentKind).toBe('siege');
    expect(ra.descent.mode).toBe('attack');
    expect(rb.descent.mode).toBe('attack');
    ra.stopPump(); rb.stopPump();
    let ticks = 0;
    await new Promise<void>((done) => {
      const t = setInterval(() => {
        for (const r of [ra, rb]) r.stepDescent(NetInput.pack(new SimInput()));
        if (++ticks >= 300) { clearInterval(t); done(); }
      }, 1000 / 60);
    });
    expect(ra.descent.ready ?? true).toBe(true);
    // The party loses (nobody fights): the settler reports, the server settles once.
    const reporter = [ra, rb].find((r) => r.descent.settler());
    expect(reporter).toBeTruthy();
    expect(reporter!.descent.report(false, new G.GDDict())).toBe(true);
    await new Promise((r) => setTimeout(r, 400));
    const after: any = await ann.realm(code, 'realm_map');
    expect(after.map.attacking).toBe(-1);
    // Settled once: the same report again finds no attack open.
    expect(((await ann.realm(code, 'realm_settle_attack', { won: false })) as any).error).toBe('no_attack');
    ra.close(); rb.close();
  }, 60000);
});
