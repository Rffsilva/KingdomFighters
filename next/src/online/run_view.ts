// The view of a game the online room started (a descent, a duel): draws the game's sim with the PixiJS client and steps it with the
// player's input every tick, through OnlineRoom (owner session or rollback). View-side only; the sim is the room's.
import { h } from '../ui/dom';
import { Renderer } from '../client/renderer';
import { Input, mountTouchControls, sayButtons } from '../client/input';
import { slotLegends } from '../client/shell';
import { toSimInput } from '../client/sim_input';
import { monsterLook as lookOf } from '../modes/monster_look';
import { pageAudio, bedFor, wakeOnPress } from '../client/audio';
import { themeTrack } from '../modes/mode_sounds';
import { volumesOf } from '../client/sfx';
import { SettingsStore, autoMask } from '../ui/views/settings';
import { combatOptions } from '../client/sim_input';
import { dungeonArea, dungeonDyn, dungeonProps } from '../client/dungeon_view';
import { DungeonRunner } from '../sim/dungeon_runner';
import { FighterState } from '../sim/fighter_state';
import { SimInput } from '../sim/sim_input';
import { NetInput } from '../game/net_input';
import { SnapshotBuilder } from '../view/snapshot';
import type { AreaView, Snapshot } from '../client/contract';
import { WorldPaint } from '../modes/world_paint';
import { visibleSnapshot } from '../modes/mode_kit';
import { themeField, themeLook, themeTextures } from '../modes/theme_floor';
import { battleArea, battleProps, battleView } from '../modes/battle_view';
import { settle, bankOuting, openWorldChest, noteOuting, bankKills, duelOutcome, type Outcome } from './results';
import { ResultOverlay } from '../modes/result_overlay';
import { CardOverlay } from '../modes/card_overlay';
import type { Save } from '../client/local_save';
import type { OnlineRoom } from './client';

const U = 100;

const PLAIN: AreaView = { halfWidth: 2400, halfHeight: 2400, theme: 'plain', ambient: 0.9, floorTiles: ['terrain/floor_slab_0', 'terrain/floor_slab_1', 'terrain/floor_slab_2'], floorTint: 0xa89888, walls: [] };

export class RunView {
  private r = new Renderer({ viewHeight: 560 });
  private dropTouch: () => void = () => {};
  private menuButton: HTMLButtonElement | null = null;
  private leaveAsked = -1e9;
  private shownAt = 0;
  private input = new Input();
  private audio = pageAudio();
  private dropWake: () => void = () => {};
  /** What the page played before the run (the menus' tune, the courtyard's tune and bed): it comes back when the run ends. */
  private before = { music: '', bed: '' };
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

  private paint: WorldPaint | null = null;
  private cards = new CardOverlay();
  private pickCard = 0;
  private pickedHand: any = null;
  private outcome: Outcome | null = null;
  private overlay = false;
  private card = new ResultOverlay();
  private banked = { xp: 0, gold: 0 };
  private duelsSeen = 0;
  private lastSeat = 0;
  private lastKind = '';
  private peak = 1;
  private note = '';
  private noteUntil = 0;

  /** `hero` is the player's own save (sheet and chest): the game pays locally, the server only stores. */
  constructor(private room: OnlineRoom, private hero: (() => Save | null) = () => null, private current_room: () => OnlineRoom | null = () => room) {
    this.duelsSeen = room.duelResults.length;
  }

