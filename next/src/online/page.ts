// online.html: the online client in a page. The page is driven through `window.kfo` (the tests do, and later the menus): sign in, make or
// join a Kingdom, enter its room (WebRTC between the party's players, the room as the fallback), step a descent or a duel.
import * as G from '../gd/runtime';
import { bootData } from '../client/boot';
import { RtcPeerLink } from '../../netcode/src/peerLink';
import { CharacterSheet } from '../game/character_sheet';
import { NetInput } from '../game/net_input';
import { OwnerScenario } from '../game/owner_scenario';
import { SimInput } from '../sim/sim_input';
import { Facing } from '../sim/facing';
import { AutoFlags } from '../sim/auto_flags';
import { OnlineAccount, OnlineRoom } from './client';

const q = new URLSearchParams(location.search);
const url = q.get('kf_server') ?? 'ws://127.0.0.1:8080';
const net = q.get('kf_net') === 'rollback' ? 'rollback' : 'owner';
const direct = q.get('direct') !== '0';
const status = document.getElementById('status')!;

let account: OnlineAccount;
let room: OnlineRoom | null = null;
let loop: ReturnType<typeof setInterval> | null = null;
let ticks = 0;

function sheetOf(name: string, archetype: string, level: number): any {
  const s = new CharacterSheet();
  s.name = name;
  const a = G.res(`res://data/archetypes/${archetype}.tres`);
  s.start_as(a);
  s.start_fixed_kit(a);
  s.level = level;
  return s;
}

const api = {
  async boot() { await bootData(); account = new OnlineAccount({ url, net }); return true; },
  async register(invite: string, email: string, name: string, password: string) { return account.register(invite, email, name, password); },
  async login(email: string, password: string) { return account.login(email, password); },
  createKingdom: (name: string) => account.createKingdom(name),
  makeInvite: (kingdom: string) => account.makeInvite(kingdom),
  realm: (kingdom: string, op: string, extra: Record<string, unknown> = {}) => account.realm(kingdom, op, extra),
  async enter(kingdom: string, name: string, archetype = 'barbarian', level = 5) {
    room = new OnlineRoom({ url, net, makeLink: direct ? () => new RtcPeerLink() : undefined }, sheetOf(name, archetype, level), 0);
    await room.enter(kingdom, account.token);
    room.startPump();
    return room.myId;
  },
  stand(x: number, y: number, facing = 0) { room!.link.set_position(new G.V2i(x * 100, y * 100), facing); },
  descend(theme = 0, level = 1, monsterLevel = 5) { room!.link.request_descent(theme, level, monsterLevel, 0, false); },
  duelMark(mark: number) { room!.link.ready_at(mark); },
  /** The room's view for a test or a menu. */
  state() {
    const r = room!;
    const d = r.descent;
    const sim = d?.game?.sim ?? r.duel?.match_state?.sim ?? null;
    return {
      myId: r.myId, remotes: r.remoteIds(), kind: r.descentKind, descending: !!d, ready: d?.ready ?? false, dueling: !!r.duel,
      tick: sim?.tick ?? 0, health: sim ? sim.fighters.map((f: any) => f.health_milli) : [], duelResults: r.duelResults, refusals: r.refusals,
      direct: r.link?.mesh?.ever_open ? 1 : 0, meshPeers: r.link?.mesh ? r.link.mesh.peers().length : -1,
      rtc: r.link?.mesh ? [...(r.link.mesh.mesh as any).links.values()].map((e: any) => e.link ? `${e.link.pc?.connectionState}/${e.link.pc?.iceConnectionState}/${e.link.pc?.iceGatheringState}/age${e.age}` : 'none') : [], ended: r.endedReason,
      owner: d?.owner ? { host: d.owner.is_host(), played: d.owner.ticks_played } : null,
    };
  },
  /** Steps whatever game the room has (descent or duel) at 60 a second with a simple bot. */
  play(attack = true) {
    if (loop) clearInterval(loop);
    room!.stopPump();
    ticks = 0;
    loop = setInterval(() => {
      const r = room!;
      if (r.descent) {
        const d = r.descent;
        r.stepDescent(NetInput.pack(OwnerScenario.bot(d.game, d.side, 2, ticks)));
      } else if (r.duel) {
        const input = new SimInput();
        if (attack && r.duel.side === 0) { input.move_dir = Facing.from_offset(1, 0); input.auto_flags = AutoFlags.ALL; input.normal = ticks % 12 < 2; }
        r.stepDuel(NetInput.pack(input));
      } else r.idle();
      ticks++;
    }, 1000 / 60);
  },
  stop() { if (loop) clearInterval(loop); loop = null; room?.startPump(); },
};
(window as any).kfo = api;
// With ?ui=0 only the scripted API is there (the browser test); otherwise the menu opens.
const devLine = q.get('ui') === '0' || q.has('dev');
if (q.get('ui') !== '0') {
  status.textContent = 'Loading the game data...';
  import('./menu').then((m) => m.openOnline()).then(() => { status.textContent = devLine ? devText() : ''; }).catch((e) => {
    // A page whose data did not download (a dead connection, a 404) says so in a sentence and offers a new try, never a stack trace.
    console.error(e);
    const raw = String((e as Error)?.message ?? e);
    status.textContent = /too long|too old/.test(raw) ? raw : 'The game could not load. Check your connection.';
    const again = document.createElement('button');
    again.textContent = 'Try again'; again.onclick = () => location.reload();
    again.style.cssText = 'display:block;margin-top:14px;padding:10px 18px;font:16px Cinzel,Georgia,serif;background:#29232e;color:#ecdfc4;border:2px solid #8c6a2c;border-radius:8px;cursor:pointer';
    status.after(again); again.focus();
  });
}
// The developer line (which server, which netcode) shows only on the scripted page or with ?dev=1: players see the menu alone.
function devText(): string { return `online client ready (server ${url}, ${net}, direct links ${direct ? 'on' : 'off'})`; }
if (q.get('ui') === '0') status.textContent = devText();
