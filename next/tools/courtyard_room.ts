// The walkable courtyard as the Kingdom's room, in two real browser pages against a local Node server: two members of one Kingdom open
// kingdom.html signed in (the stored token), each sees the other's fighter walking, and the Gatekeeper's order takes both down a dungeon that
// is not the Crypt. `npx tsx tools/courtyard_room.ts` from next/. One screenshot: /tmp/courtyard_room.png (page a). Local server only.
import { createServer } from 'vite';
import { createRequire } from 'node:module';
import { tmpdir } from 'node:os';
/** A context that previews a parked list (KF_PARKED=none plays the parked modes too; Project Hal sets it). */
const withParked = async (ctx: any) => { const v = process.env.KF_PARKED; if (v) await ctx.addInitScript((list: string) => { try { localStorage.setItem("kf.parked", list); } catch { /* no storage */ } }, v); return ctx; };
import { startServer, haveData, twoFriends } from '../test/online/harness';

const { chromium } = createRequire(import.meta.url)('./playwright_any.cjs');
const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms));

async function main() {
  if (!haveData) throw new Error('npm run data and node tools/bundle_data.mjs first');
  const server = await startServer();
  const { ann, bob, code } = await twoFriends(server);
  const vite = await createServer({ server: { port: 5188, host: '127.0.0.1' }, logLevel: 'error' });
  await vite.listen();
  const browser = await chromium.launch({ args: ['--no-sandbox', '--use-gl=swiftshader', '--enable-unsafe-swiftshader', '--disable-features=WebRtcHideLocalIpsWithMdns'] });
  const errors: string[] = [];
  const open = async (k: number, who: { token: string }, name: string, cls: string) => {
    const ctx = await withParked(await browser.newContext({ viewport: { width: 1100, height: 760 } }));
    await ctx.addInitScript(([token, kingdom, fighter]: string[]) => { localStorage.setItem('kf.online.token.v1', token); localStorage.setItem('kf.next.kingdom.code', kingdom); localStorage.setItem('kf.fighter', fighter); },
      [who.token, code, JSON.stringify({ name, classId: cls })]);
    const p = await ctx.newPage();
    p.on('pageerror', (e: Error) => { errors.push(`page${k}: ${e.stack?.split('\n').slice(0, 4).join(' | ')}`); });
    p.on('console', (m: any) => { if (m.type() === 'error' && !/404|Failed to load resource/.test(m.text())) errors.push(`page${k} console: ${m.text()}`); });
    await p.goto(`http://127.0.0.1:5188/kingdom.html?kf_server=${encodeURIComponent(server.url)}&class=${cls}&level=7&fresh=1&first=0`);
    await p.waitForFunction(() => !!(window as any).__kingdom && !!(window as any).__room, null, { timeout: 90000 });
    return p;
  };
  const [a, b] = [await open(0, ann, 'Ann', 'barbarian'), await open(1, bob, 'Bob', 'wizard')];
  const friends = (p: any) => p.evaluate(() => (window as any).__room.figures().fighters.map((f: any) => f.name));
  for (const p of [a, b]) await p.waitForFunction(() => (window as any).__room.friends() === 1 && (window as any).__room.figures().fighters.length === 1, null, { timeout: 120000 });
  // Bob steps aside so the two fighters do not stand on the same spawn point.
  await b.evaluate(() => (window as any).__kingdom.enterCourtyard({ x: -90, y: 260 }));
  await sleep(3000);
  console.log('a sees', await friends(a), 'b sees', await friends(b));
  await a.screenshot({ path: `${process.env.KF_SHOTS ?? tmpdir()}/courtyard_room.png` });
  // Both walk to the gate hall (placed by the page: walking there is the courtyard's own business), then Ann asks the Gatekeeper for the Plague Cellar's... theme 2, floor 1.
  for (const p of [a, b]) await p.evaluate(() => { const m: any = (window as any).__kingdom; m.enterCourtyard({ x: 610, y: 740 }); });
  for (const p of [a, b]) await p.waitForFunction(() => (window as any).__room.friends() === 1, null, { timeout: 30000 });
  await sleep(4000);
  await a.evaluate(() => (window as any).__kingdom.room.descend(2, 1));
  await a.waitForFunction(() => !!(window as any).__room.room.descent, null, { timeout: 60000 });
  await b.waitForFunction(() => !!(window as any).__room.room.descent, null, { timeout: 60000 });
  await sleep(4000);
  const run = (p: any) => p.evaluate(() => { const r = (window as any).__room; const d = r.room.descent; return { kind: r.room.descentKind, theme: String(d.game.run.theme.id), tick: d.game.sim.tick, view: r.running() }; });
  const ra = await run(a), rb = await run(b);
  console.log('run a', JSON.stringify(ra), 'run b', JSON.stringify(rb));
  await browser.close(); await vite.close(); await server.stop();
  if (errors.length) { console.log('ERRORS', errors); process.exit(1); }
  if (!(ra.tick > 60) || !(rb.tick > 60) || ra.theme === 'crypt' || ra.theme !== rb.theme || !ra.view) throw new Error('the party did not go down');
  console.log('ok');
  process.exit(0);
}
main().catch((e) => { console.error(e); process.exit(1); });
