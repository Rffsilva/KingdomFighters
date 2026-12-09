// The game shell: boots data, owns the renderer, input, audio, loading bar and the menu stack, and runs one Mode at a fixed 60 ticks a second.
// A Mode is a mode runner's view-facing half: it steps the sim with the player's SimInput and builds the Snapshot; the shell never reads sim
// state itself. Keep this interface stable: courtyard, dungeons, open world, Survivor and Battles plug in the same way.
import { glossaryScreen } from "../ui/screens/glossary";
import { interpolate } from "./interp";
import { goBack } from "./back";
import { MenuStack, type Screen } from "../ui/stack";
import { h } from "../ui/dom";
import "../ui/theme.css";
import type { SimInput } from "../sim/sim_input";
import { pageAudio, wakeOnPress } from "./audio";
import { volumesOf } from "./sfx";
import { spaceForBed } from "./sound_space";
import { SettingsStore, autoMask } from "../ui/views/settings";
import { combatOptions } from "./sim_input";
import { settings } from "../ui/screens/settings";
import { bootData, registerServiceWorker } from "./boot";
import type { ClientInput, Snapshot } from "./contract";
import { Input, mountTouchControls, sayButtons } from "./input";
import { LoadingBar, loadWithBar } from "./loading";
import { PerfReadout } from "./perf_readout";
import { Renderer } from "./renderer";
import { toSimInput } from "./sim_input";

export interface Mode {
  title: string;
  /** Music track name under audio/music/ (optional). */
  music?: string;
  /** The ambience bed of the place (audio/ambience/<name>.ogg; "" none), polled every frame like `music`. */
  ambience?: string;
  /** The space sounds are heard in (data/audio/spaces.json; "" dry); unset: the one of the ambience bed. */
  space?: string;
  /** Start again from the beginning (the pause menu's Restart; the Reset key only where `resetKey` is set). */
  restart(): void;
  /** The Reset key (Backspace) restarts at once: only for practice modes, where nothing is lost by a slip of the finger. */
  resetKey?: boolean;
  /** The pause menu's name for Restart ("Try the floor again"); null hides it where there is nothing to start again (the courtyard). */
  restartLabel?(): string | null;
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
  pauseEntries?(stack: MenuStack): { label: string; screen: () => Screen; /** an entry that acts at once instead of opening a page (Characters) */ go?: () => void }[];
  /** Called after the pause menu closes (options may have changed). */
  onResume?(): void;
  /** Leaves the mode (back to the landing page). */
  leave?(): void;
}

const SLOT_ACTION = { combo: "normal", unique: "unique", s1: "special_1", s2: "special_2", s3: "special_3", super: "super", dodge: "dodge", interact: "interact" } as const;
/** The HUD's slots with the key legend of the device in use. */
export function slotLegends<T extends Record<string, { key: string } | undefined>>(slots: T, input: Input): T {
  const out: any = {};
  for (const [k, v] of Object.entries(slots)) out[k] = v && k in SLOT_ACTION ? { ...v, key: input.legend(SLOT_ACTION[k as keyof typeof SLOT_ACTION]) } : v;
  return out;
}

export class Shell {
  readonly renderer: Renderer;
  readonly input = new Input();
  readonly audio = pageAudio();
  readonly bar = new LoadingBar();
  /** F3: frames a second and the tick's time (perf_readout.ts). */
  readonly perf = new PerfReadout();
  readonly menu = new MenuStack();
  /** The player's settings (saved in the browser); applied at boot and on every change. */
  readonly settings = new SettingsStore();
  private mode: Mode | null = null;
  private paused = false;
  /** Real time (ms) before the pause key counts again after Resume: frames on a slow phone are not a clock. */
  private pauseBlockedUntil = 0;
  private lastSnap: Snapshot | null = null;
  private prevSnap: Snapshot | null = null;

  constructor(opts: { renderer?: "webgl" | "webgpu"; viewHeight?: number } = {}) {
    this.renderer = new Renderer({ preference: opts.renderer ?? "webgl", viewHeight: opts.viewHeight ?? 560 });
    this.menu.onEmpty = () => this.resume();
    this.settings.onChange = () => this.applySettings();
    this.applySettings();
  }

  /** Volumes to the audio buses, shake, hints and big text to the renderer and menus, fullscreen to the page. */
  applySettings(): void {
    const v = this.settings.values;
    this.audio.setVolumes(volumesOf(v));
    combatOptions.mask = autoMask(v);
    this.input.setBindings(v.keys);
    this.renderer.shakeOn = v.shake; this.renderer.fx.reducedEffects = v.reducedFx;
    this.renderer.hintsOn = v.hints;
    this.renderer.bigText = v.bigText;
    document.documentElement.classList.toggle("bigtext", v.bigText);
    this.applyFullscreen();
  }

