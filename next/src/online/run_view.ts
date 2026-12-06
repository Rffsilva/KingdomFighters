// The view of a game the online room started (a descent, a duel): draws the game's sim with the PixiJS client and steps it with the
// player's input every tick, through OnlineRoom (owner session or rollback). View-side only; the sim is the room's.
import { Renderer } from '../client/renderer';
import { Input, mountTouchControls } from '../client/input';
import { toSimInput } from '../client/sim_input';
import { lookOf } from '../client/look';
import { GameAudio } from '../client/audio';
import { dungeonArea, dungeonProps } from '../client/dungeon_view';
import { DungeonRunner } from '../sim/dungeon_runner';
import { SimInput } from '../sim/sim_input';
import { NetInput } from '../game/net_input';
import { SnapshotBuilder } from '../view/snapshot';
import type { AreaView, Snapshot } from '../client/contract';
import type { OnlineRoom } from './client';

const PLAIN: AreaView = { halfWidth: 2400, halfHeight: 2400, theme: 'plain', ambient: 0.9, floorTiles: ['terrain/floor_slab_0', 'terrain/floor_slab_1', 'terrain/floor_slab_2'], floorTint: 0xa89888, walls: [] };

export class RunView {
  private r = new Renderer({ viewHeight: 560 });
  private input = new Input();
  private audio = new GameAudio();
  private builder: SnapshotBuilder | null = null;
  private kind = '';
  private area: AreaView = PLAIN;
  private game: any = null;
  private raf = 0;
  private acc = 0;
  private last = 0;
  private snap: Snapshot | null = null;
  private ready = false;
  /** Called when the run is over or the player leaves (Esc twice). */
  onExit: () => void = () => {};
  hint = '';

  constructor(private room: OnlineRoom) {}

  async start(): Promise<void> {
    await this.r.init();
    mountTouchControls(this.input);
    void this.audio.loadBank();
    window.addEventListener('pointerdown', () => this.audio.unlock(), { once: true });
    this.r.onEvent = (e) => { if (e.type === 'sound') this.audio.play(e.name, e.x !== undefined ? [e.x, e.y ?? 0] : undefined); else if (e.type === 'cue') this.audio.playCue(e); };
    this.ready = true;
    this.last = performance.now();
    this.raf = requestAnimationFrame(this.loop);
  }

  stop(): void {
    cancelAnimationFrame(this.raf);
    this.ready = false;
    this.r.app.canvas.remove();
    document.querySelectorAll('.kf-touch').forEach((e) => e.remove());
  }

  /** The sim to draw and the seat that is this player's. */
  private current(): { sim: any; seat: number; kind: string; game: any } | null {
    const r = this.room;
    if (r.descent) {
      const g = r.descent.game;
      return g?.sim ? { sim: g.sim, seat: r.descent.side ?? 0, kind: r.descentKind, game: g } : null;
    }
    if (r.duel) return { sim: r.duel.match_state.sim, seat: r.duel.side, kind: 'duel', game: r.duel.match_state };
    return null;
  }

  private prepare(kind: string, game: any, seat: number): void {
    this.kind = kind; this.game = game;
    this.area = PLAIN;
    if (kind === 'dungeon' && game.map && game.run) {
      this.area = dungeonArea(game.map, String(game.run.theme.id)).area;
    }
    this.builder = new SnapshotBuilder({ player: seat, look: lookOf, area: () => this.area, hint: () => this.hint });
  }

  private loop = (now: number) => {
    if (!this.ready) return;
    const dt = Math.min(0.1, (now - this.last) / 1000);
    this.last = now;
    this.acc += dt;
    const cur = this.current();
    if (!cur) { this.onExit(); return; }
    if (!this.builder || this.game !== cur.game) this.prepare(cur.kind, cur.game, cur.seat);
    const inp = this.input.poll();
    if (inp.pressed.menu) { this.room.leaveDescent(); this.onExit(); return; }
    let steps = 0;
    const events: Snapshot['events'] = [];
    while (this.acc >= 1 / 60 && steps < 4) {
      this.acc -= 1 / 60; steps++;
      const mine = toSimInput(inp, !!cur.sim.fighters[cur.seat]?.stats.weapon?.shield);
      const packed = NetInput.pack(mine);
      const advanced = this.room.duel ? this.room.stepDuel(packed) : this.room.stepDescent(packed);
      if (advanced || this.room.duel) {
        const s: any = this.builder!.build(cur.sim);
        if (this.kind === 'dungeon') s.props = dungeonProps(this.game.map, !!this.game.runner?.chest_opened?.[cur.seat], (f: any) => DungeonRunner.spikes_up(f, this.game.sim.tick));
        events.push(...s.events);
        this.snap = s;
      }
      if (!this.room.descent && !this.room.duel) break;
    }
    if (steps === 4) this.acc = 0;
    if (this.snap) {
      const s = { ...this.snap, events: steps ? events : [] };
      const me = this.snap.fighters.find((f: any) => f.faction === 'player') ?? this.snap.fighters[0];
      if (me) this.audio.listener = [me.x / 100, me.y / 100];
      this.r.render(s, dt);
    }
    this.raf = requestAnimationFrame(this.loop);
  };
}
export { SimInput };
