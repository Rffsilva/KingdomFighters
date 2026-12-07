// The game shell: boots data, owns the renderer, input, audio, loading bar and the menu stack, and runs one Mode at a fixed 60 ticks a second.
// A Mode is a mode runner's view-facing half: it steps the sim with the player's SimInput and builds the Snapshot; the shell never reads sim
// state itself. Keep this interface stable: courtyard, dungeons, open world, Survivor and Battles plug in the same way.
import { goBack } from "./back";
import { MenuStack, type Screen } from "../ui/stack";
import { h } from "../ui/dom";
import "../ui/theme.css";
import type { SimInput } from "../sim/sim_input";
import { GameAudio } from "./audio";
import { SettingsStore, autoMask } from "../ui/views/settings";
import { combatOptions } from "./sim_input";
import { settings } from "../ui/screens/settings";
import { bootData, registerServiceWorker } from "./boot";
import type { ClientInput, Snapshot } from "./contract";
import { Input, mountTouchControls } from "./input";
import { LoadingBar, loadWithBar } from "./loading";
import { Renderer } from "./renderer";
import { toSimInput } from "./sim_input";

export interface Mode {
  title: string;
  /** Music track name under audio/music/ (optional). */
  music?: string;
  /** Start again from the beginning (also the Reset key). */
  restart(): void;
  /** One sim tick with the local player's input. */
  step(input: SimInput): void;
  /** The newest tick as a Snapshot (events of that tick). */
  snapshot(): Snapshot;
  /** The raw client input of this frame (Interact, Map, Order and the rest the SimInput does not carry), read before the frame's steps. */
  onInput?(input: ClientInput): void;
  /** Whether the player holds a shield (the Unique button then blocks). */
  playerShield(): boolean;
  /** Player position in px, for sound panning. */
  listener(): [number, number];
  /** Frame by frame practice: advance only on the Step key. */
  frameByFrame?(): boolean;
  /** Extra pause-menu entries, e.g. the Training Room's options. */
  pauseEntries?(stack: MenuStack): { label: string; screen: () => Screen }[];
  /** Called after the pause menu closes (options may have changed). */
  onResume?(): void;
  /** Leaves the mode (back to the landing page). */
  leave?(): void;
}

export class Shell {
  readonly renderer: Renderer;
  readonly input = new Input();
  readonly audio = new GameAudio();
  readonly bar = new LoadingBar();
  readonly menu = new MenuStack();
  /** The player's settings (saved in the browser); applied at boot and on every change. */
  readonly settings = new SettingsStore();
  private mode: Mode | null = null;
  private paused = false;
  private cooldown = 0;
  private lastSnap: Snapshot | null = null;

  constructor(opts: { renderer?: "webgl" | "webgpu"; viewHeight?: number } = {}) {
    this.renderer = new Renderer({ preference: opts.renderer ?? "webgl", viewHeight: opts.viewHeight ?? 560 });
    this.menu.onEmpty = () => this.resume();
    this.settings.onChange = () => this.applySettings();
    this.applySettings();
  }

  /** Volumes to the audio buses, shake, hints and big text to the renderer and menus, fullscreen to the page. */
  applySettings(): void {
    const v = this.settings.values;
    this.audio.setVolumes({ music: v.music, sfx: v.effects, ambience: v.effects });
    combatOptions.mask = autoMask(v);
    this.renderer.shakeOn = v.shake;
    this.renderer.hintsOn = v.hints;
    this.renderer.bigText = v.bigText;
    document.documentElement.classList.toggle("bigtext", v.bigText);
    const full = !!document.fullscreenElement;
    if (v.fullscreen !== full) void (v.fullscreen ? document.documentElement.requestFullscreen?.() : document.exitFullscreen?.())?.catch?.(() => {});
  }

  async boot(): Promise<void> {
    await bootData();
    await this.renderer.init();
    registerServiceWorker();
    mountTouchControls(this.input);
    this.mountMenuButton();
    void this.audio.loadBank();
    const unlock = () => this.audio.unlock();
    window.addEventListener("keydown", unlock, { once: true });
    window.addEventListener("pointerdown", unlock, { once: true });
    this.renderer.onEvent = (e) => {
      if (e.type === "sound") this.audio.play(e.name, e.x !== undefined ? [e.x, e.y ?? 0] : undefined);
      else if (e.type === "cue") { this.audio.playCue(e); if (e.sound.startsWith("hit_") || e.sound.startsWith("swing_")) this.audio.setFighting(true); }
    };
  }