  /** The page follows the Fullscreen switch. A browser only allows it on a press, so a new page (walking through a door) asks again on its first one. */
  private applyFullscreen(): void {
    const want = this.settings.values.fullscreen, full = !!document.fullscreenElement;
    if (want !== full) void (want ? document.documentElement.requestFullscreen?.() : document.exitFullscreen?.())?.catch?.(() => {});
  }

  async boot(): Promise<void> {
    try {
      await bootData();
      await this.renderer.init();
    } catch (e) {
      // A page whose data or graphics did not start says so and offers a new try, never a blank page or a stack trace; the page stops here.
      console.error(e);
      this.showBootFailure(e);
      await new Promise<never>(() => {});
    }
    registerServiceWorker();
    mountTouchControls(this.input);
    this.mountMenuButton();
    void this.audio.loadBank();
    // The first press: sound is allowed from here on, so the scene's tune starts now (it could not before), and fullscreen is taken back.
    wakeOnPress(this.audio, () => {
      if (this.playing) void this.audio.playMusic(this.playing).catch(() => {});
      if (this.bed) void this.audio.playAmbience(this.bed).catch(() => {});
    });
    // Fullscreen is taken back on the first press (a browser allows it only on one).
    const full = () => this.applyFullscreen();
    window.addEventListener("keydown", full, { once: true });
    window.addEventListener("pointerdown", full, { once: true });
    // Leaving fullscreen with Esc turns the switch off too, or the next change of any setting would take the screen again.
    // (Not when the page itself is going away: walking through a door keeps the switch, and the next page takes the screen back.)
    let leaving = false;
    window.addEventListener("pagehide", () => { leaving = true; });
    window.addEventListener("beforeunload", () => { leaving = true; });
    document.addEventListener("fullscreenchange", () => { if (!leaving && !document.fullscreenElement && this.settings.values.fullscreen) this.settings.set("fullscreen", false); });
    document.addEventListener("visibilitychange", () => this.audio.setHidden(document.hidden));
    this.renderer.onEvent = (e) => {
      if (e.type === "sound") this.audio.play(e.name, e.x !== undefined ? [e.x, e.y ?? 0] : undefined);
      else if (e.type === "cue") { this.audio.playCue(e); if (e.sound.startsWith("hit_") || e.sound.startsWith("swing_")) this.audio.setFighting(true); }
    };
  }

  /** A message and a "Try again" button over the page (the data bundle did not load, or the graphics did not start). */
  private showBootFailure(e: unknown): void {
    const status = document.getElementById("status");
    if (status) status.textContent = "";
    const raw = String((e as Error)?.message ?? e);
    const why = /too long|too old/.test(raw) ? raw : /WebGL|WebGPU|context|renderer/i.test(raw) ? "This browser could not start the graphics." : "The game could not load. Check your connection.";
    const box = h("div", { role: "alert", style: { position: "fixed", inset: "0", zIndex: "50", display: "flex", flexDirection: "column", alignItems: "center", justifyContent: "center", gap: "14px", background: "#120f16", color: "#ecdfc4", font: "18px Cinzel, Georgia, serif", textAlign: "center", padding: "20px" } },
      h("div", null, why),
      h("button.btn", { "data-f": true, onclick: () => location.reload() }, "Try again"));
    document.body.append(box);
    (box.querySelector("button") as HTMLElement | null)?.focus();
  }

  /** The always-present menu button for touch (and the mouse): the pause menu. */
  private mountMenuButton(): void {
    const b = h("button", { "aria-label": "Menu", onclick: () => this.pause(), style: {
      position: "fixed", top: "calc(10px + env(safe-area-inset-top))", right: "calc(10px + env(safe-area-inset-right))", width: "44px", height: "44px", zIndex: "6",
      borderRadius: "50%", border: "2px solid #8c6a2c", background: "#1a1418cc", color: "#ecdfc4", font: "20px Cinzel, serif", cursor: "pointer" } }, "☰");
    document.body.append(b);
  }

  private playing = "";
  private bed = "";
  /** The place's ambience bed and space follow the mode (as SoundPlayer.ambience and .space in the Godot scenes), a dropped tune stops. */
  private pollSound(mode: Mode): void {
    const bed = mode.ambience ?? "";
    if (bed !== this.bed) { this.bed = bed; if (bed) void this.audio.playAmbience(bed).catch(() => {}); else this.audio.stopAmbience(); }
    this.audio.space = mode.space ?? spaceForBed(this.bed);
    this.audio.tickTune();
  }

