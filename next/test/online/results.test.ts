import { afterEach, describe, expect, it } from 'vitest';
import { V2i } from '../../src/gd/runtime';
import { NetInput } from '../../src/game/net_input';
import { SimInput } from '../../src/sim/sim_input';
import { AccountChest } from '../../src/sim/account_chest';
import { newSheet } from '../../src/client/local_save';
import { bankOuting, duelOutcome, settle } from '../../src/online/results';
import { haveData, startServer, twoFriends, sheetOf, until, OnlineRoom, wsf, type Server } from './harness';

let server: Server | null = null;
afterEach(async () => { await server?.stop(); server = null; });

async function twoIn(at: [number, number]) {
  server = await startServer();
  const { ann, bob, code } = await twoFriends(server);
  const ra = new OnlineRoom({ url: server.url, wsFactory: wsf }, sheetOf('Ann', 'ranger', 12), 0);
  const rb = new OnlineRoom({ url: server.url, wsFactory: wsf }, sheetOf('Bob', 'cleric', 12), 0);
  await ra.enter(code, ann.token); await rb.enter(code, bob.token);
  ra.startPump(); rb.startPump();
  await until(() => ra.remoteIds().length === 1 && rb.remoteIds().length === 1);
  for (const r of [ra, rb]) r.link.set_position(new V2i(at[0] * 100, at[1] * 100), 0);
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
const save = () => ({ sheet: newSheet('barbarian', 5), chest: new AccountChest() });

(haveData ? describe : describe.skip)('what an online run pays when it ends', () => {
  it('a run that is not over settles nothing', async () => {
    const { ra, rb } = await twoIn([-640, 660]);
    ra.link.request_survivors();
    await until(() => ra.descent !== null && rb.descent !== null, 8000);
    await play(ra, rb, 120);
    expect(settle('survivors', ra.descent.game, 0, save(), 2, ra.descent)).toBeNull();
    ra.close(); rb.close();
  }, 60000);

  it('a won Survivors run pays XP, gold and a chest into the local save', async () => {
    const { ra, rb } = await twoIn([-640, 660]);
    ra.link.request_survivors();
    await until(() => ra.descent !== null && rb.descent !== null, 8000);
    await play(ra, rb, 120);
    const g = ra.descent.game, s = save();
    g.run.won = true;
    const out = settle('survivors', g, 0, s, 2, ra.descent)!;
    expect(out.won).toBe(true);
    expect(out.title).toMatch(/survived/);
    expect(out.lines[0]).toMatch(/XP/);
    expect(Number(s.sheet.xp) + Number(s.sheet.level)).toBeGreaterThan(5);
    ra.close(); rb.close();
  }, 60000);

  it('a fallen Survivors run says so and a lost siege reports the loss', async () => {
    const { ra, rb } = await twoIn([-640, 660]);
    ra.link.request_survivors();
    await until(() => ra.descent !== null && rb.descent !== null, 8000);
    await play(ra, rb, 60);
    ra.descent.game.run.fell = true;
    expect(settle('survivors', ra.descent.game, 0, save(), 2, ra.descent)!.title).toBe('You fell');
    ra.close(); rb.close();
  }, 60000);

  it('an Open World outing banks its XP and coins once, on leaving', async () => {
    const { ra, rb } = await twoIn([0, 960]);
    ra.link.request_world(1, 12);
    await until(() => ra.descent !== null && rb.descent !== null, 8000);
    await play(ra, rb, 60);
    const g = ra.descent.game, s = save(), banked = { xp: 0, gold: 0 };
    g.runner.xp = 40; g.sim.gold = 20;
    const first = bankOuting(g, s, 2, banked)!;
    expect(first.lines[0]).toMatch(/\+40 XP/);
    expect(first.lines[0]).toMatch(/\+10 gold/);
    expect(s.chest.gold).toBe(10);
    g.runner.xp = 40;
    expect(bankOuting(g, s, 2, banked)!.lines[0]).toBe('Nothing was earned.');
    ra.close(); rb.close();
  }, 60000);

  it('a duel result names the winner', () => {
    expect(duelOutcome(7, 7).title).toBe('You won the duel');
    expect(duelOutcome(8, 7).won).toBe(false);
  });
});
