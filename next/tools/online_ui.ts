// The Online menu in two real browser pages against a local Node server: sign up with an invite, found a Kingdom, join it by its
// friend link (one click, a guest account), both enter the room, one takes the party down the Crypt and both draw it. `npx tsx tools/online_ui.ts` from next/.
// Screenshots go to $KF_SHOTS (default: the temp folder) as online_ui_*.png.
import { createServer } from 'vite';
import { createRequire } from 'node:module';
import { tmpdir } from 'node:os';
/** A context that previews a parked list (KF_PARKED=none plays the parked modes too; Project Hal sets it). */
const withParked = async (ctx: any) => { const v = process.env.KF_PARKED; if (v) await ctx.addInitScript((list: string) => { try { localStorage.setItem("kf.parked", list); } catch { /* no storage */ } }, v); return ctx; };
import { startServer, haveData } from '../test/online/harness';

const { chromium } = createRequire(import.meta.url)('./playwright_any.cjs');
const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms));

async function main() {
  if (!haveData) throw new Error('npm run data and node tools/bundle_data.mjs first');
  // KF_SERVER=ws://127.0.0.1:8097 KF_BOOT=<access code>: a LOCAL Godot server instead of the Node one (wire check). Never the live server.
  const external = process.env.KF_SERVER ? { url: process.env.KF_SERVER, boot: process.env.KF_BOOT ?? '' } : null;
  if (external && !/^ws:\/\/(127\.0\.0\.1|localhost)/.test(external.url)) throw new Error('only a local server');
  const server: any = external ? { url: external.url, state: { ensureBootstrap: () => external.boot }, stop: async () => {} } : await startServer();
  const vite = await createServer({ server: { port: 5189, host: '127.0.0.1' }, logLevel: 'error' });
  await vite.listen();
  const browser = await chromium.launch({ args: ['--no-sandbox', '--disable-features=WebRtcHideLocalIpsWithMdns'] });
  const url = `http://127.0.0.1:5189/online.html?kf_server=${encodeURIComponent(server.url)}`;
  const open = async (k: number) => {
    const p = await (await withParked(await browser.newContext({ viewport: { width: 1100, height: 760 } }))).newPage();
    p.on('pageerror', (e: Error) => console.log(`page${k} error:`, e.stack?.split('\n').slice(0, 5).join(' | ')));
    p.on('console', (m: any) => { if (m.type() === 'error') console.log(`page${k} console:`, m.text()); });
    await p.goto(url);
    await p.waitForSelector('body[data-ready="1"]', { timeout: 60000 });
    return p;
  };
  const [a, b] = [await open(0), await open(1)];
  const shot = (p: any, n: string) => p.screenshot({ path: `${process.env.KF_SHOTS ?? tmpdir()}/online_ui_${n}.png` });
  const click = (p: any, label: string) => p.getByRole('button', { name: label }).first().click();
  const fill = (p: any, name: string, v: string) => p.fill(`input[name="${name}"]`, v);
  const boot = server.state.ensureBootstrap();

  await click(a, 'Make an account');
  await fill(a, 'email', 'ann@example.com'); await fill(a, 'password', 'password1'); await fill(a, 'name', 'Ann'); await fill(a, 'invite', boot);
  await shot(a, 'signup');
  await click(a, 'Make the account');
  await a.waitForSelector('text=Online Kingdoms');
  await fill(a, 'kingdom', 'Greywater'); await click(a, 'Found');
  await a.waitForSelector('text=Greywater');
  await shot(a, 'kingdoms');
  await a.getByRole('button', { name: /Greywater/ }).click();
  await a.waitForSelector('text=In the courtyard');
  // MODE=dungeon|survivors|world|siege|duel (default dungeon)
  const mode = process.env.MODE ?? 'dungeon';
  const doorLabel: Record<string, string> = { dungeon: 'Crypt dungeon', survivors: 'Survivors', world: 'Open World', siege: 'Siege' };
  // Ann steps to the gate and presses Invite friends: the link carries the gate, so Bob lands beside her.
  if (mode !== 'duel') await click(a, doorLabel[mode]);
  await a.locator('[data-invite]').click();
  await a.waitForFunction(() => (document.querySelector('[data-link]') as HTMLInputElement)?.value, null, { timeout: 10000 });
  const link = await a.evaluate(() => (document.querySelector('[data-link]') as HTMLInputElement).value);
  console.log('friend link', link);
  await shot(a, 'invite');
  if (!/\/\?join=[A-Z2-9]{4}-[A-Z2-9]{4}/.test(link) || (mode !== 'duel' && !link.includes(`at=${mode}`))) throw new Error('bad friend link');

  // Bob has no account: he opens the link (the title page hands it to online.html), sees who invites, and presses one button.
  // (the dev server's root is the spike page; the built site's root is the title page, launcher.html here)
  const dev = link.replace('/?', '/launcher.html?');
  await b.goto(dev);
  await b.waitForSelector('[data-join]', { timeout: 30000 }).catch(async (e: Error) => { console.log('b at', b.url(), await b.evaluate(() => document.body.innerText.slice(0, 300))); await shot(b, 'stuck'); throw e; });
  await b.fill('input[name="name"]', 'Bob');
  await shot(b, 'welcome');
  if (process.env.LATE) {
    // Ann has already gone down alone: Bob's party link takes him after her, into the run under way.
    await click(a, 'Go together');
    await a.waitForSelector('canvas', { timeout: 30000 });
    await sleep(2000);
    await b.locator('[data-join]').click();
    await b.waitForSelector('canvas', { timeout: 30000 });
    await b.waitForFunction(() => (window as any).__online.room?.descent?.ready, null, { timeout: 30000 });
    await sleep(4000);
    const seen = (p: any) => p.evaluate(() => { const g = (window as any).__online.room.descent.game; return { tick: g.sim.tick, seated: [...g.runner.seated].filter(Boolean).length }; });
    const la = await seen(a), lb = await seen(b);
    await shot(a, 'late_a'); await shot(b, 'late_b');
    console.log('late join', JSON.stringify(la), JSON.stringify(lb));
    if (la.seated !== 2 || lb.seated !== 2 || !(lb.tick > 120)) throw new Error('the friend did not join the run');
    await browser.close(); await vite.close(); await server.stop();
    console.log('ok'); process.exit(0);
  }
  await b.locator('[data-join]').click();
  await b.waitForSelector('text=In the courtyard', { timeout: 20000 });
  if (/join=/.test(b.url())) throw new Error('the link stayed in the address bar');
  await a.waitForFunction(() => (window as any).__online.players().length === 2, null, { timeout: 15000 });
  await shot(a, 'room');
  console.log('both in the room:', await a.evaluate(() => (window as any).__online.players().map((p: any) => p.name)));
  if (process.env.LINK) {
    // A member follows the same link with no card at all, and the guest keeps the account.
    await b.goto(dev);
    await b.waitForSelector('text=In the courtyard', { timeout: 60000 });
    console.log('second visit: straight into the room, door', await b.evaluate(() => (window as any).__online.door));
    await b.keyboard.press('Escape');
    await b.waitForSelector('[data-keep]:not([hidden])', { timeout: 10000 });
    await shot(b, 'guest_kingdoms');
    await b.fill('[data-keep] input[name="email"]', 'bob@example.com'); await b.fill('[data-keep] input[name="password"]', 'password2');
    await b.locator('[data-keep] button').click();
    await b.waitForSelector('text=Account kept', { timeout: 10000 });
    await shot(b, 'kept');
    await browser.close(); await vite.close(); await server.stop();
    console.log('ok'); process.exit(0);
  }

  if (mode === 'duel') { await click(a, 'Duel: left mark'); await click(b, 'Duel: right mark'); }
  else {
    await a.waitForFunction((d: string) => (window as any).__online.standing(d) === 2, mode, { timeout: 10000 });
    await click(a, 'Go together');
  }
  await a.waitForSelector('canvas', { timeout: 30000 });
  await b.waitForSelector('canvas', { timeout: 30000 });
  await sleep(5000);
  const state = (p: any) => p.evaluate(() => { const r = (window as any).__online.room; return { kind: r.duel ? 'duel' : r.descentKind, tick: r.duel ? r.duel.match_state.sim.tick : r.descent?.game?.sim?.tick ?? 0 }; });
  const sa = await state(a), sb = await state(b);
  await shot(a, `${mode}_a`); await shot(b, `${mode}_b`);
  console.log(mode, JSON.stringify(sa), JSON.stringify(sb));
  if (sa.kind !== mode || !(sa.tick > 120) || !(sb.tick > 120)) throw new Error('the run did not run');
  if (process.env.CARDS) {
    await a.evaluate(() => { const g = (window as any).__online.room.descent.game; g.run.waiting = g.run.waiting.map(() => 1); });
    await a.waitForSelector('[data-card="0"]', { timeout: 8000 });
    await shot(a, 'survivors_cards');
    await a.click('[data-card="0"]');
    await sleep(1500);
    console.log('after click:', await a.evaluate(() => { const o = (window as any).__online.room.descent; return JSON.stringify({ hands: o.game.hands.map((h: any) => h.length), waiting: o.game.run.waiting, paused: o.game.owner_paused?.(), card: !!document.querySelector('[data-card]'), tick: o.game.sim.tick, own: o.game.owner_own, owner: !!o.owner }); }));
    await a.waitForFunction(() => !document.querySelector('[data-card="0"]'), null, { timeout: 8000 });
    console.log('card taken, waiting:', await a.evaluate(() => JSON.stringify((window as any).__online.room.descent.game.run.waiting)));
    await browser.close(); await vite.close(); await server.stop();
    console.log('ok'); process.exit(0);
  }
  if (process.env.DROP) {
    await a.evaluate(() => { (window as any).__online.retryDelays = [300, 600]; (window as any).__online.room.transport.closed.$emit(); });
    await sleep(700);
    console.log('state:', await a.evaluate(() => { const o = (window as any).__online; return JSON.stringify({ ended: o.room?.endedReason, st: o.status, at: o.attempts, n: o.notice, k: !!o.kingdom }); }));
    console.log('dropped:', await a.evaluate(() => document.querySelector('button[data-result], div[style*="z-index: 15"]')?.parentElement?.textContent ?? 'no overlay'));
    await shot(a, `${mode}_dropped`);
    await a.waitForFunction(() => (window as any).__online.notice === 'Connection won back.' && !document.querySelector('div[style*="z-index: 15"]') && (window as any).__online.status === '' && !!(window as any).__online.room, null, { timeout: 15000 });
    console.log('won back, run view closed:', await a.evaluate(() => !document.querySelector('canvas')));
    await browser.close(); await vite.close(); await server.stop();
    console.log('ok'); process.exit(0);
  }
  // End the run on page a (forced: the party's sim is not touched on b) and read the result overlay and the pay.
  const before = await a.evaluate(() => localStorage.getItem('kf.next.save.v2')?.length ?? 0);
  await a.evaluate((m: string) => {
    const g = (window as any).__online.room.descent?.game;
    if (m === 'survivors') g.run.fell = true;
    else if (m === 'dungeon') { g.runner.rooms[g.map.chest_room].set('cleared', true); }
    else if (m === 'siege') { g.runner.lost = true; g.runner.lost_reason = 'gate'; }
    else if (m === 'duel') (window as any).__online.room.link.duel_ended.$emit((window as any).__online.room.myId, []);
  }, mode);
  await sleep(1500);
  const res = await a.evaluate(() => document.querySelector('button[data-result]')?.parentElement?.parentElement?.textContent ?? '');
  console.log('result:', res);
  await shot(a, `${mode}_result`);
  if (mode !== 'world' && !res) throw new Error('no result overlay');
  if (mode !== 'world') { await a.getByRole('button', { name: 'Back to the room' }).click(); await sleep(500); console.log('back in the room:', await a.evaluate(() => !!document.querySelector('.kf-menu:not([hidden])'))); }
  await browser.close(); await vite.close(); await server.stop();
  console.log('ok');
  process.exit(0);
}
main().catch((e) => { console.error('FAILED', e); process.exit(1); });