  async start(mode: Mode): Promise<void> {
    this.mode = mode;
    // Bots and checks find the running mode here (tools/playtest).
    (window as any).__shell = this; (window as any).__mode = mode;
    mode.restart();
    await this.prepare();
    this.playing = mode.music ?? "";
    if (mode.music) void this.audio.playMusic(mode.music).catch(() => {});
    this.pollSound(mode);
    let last = performance.now(), acc = 0, held = false;
    const frame = (now: number) => {
      const dt = Math.min(0.1, (now - last) / 1000);
      last = now;
      this.perf.frame(now);
      // A mode may change its tune on the way (the courtyard, then a dungeon's own).
      if (mode.music && mode.music !== this.playing) { this.playing = mode.music; void this.audio.playMusic(mode.music).catch(() => {}); }
      this.pollSound(mode);
      const inp = this.input.poll();
      this.audio.tickFight();
      if (!this.paused && now >= this.pauseBlockedUntil && inp.pressed.menu) this.pause();
      // A phone held upright: the card covers the game, so the run waits under it (no time passes, nothing hits the player unseen).
      // The first tick is still taken, so the page has its first picture (and is ready) when the phone is turned.
      const waits = this.input.covered && !!this.lastSnap;
      if (!this.paused && waits) acc = 0;
      if (!this.paused && !waits) {
        mode.onInput?.(inp);
        if (inp.pressed.reset && mode.resetKey) { mode.restart(); void this.prepare(); acc = 0; }
        const events: Snapshot["events"] = [];
        const step = () => {
          const t0 = performance.now();
          mode.step(toSimInput(inp, mode.playerShield()));
          const s = mode.snapshot();
          this.perf.record(performance.now() - t0);
          events.push(...s.events);
          this.prevSnap = this.lastSnap;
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
        let s = this.lastSnap;
        // Between two ticks the figures are drawn part of the way from the last tick to this one (smooth on 120 Hz screens too).
        if (!this.paused && !mode.frameByFrame?.()) s = interpolate(this.prevSnap, s, Math.min(1, acc * 60));
        // Hints name the button of the device in the player's hands.
        // Every key legend in the HUD is the one of the device in the player's hands (Input.legend is the one source).
        if (s.hud) s = { ...s, hud: { ...s.hud, slots: slotLegends(s.hud.slots, this.input) } };
        if (s.hud?.hint) s = { ...s, hud: { ...s.hud, hint: sayButtons(s.hud.hint, this.input.device, this.input.legend("interact")) } };
        // Skill slot letters follow the device in hand too (the real binding on a keyboard; LB, RB, X on a pad).
        if (s.hud?.slots) {
          const act = { combo: "normal", unique: "unique", s1: "special_1", s2: "special_2", s3: "special_3", super: "super", dodge: "dodge" } as const;
          const slots: any = { ...s.hud.slots };
          for (const k of Object.keys(act) as (keyof typeof act)[]) if (slots[k]) slots[k] = { ...slots[k], key: this.input.legend(act[k]) || slots[k].key };
          s = { ...s, hud: { ...s.hud, slots } };
        }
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
    this.prevSnap = null; // a restart, a new floor or a resume: nothing blends from the old picture
    await loadWithBar(this.renderer.assets, Renderer.textureNames(s), this.bar);
  }

  pause(): void {
    if (this.paused || !this.mode) return;
    this.paused = true;
    this.input.enabled = false;
    const mode = this.mode;
    const btn = (label: string, on: () => void) => h("button.btn", { "data-f": true, onclick: on }, label);
    const entries = mode.pauseEntries?.(this.menu) ?? [];
    const restartLabel = mode.restartLabel ? mode.restartLabel() : "Restart";
    const screen: Screen = {
      title: mode.title,
      el: h("div.landing", null,
        btn("Resume", () => this.menu.closeAll()),
        ...entries.map((e) => btn(e.label, () => (e.go ? e.go() : this.menu.push(e.screen())))),
        btn("Info", () => this.menu.push(glossaryScreen())),
        btn("Settings", () => this.menu.push(settings(this.settings, this.input))),
        ...(restartLabel === null ? [] : [btn(restartLabel, () => { this.menu.closeAll(); mode.restart(); void this.prepare(); })]),
        btn("Leave", () => { this.menu.closeAll(); if (mode.leave) mode.leave(); else goBack(); })),
      hints: [{ key: "A", label: "Choose" }, { key: "B", label: "Resume" }],
    };
    this.menu.push(screen);
  }

  private resume(): void {
    if (!this.paused) return;
    this.paused = false;
    this.input.enabled = true;
    this.pauseBlockedUntil = performance.now() + 250; // the key that closed the menu must not open it again
    this.mode?.onResume?.();
    void this.prepare();
  }
}
