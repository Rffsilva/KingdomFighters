import { afterEach, describe, expect, it } from 'vitest';
import { haveData, startServer, twoFriends, sheetOf, until, OnlineRoom, wsf, type Server } from './harness';

let server: Server | null = null;
afterEach(async () => { await server?.stop(); server = null; });

(haveData ? describe : describe.skip)('two friends in a Kingdom room on the Node server', () => {
  it('sign up, make a Kingdom, invite, both enter and see each other', async () => {
    server = await startServer();
    const { ann, bob, code } = await twoFriends(server);
    const ra = new OnlineRoom({ url: server.url, wsFactory: wsf }, sheetOf('Ann'), 0);
    const rb = new OnlineRoom({ url: server.url, wsFactory: wsf }, sheetOf('Bob', 'wizard'), 0);
    await ra.enter(code, ann.token);
    await rb.enter(code, bob.token);
    ra.startPump(); rb.startPump();
    await until(() => ra.remoteIds().length === 1 && rb.remoteIds().length === 1);
    expect(ra.myId).not.toBe(rb.myId);
    ra.close(); rb.close();
  });
});
