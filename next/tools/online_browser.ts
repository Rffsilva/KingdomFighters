// Two real browser pages, one local Node game server: sign up, a Kingdom, both enter its room, a co-op descent and a rollback duel
// (WebRTC between the pages where the browser allows it). `npx tsx tools/online_browser.ts` from next/ (needs npm run data, bundle_data,
// and Playwright's Chromium). Prints a report and exits non-zero when something fails.
import { createServer } from 'vite';
import { createRequire } from 'node:module';
/** A context that previews a parked list (KF_PARKED=none plays the parked modes too; Project Hal sets it). */
const withParked = async (ctx: any) => { const v = process.env.KF_PARKED; if (v) await ctx.addInitScript((list: string) => { try { localStorage.setItem("kf.parked", list); } catch { /* no storage */ } }, v); return ctx; };
import { startServer, haveData } from '../test/online/harness';

const { chromium } = createRequire(import.meta.url)('./playwright_any.cjs');

const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms));
async function main() {
  if (!haveData) throw new Error('npm run data first');
  const server = await startServer();
  const vite = await createServer({ server: { port: 5188, host: '127.0.0.1' }, logLevel: 'error' });
  await vite.listen();
  const browser = await chromium.launch({ args: ['--no-sandbox', '--disable-features=WebRtcHideLocalIpsWithMdns'] });
  const direct = process.env.DIRECT !== '0';
  const net = process.env.NET === 'rollback' ? 'rollback' : 'owner';
  const urlFor = `http://127.0.0.1:5188/online.html?kf_server=${encodeURIComponent(server.url)}&kf_net=${net}&direct=${direct ? 1 : 0}&ui=0`;
  const pages: any[] = [];
  for (const k of [0, 1]) {
    const p = await (await withParked(await browser.newContext())).newPage();
    p.on('pageerror', (e: Error) => console.log(`page${k} error:`, e.message));
    p.on('console', (m: any) => { if (m.type() === 'error') console.log(`page${k} console:`, m.text()); });
    await p.goto(urlFor);
    await p.waitForFunction(() => (window as any).kfo, null, { timeout: 30000 });
    await p.evaluate(() => (window as any).kfo.boot());
    pages.push(p);
  }
  const [a, b] = pages;
  const call = (p: any, fn: string, ...args: any[]) => p.evaluate(([f, as]: any) => (window as any).kfo[f](...as), [fn, args]);
  const boot = server.state.ensureBootstrap();
  const reg = await call(a, 'register', boot, 'ann@example.com', 'Ann', 'password1');
  const code = await call(a, 'createKingdom', 'Home');
  const inv = await call(a, 'makeInvite', code);
  const reg2 = await call(b, 'register', inv.token ?? inv.invite ?? inv.code, 'bob@example.com', 'Bob', 'password2');
  if (!reg.ok || !reg2.ok) throw new Error('accounts: ' + JSON.stringify([reg, reg2]));
  await call(a, 'enter', code, 'Ann', 'barbarian', 5);
  await call(b, 'enter', code, 'Bob', 'wizard', 5);
  const wait = async (p: any, cond: string, ms = 20000) => { const t0 = Date.now(); for (;;) { const s = await call(p, 'state'); if (new Function('s', 'return ' + cond)(s)) return s; if (Date.now() - t0 > ms) throw new Error(`timeout ${cond}: ${JSON.stringify(s)}`); await sleep(50); } };
  await wait(a, 's.remotes.length===1'); await wait(b, 's.remotes.length===1');
  console.log('both in the room');
  // a duel first (the room's pit), then a descent
  await call(a, 'stand', 830, -220, 0); await call(b, 'stand', 1070, -220, 4);
  await sleep(400);
  await call(a, 'duelMark', 0); await call(b, 'duelMark', 1);
  await wait(a, 's.dueling'); await wait(b, 's.dueling');
  await call(a, 'play'); await call(b, 'play');
  const done = await wait(a, 's.duelResults.length>0', 90000);
  const doneB = await wait(b, 's.duelResults.length>0', 30000);
  console.log('duel winner', done.duelResults[0].winner, doneB.duelResults[0].winner, 'direct links', done.direct, doneB.direct);
  if (done.duelResults[0].winner !== doneB.duelResults[0].winner) throw new Error('duel winners differ');
  await call(a, 'stop'); await call(b, 'stop');
  await sleep(500);
  await call(a, 'stand', 520, 700, 0); await call(b, 'stand', 520, 700, 0);
  await sleep(500);
  await call(a, 'descend', 0, 1, 5);
  await wait(a, 's.descending'); await wait(b, 's.descending');
  await call(a, 'play'); await call(b, 'play');
  const sa = await wait(a, 's.ready && s.tick>400', 40000);
  const sb = await wait(b, 's.ready && s.tick>400', 40000);
  console.log('rtc', JSON.stringify(sa.rtc), JSON.stringify(sb.rtc));
  console.log('descent', net, 'ticks', sa.tick, sb.tick, 'direct links', sa.direct, sb.direct, 'host', sa.owner?.host, sb.owner?.host);
  if (JSON.stringify(sa.health.length) !== JSON.stringify(sb.health.length)) throw new Error('fighters differ');
  await browser.close(); await vite.close(); await server.stop();
  console.log('ok');
  process.exit(0);
}
main().catch((e) => { console.error('FAILED', e); process.exit(1); });