  async start(): Promise<void> {
    await this.r.init();
    // Over whatever the page holds (the Kingdom page keeps its hidden courtyard canvas in the flow: this one would be drawn a screen below it).
    Object.assign(this.r.app.canvas.style, { position: 'fixed', left: '0', top: '0' });
    this.dropTouch = mountTouchControls(this.input);
    // A phone has no Menu key: this button is the way out of a run (a tap is the Menu press, two taps leave), as the solo modes' pause button.
    this.menuButton = h("button", { "aria-label": "Menu", onclick: () => this.input.press("menu"), style: {
      position: "fixed", top: "calc(10px + env(safe-area-inset-top))", right: "calc(10px + env(safe-area-inset-right))", width: "44px", height: "44px", zIndex: "6",
      borderRadius: "50%", border: "2px solid #8c6a2c", background: "#1a1418cc", color: "#ecdfc4", font: "20px Cinzel, serif", cursor: "pointer" } }, "\u2630") as HTMLButtonElement;
    document.body.append(this.menuButton);
    // The player's settings (volumes, shake, hints, the Combat options) hold in a run as everywhere else.
    const v = new SettingsStore().values;
    this.audio.setVolumes(volumesOf(v));
    combatOptions.mask = autoMask(v);
    this.r.shakeOn = v.shake; this.r.fx.reducedEffects = v.reducedFx; this.r.hintsOn = v.hints; this.r.bigText = v.bigText;
    void this.audio.loadBank();
    // Sound is allowed from the first press, key or tap.
    this.before = { music: this.audio.wanted, bed: this.audio.wantedBed };
    this.dropWake = wakeOnPress(this.audio);
    this.r.onEvent = (e) => { if (e.type === 'sound') this.audio.play(e.name, e.x !== undefined ? [e.x, e.y ?? 0] : undefined); else if (e.type === 'cue') this.audio.playCue(e); };
    document.addEventListener('visibilitychange', this.bankOnHide);
    document.addEventListener('visibilitychange', this.onVisible);
    window.addEventListener('pagehide', this.onPageHide);
    this.ready = true;
    this.last = performance.now();
    this.raf = requestAnimationFrame(this.loop);
  }

  stop(): void {
    cancelAnimationFrame(this.raf);
    document.removeEventListener('visibilitychange', this.bankOnHide);
    document.removeEventListener('visibilitychange', this.onVisible);
    this.stopTimer();
    this.dropWake();
    window.removeEventListener('pagehide', this.onPageHide);
    this.ready = false;
    this.r.app.canvas.remove();
    this.card.hide();
    this.cards.hide();
    this.dropTouch();
    this.menuButton?.remove(); this.menuButton = null;
    this.input.dispose();
    // Back to the page: its own tune (the menus' or the courtyard's) and its bed, not always the title's.
    if (this.before.bed) void this.audio.playAmbience(this.before.bed).catch(() => {}); else this.audio.stopAmbience(0.5);
    void this.audio.playMusic(this.before.music || 'title').catch(() => {});
    // Not `destroy(true)`: that also empties Pixi's global pools, which the page's courtyard picture still draws with (it went black after every run).
    try { this.r.app.destroy({ removeView: true }, { children: true }); } catch { /* already gone */ }
  }

  /** How many players take part in this run (the most seated at once, so a friend who left or fell does not hand the rest a bigger share of the gold):
   *  the run's seats, not everyone standing in the courtyard room. */
  private party(): number {
    const ids: any = this.room.descent?.seat_ids;
    let seated = 0;
    if (ids?.length !== undefined) for (let k = 0; k < ids.length; k++) if (Number(ids[k]) >= 0) seated++;
    if (seated > this.peak) this.peak = seated;
    return Math.max(1, this.peak);
  }

  /** Survivors holds the whole party still while any seat's card hand is open: who the others wait for ("" when nobody, or when it is this player's own hand). */
  private waitingFor(seat: number): string {
    const g = this.game;
    if (this.kind !== 'survivors' || !g?.run?.seated || !g._hand_open) return '';
    const names: string[] = [];
    for (let k = 0; k < g.run.seated.length; k++) {
      if (k === seat || !g.run.seated[k] || !g._hand_open[k]) continue;
      const n = String(this.room.descent?.seat_names?.[k] ?? '').trim();
      names.push(n || 'a friend');
    }
    return names.length ? `Waiting for ${names.join(' and ')} to pick a card` : '';
  }

  /** What Interact does where this player stands in an Open World outing (the solo outing's prompt): a chest to open, the gate home. */
  private worldPrompt(seat: number): string {
    const r = this.game?.runner, me = r?.players?.[seat];
    if (!r || me === undefined || !r.chest_at || !this.game.map) return '';
    if (this.game.sim.fighters[me]?.status === FighterState.Status.KO) return '';
    if (r.chest_at(me) >= 0) return 'Press interact to open the chest';
    if (this.game.map.gate && r.near(me, this.game.map.gate)) return 'Press interact to return to the castle';
    return '';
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
    this.kind = kind; this.game = game; this.lastSeat = seat; this.lastKind = kind;
    this.area = PLAIN; this.paint = null; this.outcome = null; this.banked = { xp: 0, gold: 0 }; this.peak = 1;
    if (kind === 'dungeon' && game.map && game.run) {
      this.area = dungeonArea(game.map, String(game.run.theme.id)).area;
    } else if (kind === 'world' && game.map) {
      this.paint = new WorldPaint(game.map, game.map.arena ? 0.78 : 0.9);
      this.area = this.paint.area;
    } else if (kind === 'siege' && game.battle) {
      this.area = battleArea(game.battle, game.runner, game.sim.config);
    } else if (kind === 'duel') {
      this.area = { ...PLAIN, halfWidth: 1200, halfHeight: 900, ambient: 0.85 };
    }
    if (kind === 'world') { try { noteOuting(this.hero()); } catch { /* the save is the page's */ } }
    this.playTracks(kind, game);
    this.builder = new SnapshotBuilder({ player: seat, look: lookOf, area: () => this.areaNow(), hint: () => this.hint, hintIsStatus: () => this.hint.startsWith('Waiting for') || (!!this.note && this.hint === this.note) || this.hint.startsWith('Press interact') });
  }

