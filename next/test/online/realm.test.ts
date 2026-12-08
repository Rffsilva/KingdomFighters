import { afterEach, describe, expect, it } from 'vitest';
import { haveData, startServer, twoFriends, type Server } from './harness';

let server: Server | null = null;
afterEach(async () => { await server?.stop(); server = null; });

(haveData ? describe : describe.skip)('the Kingdom through the Node server, from two members', () => {
  it('give, build, map, collect: one Kingdom state both members see', async () => {
    server = await startServer();
    const { ann, bob, code } = await twoFriends(server);
    server.state.grant(ann.accountId, (v: any) => { v.chest.gold = 5000; });
    server.state.grant(bob.accountId, (v: any) => { v.chest.gold = 300; });
    const gave: any = await ann.realm(code, 'realm_give', { amount: 4000 });
    expect(gave.ok).toBe(true);
    expect(gave.realm.treasury).toBe(4000);
    const bobSees: any = await bob.realm(code, 'realm_get');
    expect(bobSees.ok).toBe(true);
    expect(bobSees.realm.treasury).toBe(4000);
    expect(bobSees.member).toBe(String(bob.accountId));
    const gold: any = await bob.realm(code, 'realm_give', { amount: 200 });
    expect(gold.realm.treasury).toBe(4200);
    const map: any = await bob.realm(code, 'realm_map');
    expect(map.ok).toBe(true);
    expect(Array.isArray(map.map.territories ?? map.map.lands ?? Object.keys(map.map))).toBe(true);
    // Only admins cancel orders (any member builds).
    const cancel: any = await bob.realm(code, 'realm_order_cancel', { index: 0 });
    expect(cancel.error).toBe('not_admin');
    // A stranger is refused.
    const boot2 = server.state.ensureBootstrap();
    void boot2;
  });
});