  /** The always-present menu button for touch (and the mouse): the pause menu. */
  private mountMenuButton(): void {
    const b = h("button", { "aria-label": "Menu", onclick: () => this.pause(), style: {
      position: "fixed", top: "calc(10px + env(safe-area-inset-top))", right: "calc(10px + env(safe-area-inset-right))", width: "44px", height: "44px", zIndex: "6",
      borderRadius: "50%", border: "2px solid #8c6a2c", background: "#1a1418cc", color: "#ecdfc4", font: "20px Cinzel, serif", cursor: "pointer" } }, "☰");
    document.body.append(b);
  }

  private playing = "";

  async start(mode: Mode): Promise<void> {
    this.mode = mode;
    // Bots and checks find the running mode here (tools/playtest).
    (window as any).__shell = this; (window as any).__mode = mode;
    mode.restart();
    await this.prepare();
    this.playing = mode.music ?? "";
    if (mode.music) void this.audio.playMusic(mode.music).catch(() => {});
    let last = performance.now(), acc = 0, held = false;
    const frame = (now: number) => {
      const dt = Math.min(0.1, (now - last) / 1000);
      last = now;
      // A mode may change its tune on the way (the courtyard, then a dungeon's own).
      if (mode.music && mode.music !== this.playing) { this.playing = mode.music; void this.audio.playMusic(mode.music).catch(() => {}); }
      const inp = this.input.poll();
      this.cooldown = Math.max(0, this.cooldown - 1);
      this.audio.tickFight();
      if (!this.paused && this.cooldown === 0 && inp.pressed.menu) this.pause();
      if (!this.paused) {
        mode.onInput?.(inp);
        if (inp.pressed.reset) { mode.restart(); void this.prepare(); acc = 0; }
        const events: Snapshot["events"] = [];
        const step = () => {
          mode.step(toSimInput(inp, mode.playerShield()));
          const s = mode.snapshot();
          events.push(...s.events);
          this.lastSnap = s;
        };
        if (mode.frameByFrame?.()) { if (inp.pressed.step_frame) step(); acc = 0; }
        else {
          acc += dt;
          let n = 0;
          while (acc >= 1 / 60 && n < 4) { acc -= 1 / 60; n++; step(); }
          if (n === 4) acc = 0;
          held = n > 0;
        }
        if (this.lastSnap) this.lastSnap = { ...this.lastSnap, events: held || mode.frameByFrame?.() ? events : [] };
      }
      if (this.lastSnap) {
        const s = this.lastSnap;
        this.audio.listener = mode.listener();
        this.renderer.render(s, this.paused ? 0 : dt);
        (window as any).__kf = { ready: true, tick: s.tick, fps: 1 / Math.max(dt, 1e-3), stats: this.renderer.stats, paused: this.paused };
      }
      requestAnimationFrame(frame);
    };
    requestAnimationFrame(frame);
  }

  /** Loads the packs the current scene shows (called after a restart, which may bring new fighters). */
  async prepare(): Promise<void> {
    if (!this.mode) return;
    const s = this.mode.snapshot();
    this.lastSnap = s;
    await loadWithBar(this.renderer.assets, Renderer.textureNames(s), this.bar);
  }

  pause(): void {
    if (this.paused || !this.mode) return;
    this.paused = true;
    this.input.enabled = false;
    const mode = this.mode;
    const btn = (label: string, on: () => void) => h("button.btn", { "data-f": true, onclick: on }, label);
    const entries = mode.pauseEntries?.(this.menu) ?? [];
    const screen: Screen = {
      title: mode.title,
      el: h("div.landing", null,
        btn("Resume", () => this.menu.closeAll()),
        ...entries.map((e) => btn(e.label, () => this.menu.push(e.screen()))),
        btn("Settings", () => this.menu.push(settings(this.settings))),
        btn("Restart", () => { this.menu.closeAll(); mode.restart(); void this.prepare(); }),
        btn("Leave", () => { this.menu.closeAll(); if (mode.leave) mode.leave(); else goBack(); })),
      hints: [{ key: "A", label: "Choose" }, { key: "B", label: "Resume" }],
    };
    this.menu.push(screen);
  }

  private resume(): void {
    if (!this.paused) return;
    this.paused = false;
    this.input.enabled = true;
    this.cooldown = 20; // the key that closed the menu must not open it again
    this.mode?.onResume?.();
    void this.prepare();
  }
}