  /** The place's tune and bed, as the solo modes ask for them (a run was silent but for the title's tune before). Never throws: no sound is no reason to stop a run. */
  private playTracks(kind: string, game: any): void {
    try {
      let music = 'battle', bed = '';
      if (kind === 'dungeon' && game.run) { const id = String(game.run.theme.id); music = themeTrack(id); bed = bedFor(id); }
      else if (kind === 'survivors' && game.run?.themes) { const id = String(game.run.themes[game.run.act].id); music = themeTrack(id) === 'battle' ? 'arena' : id; bed = bedFor(id); }
      else if (kind === 'siege') { music = 'siege'; bed = 'siege'; }
      else if (kind === 'world' && (game.map?.region ?? game.region)) { const reg = game.map?.region ?? game.region; music = String(reg.music || 'scrapmoor'); bed = bedFor(String(reg.id), String(reg.theme ?? '')); }
      void this.audio.playMusic(music).catch(() => {});
      if (bed) void this.audio.playAmbience(bed).catch(() => {}); else this.audio.stopAmbience(0.5);
    } catch { /* the run goes on without its tune */ }
  }

  /** The survivors' field changes with its act; the other areas are fixed per run. */
  private areaNow(): AreaView {
    if (this.kind === 'survivors' && this.game?.run?.themes) {
      const g = this.game, theme = String(g.run.themes[g.run.act].id), look = themeLook(theme), half = Number(g.cfg.field_half_px);
      if ((this.area as any).key !== `survivor:${theme}`) {
        this.area = { key: `survivor:${theme}`, halfWidth: half + 100, halfHeight: half + 100, theme: 'plain', ambient: look.ambient + 0.12, floorTiles: [], floorTint: 0xffffff, walls: [], groundTextures: themeTextures(theme), ground: themeField(theme, half) } as any;
      }
    }
    return this.area;
  }

  /** The built snapshot with this mode's props and what the player can see (the solo modes' own shaping). */
  private shape(s: any, sim: any, seat: number): any {
    const g = this.game;
    if (this.kind === 'dungeon') { s.props = dungeonProps(g.map, !!g.runner?.chest_opened?.[seat]); s.dungeon = dungeonDyn(g.map, g.runner, g.sim.tick, (f: any, t: number) => DungeonRunner.spikes_up(f, t)); }
    else if (this.kind === 'survivors') {
      s.props = g.run.shard_pos.map((p: any, k: number) => {
        const big = g.run.shard_value[k] >= 8;
        return { id: 20000 + k, x: p.x * U, y: p.y * U, texture: 'terrain/prop_soul_shard', scale: big ? 0.5 : 0.32, anchor: [0.5, 0.6], light: big ? { radius: 70, color: 0x8ab8ff, intensity: 0.5 } : undefined };
      });
      s = visibleSnapshot(s, sim, seat, 1800);
    } else if (this.kind === 'world' && this.paint) {
      s.props = this.paint.props(g.runner);
      s = visibleSnapshot(s, sim, seat);
    } else if (this.kind === 'siege') {
      s.props = battleProps(g.battle, g.runner);
      s = battleView(s, sim, g.runner, seat);
    }
    return s;
  }

  /** A Survivors card hand the party's run dealt this player: shown as the solo mode shows it; the pick travels in the next input (1 to 3). */
  private handOf(seat: number): void {
    const hand: any[] = this.kind === 'survivors' ? (this.game?.hands?.[seat] ?? []) : [];
    if (!hand.length) { this.pickedHand = null; if (this.cards.open) this.cards.hide(); }
    else if (!this.cards.open && hand !== this.pickedHand) this.cards.show(hand, `Run level ${this.game.run.run_level}`, (i) => { this.pickCard = i + 1; this.pickedHand = hand; });
    this.cards.pollPad();
  }

