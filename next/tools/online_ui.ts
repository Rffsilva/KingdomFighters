// The Online menu in two real browser pages against a local Node server: sign up with an invite, found a Kingdom, join it with its
// invite code, both enter the room, one takes the party down the Crypt and both draw it. `npx tsx tools/online_ui.ts` from next/.
// Screenshots go to /tmp/online_ui_*.png.
import { createServer } from 'vite';
import { createRequire } from 'node:module';
import { startServer, haveData } from '../test/online/harness';

const require = createRequire('/opt/node-tools/');
const { chromium } = require('playwright');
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
    const p = await (await browser.newContext({ viewport: { width: 1100, height: 760 } })).newPage();
    p.on('pageerror', (e: Error) => console.log(`page${k} error:`, e.stack?.split('\n').slice(0, 5).join(' | ')));
    p.on('console', (m: any) => { if (m.type() === 'error') console.log(`page${k} console:`, m.text()); });
    await p.goto(url);
    await p.waitForSelector('body[data-ready="1"]', { timeout: 60000 });
    return p;
  };
  const [a, b] = [await open(0), await open(1)];
  const shot = (p: any, n: string) => p.screenshot({ path: `/tmp/online_ui_${n}.png` });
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
  // the invite code the room shows
  await a.waitForFunction(() => document.querySelector('.panel b')?.textContent, null, { timeout: 10000 });
  const invite = await a.evaluate(() => document.querySelector('.panel b')!.textContent);
  console.log('invite', invite);

  await click(b, 'Make an account');
  await fill(b, 'email', 'bob@example.com'); await fill(b, 'password', 'password2'); await fill(b, 'name', 'Bob'); await fill(b, 'invite', String(invite));
  await click(b, 'Make the account');
  await b.waitForSelector('text=Online Kingdoms');
  await b.waitForSelector('text=Greywater');
  await b.getByRole('button', { name: /Greywater/ }).click();
  await b.waitForSelector('text=In the courtyard');
  await a.waitForFunction(() => (window as any).__online.players().length === 2, null, { timeout: 15000 });
  await shot(a, 'room');
  console.log('both in the room:', await a.evaluate(() => (window as any).__online.players().map((p: any) => p.name)));

  await click(a, 'Crypt dungeon'); await click(b, 'Crypt dungeon');
  await sleep(800);
  await shot(a, 'gate');
  await click(a, 'Go together');
  await sleep(3000);
  console.log(await a.evaluate(() => { const r = (window as any).__online.room; return JSON.stringify({ k: r.descentKind, d: !!r.descent, ref: r.refusals, said: r.said, setups: r.descentSetups.length, status: document.body.innerText.slice(0, 300) }); }));
  await a.waitForSelector('canvas', { timeout: 20000 });
  await b.waitForSelector('canvas', { timeout: 20000 });
  await sleep(6000);
  const state = (p: any) => p.evaluate(() => { const r = (window as any).__online.room; return { kind: r.descentKind, ready: r.descent?.ready, tick: r.descent?.game?.sim?.tick ?? 0 }; });
  const sa = await state(a), sb = await state(b);
  await shot(a, 'dungeon_a'); await shot(b, 'dungeon_b');
  console.log('dungeon', JSON.stringify(sa), JSON.stringify(sb));
  if (sa.kind !== 'dungeon' || !(sa.tick > 120) || !(sb.tick > 120)) throw new Error('the dungeon did not run');
  await browser.close(); await vite.close(); await server.stop();
  console.log('ok');
  process.exit(0);
}
main().catch((e) => { console.error('FAILED', e); process.exit(1); });