  private show(o: Outcome, noButton = false): void {
    if (this.overlay) return;
    this.outcome = o; this.overlay = true; this.shownAt = performance.now();
    this.card.show(o.title, o.won, o.lines, noButton ? [] : [{ label: 'Back to the room', run: () => this.finish() }]);
  }

  /** An Open World outing has no end, so what it earned is banked when the player leaves: a tab closed or sent to the background (a phone) would lose it. */
  private bankOnHide = () => {
    if ((this.lastKind !== 'world' && this.lastKind !== 'dungeon') || this.outcome || !this.game?.runner || (document.visibilityState !== 'hidden' && !this.closing)) return;
    try {
      if (this.lastKind === 'world') bankOuting(this.game, this.hero(), this.party(), this.banked);
      else bankKills(this.game, this.hero(), this.lastSeat, this.banked);
    } catch { /* the save is the page's */ }
  };
  /** The page is hidden: the browser stops requestAnimationFrame, which would stop the whole party's game when this is the owner's tab. A timer steps
   *  the run instead (a hidden tab's timers run about once a second, so a call may owe up to a second of steps); showing the tab drops the debt. */
  private timer: ReturnType<typeof setInterval> | null = null;
  private stopTimer(): void { if (this.timer) { clearInterval(this.timer); this.timer = null; } }
  private onVisible = () => {
    if (!this.ready) return;
    if (document.hidden) {
      if (!this.timer && (this.room.descent || this.room.duel)) this.timer = setInterval(() => this.loop(performance.now()), 1000 / 60);
    } else {
      this.stopTimer();
      this.acc = 0; this.last = performance.now();
      cancelAnimationFrame(this.raf);
      this.raf = requestAnimationFrame(this.loop);
    }
  };
  /** The next frame: the screen's while shown; a hidden page is stepped by the timer. */
  private next(): void { if (!document.hidden) this.raf = requestAnimationFrame(this.loop); }
  private closing = false;
  private onPageHide = () => {
    this.closing = true; this.bankOnHide(); this.closing = false;
    // A closing tab in a Survivors run on pays like leaving it (once: `outcome` is set).
    if (this.lastKind === 'survivors' && !this.outcome && this.game?.run && this.ready) { try { this.outcome = settle('survivors', this.game, this.lastSeat, this.hero(), this.party(), this.room.descent, this.banked, true); } catch { /* the save is the page's */ } }
  };

  /** Leaves the run (Back to the room or Esc): an Open World outing banks its earnings first. */
  private finish(): void {
    if (this.lastKind === 'world' && !this.outcome) { const o = bankOuting(this.game, this.hero(), this.party(), this.banked); if (o) this.outcome = o; }
    // Leaving a Survivors run on pays what it earned, as the solo mode does.
    if (this.lastKind === 'survivors' && !this.outcome && this.game?.run) { try { this.outcome = settle('survivors', this.game, this.lastSeat, this.hero(), this.party(), this.room.descent, this.banked, true); } catch { /* the save is the page's */ } }
    // Leaving a dungeon floor before its chest keeps the XP of the kills too.
    if (this.lastKind === 'dungeon' && !this.outcome) { try { bankKills(this.game, this.hero(), this.lastSeat, this.banked); } catch { /* the save is the page's */ } }
    try { this.room.leaveDescent(); } catch { /* the link is gone */ }
    this.onExit();
  }

  private loop = (now: number) => {
    if (!this.ready) return;
    const hidden = document.hidden;
    const dt = Math.min(hidden ? 1 : 0.1, (now - this.last) / 1000);
    this.last = now;
    this.acc += dt;
    // The connection dropped: say so, and leave when the session has won a new room back (the run was the old room's).
    if (this.room.lost() && !this.overlay) this.show({ title: 'Connection lost', won: false, lines: ['Trying to get back into the Kingdom.'] }, true);
    if (this.current_room() !== this.room) { this.onExit(); return; }
    if (this.room.lost()) {
      const inp = this.input.poll();
      if (inp.pressed.menu) { this.finish(); return; }
      if (this.snap) this.r.render({ ...this.snap, events: [] }, dt);
      this.next();
      return;
    }
    const cur = this.current();
    if (!cur) {
      // A duel that just ended shows its result over the last frame; nothing else ends without the player leaving.
      if (this.lastKind === 'duel' && !this.overlay) {
        const n = this.room.duelResults.length, last = this.room.duelResults[n - 1];
        this.show(n > this.duelsSeen && last ? duelOutcome(last.winner, this.room.myId) : { title: 'The duel is over', won: false, lines: [] });
      }
      if (this.overlay && this.snap) {
        const o = this.input.poll();
        if (now - this.shownAt > 700 && (o.pressed.interact || o.pressed.menu)) { if (!this.card.press()) { this.finish(); return; } if (!this.ready) return; /* the card's button left the run and took the picture down */ }
        this.r.render({ ...this.snap, events: [] }, dt); this.next(); return;
      }
      this.onExit(); return;
    }
    if (!this.builder || this.game !== cur.game) this.prepare(cur.kind, cur.game, cur.seat);
    const inp = this.input.poll();
    // Menu leaves the run, but only on the second press within three seconds: one slip of the finger does not end it for you.
    if (inp.pressed.menu) {
      if (now - this.leaveAsked < 3000) { this.finish(); return; }
      this.leaveAsked = now;
    }
    this.hint = now - this.leaveAsked < 3000 ? (this.input.device === 'touch' ? 'Tap the menu button again to leave the run' : 'Press Menu again to leave the run') : this.waitingFor(cur.seat);
    // A result card answers Interact (the pad's A, the key) like its button; not in the first moments, while the keys are still mashed.
    if (this.overlay && inp.pressed.interact && now - this.shownAt > 700) { this.card.press(); if (!this.ready) return; }
    // Interact at a camp's chest in the Open World opens the player's own chest (it was never possible in a party's outing).
    // and at the gate home it leaves the outing (what it earned is banked), as in the solo outing.
    if (this.kind === 'world' && !this.overlay) {
      const prompt = this.worldPrompt(cur.seat);
      if (inp.pressed.interact) {
        try {
          const said = openWorldChest(this.game, this.hero(), cur.seat);
          if (said) { this.note = said; this.noteUntil = now + 5000; }
          else if (prompt.includes('return to the castle')) { this.finish(); return; }
        } catch (e) { console.error(e); }
      }
      if (!this.hint && !(this.note && now < this.noteUntil)) this.hint = prompt;
    }
    if (this.note && !this.hint && now < this.noteUntil) this.hint = this.note;
    this.handOf(cur.seat);
    let steps = 0;
    const events: Snapshot['events'] = [];
    const most = hidden ? 60 : 4;
    while (this.acc >= 1 / 60 && steps < most) {
      this.acc -= 1 / 60; steps++;
      const mine = toSimInput(inp, !!cur.sim.fighters[cur.seat]?.stats.weapon?.shield);
      if (this.pickCard) { mine.pick = this.pickCard; this.pickCard = 0; }
      const packed = NetInput.pack(mine);
      const advanced = this.room.duel ? this.room.stepDuel(packed) : this.room.stepDescent(packed);
      if (advanced || this.room.duel) {
        const s: any = this.shape(this.builder!.build(cur.sim), cur.sim, cur.seat);
        events.push(...s.events);
        this.snap = s;
      }
      if (!this.room.descent && !this.room.duel) break;
    }
    if (!this.overlay && this.room.descent) {
      const out = settle(this.kind, this.game, cur.seat, this.hero(), this.party(), this.room.descent, this.banked);
      if (out) this.show(out);
    }
    if (steps === most) this.acc = 0;
    if (this.snap) {
      let s: Snapshot = { ...this.snap, events: steps ? events : [] };
      // The skill slots name the buttons of the device in the player's hands (a phone shows none, a pad its glyphs), and a hint says "Press A", not "Press interact".
      if (s.hud?.slots) s = { ...s, hud: { ...s.hud, slots: slotLegends(s.hud.slots, this.input) } };
      if (s.hud?.hint) s = { ...s, hud: { ...s.hud, hint: sayButtons(s.hud.hint, this.input.device, this.input.legend('interact')) } };
      const me = this.snap.fighters.find((f: any) => f.faction === 'player') ?? this.snap.fighters[0];
      if (me) this.audio.listener = [me.x / 100, me.y / 100];
      if (!hidden) this.r.render(s, dt);
    }
    this.next();
  };
}
export { SimInput };
