// The Tutorial as a client Mode: plays one lesson (LessonData) through the ported TutorialRunner, which builds the sim, drives the opponent
// and tells when each step's goal is met. A panel top right shows the step's text and progress; a ring marks "reach" goals; finishing a lesson
// opens a card (next lesson, the list, replay). Always played by hand: the runner sets the Combat options per step.
import * as G from "../gd/runtime";
import type { Mode, Shell } from "../client/shell";
import type { ClientInput, Snapshot } from "../client/contract";
import { lookOf } from "../client/look";
import { SnapshotBuilder } from "../view/snapshot";
import { TutorialRunner } from "../game/tutorial_runner";
import { TutorialCourse } from "../game/tutorial_course";
import { h } from "../ui/dom";
import type { Screen } from "../ui/stack";
import { SimInput } from "../sim/sim_input";

/** Ticks a stuck player waits on a step before its demo plays by itself (once per step), and the tail after a demo. */
const AUTO_DEMO_TICKS = 1200, DEMO_TAIL = 150;

const coarse = (): boolean => typeof matchMedia !== "undefined" && matchMedia("(pointer: coarse)").matches;
const NAME_OF: Record<string, string> = { interact: "Interact", normal: "Combo", unique: "Unique", dodge: "Dodge", special_1: "Special 1", special_2: "Special 2", special_3: "Special 3", super: "Super" };
const ACTION_OF: Record<string, string> = { use: "interact", interact: "interact", normal: "normal", light: "normal", medium: "normal", unique: "unique", heavy: "unique", parry: "unique", block: "unique", dodge: "dodge", dash: "dodge", sp1: "special_1", sp2: "special_2", sp3: "special_3", special_1: "special_1", special_2: "special_2", special_3: "special_3", super: "super" };

import { markLesson, readProgress } from "./progress_store";
import { backHref } from "../client/back";

export class TutorialMode implements Mode {
  title = "Tutorial";
  music = "training";
  pauseEntries?: Mode["pauseEntries"];
  leave?: () => void;
  readonly course: any;
  index: number;
  runner: any;
  /** Called when a lesson ends (the page opens the card). */
  onLessonDone: () => void = () => {};
  /** Key legend for an action on the device in use ("J", "RT"); set by the page. */
  legend: (action: string) => string = (a) => (a === "move" ? "WASD" : a);
  private builder: SnapshotBuilder;
  private panel: HTMLElement | null = null;
  private shown = "";
  private finished = false;
  private demo: any = null;
  private demoTick = 0;
  private demoAt = 0;
  private demoDoneAt = -1;
  private stepTicks = 0;
  private autoPlayed = false;
  private started = false;

  constructor(index = 0, course: any = G.res("res://data/tutorial/course.tres")) {
    this.course = course;
    this.index = Math.max(0, Math.min(course.lessons.length - 1, index));
    this.builder = new SnapshotBuilder({
      player: 0,
      look: lookOf,
      area: () => {
        const c = this.runner.sim.config;
        return { halfWidth: c.arena_half_width, halfHeight: c.arena_half_height, theme: "plain", ambient: 0.95,
          floorTiles: ["terrain/floor_slab_0", "terrain/floor_slab_1", "terrain/floor_slab_2"], floorTint: 0xa89888, walls: [] };
      },
    });
  }

  get lesson(): any { return this.course.lessons[this.index]; }
  get count(): number { return this.course.lessons.length; }

  select(i: number): void { this.index = Math.max(0, Math.min(this.count - 1, i)); this.build(); }

  restartLabel(): string { return "Restart the lesson"; }
  /** The pause menu's Restart (and the page's first start): the lesson begins again. "Show me" is its own entry and the Reset key (onInput). */
  restart(): void { this.build(); }

  /** Backspace is "Show me" when the step has a demo. */
  onInput(inp: ClientInput): void {
    if (inp.pressed.reset && this.started && !this.finished && !this.demo && this.hasDemo()) this.playDemo();
  }

  private build(): void {
    this.started = true;
    this.runner = new TutorialRunner(this.lesson);
    this.finished = false;
    this.demo = null; this.stepTicks = 0; this.autoPlayed = false;
    this.shown = "";
    if (!this.panel && typeof document !== "undefined") {
      this.panel = h("div", { style: { position: "fixed", top: coarse() ? "6px" : "10px", right: coarse() ? "80px" : "64px", width: coarse() ? "40vw" : "min(420px, 60vw)", background: "#1a1418dd", border: "1px solid #8c6a2c", borderRadius: "10px", padding: coarse() ? "6px 10px" : "10px 14px", color: "#ecdfc4", font: (coarse() ? "12px" : "15px") + " Inter,system-ui,sans-serif", zIndex: "20", pointerEvents: "none" } });
      document.body.append(this.panel);
    }
    this.refresh();
  }

  hasDemo(): boolean { const st = this.runner.step_data(); return !!st && st.demo.$size() > 0; }

  /** Show me: the step starts over and its input track drives the fighter, then the step starts again for the player. */
  playDemo(): void {
    if (!this.hasDemo()) return;
    const at = this.runner.step_index;
    this.runner = new TutorialRunner(this.lesson, at);
    this.demo = TutorialRunner.parse_track(this.lesson.steps[at].demo);
    this.demoAt = at; this.demoTick = 0; this.demoDoneAt = -1; this.shown = "";
    this.refresh();
  }

  /** "{normal}" in a lesson's text becomes the key now bound to it. */
  text(t: string): string {
    return String(t).replace(/\{(\w+)\}/g, (_m, k) => ACTION_OF[k] ? (this.legend(ACTION_OF[k]) || NAME_OF[ACTION_OF[k]]) : k === "move" ? (this.legend("move") || "the left stick") : k);
  }

  private refresh(): void {
    if (!this.panel) return;
    const r = this.runner, s = r.step_data();
    const key = `${r.step_index}:${r.progress}:${this.legend("normal")}:${this.legend("move")}:${this.demo ? 1 : 0}`;
    if (key === this.shown) return;
    this.shown = key;
    const steps = this.lesson.steps.length;
    const need = s ? r.needed() : 0;
    this.panel.replaceChildren(...[
      h("div", { style: { font: (coarse() ? "700 13px" : "700 17px") + " Cinzel,serif", color: "#f6e3a8" } }, `${this.lesson.title}  ·  step ${Math.min(r.step_index + 1, steps)} / ${steps}`),
      ...(s ? [
        this.demo ? h("p", { style: { margin: "6px 0 0", color: "#7ae08a" } }, "Watch...") : null,
        s.intro ? h("p", { style: { margin: "6px 0 0", opacity: "0.8" } }, this.text(s.intro)) : null,
        h("p", { style: { margin: "6px 0 0", color: "#f6e3a8" } }, this.text(s.instruction)),
        this.hasDemo() && !this.demo ? h("button", { style: { marginTop: "8px", pointerEvents: "auto", background: "#2a2230", color: "#ecdfc4", border: "1px solid #8c6a2c", borderRadius: "8px", padding: "6px 12px", font: "600 13px Cinzel,serif", cursor: "pointer" }, onclick: () => this.playDemo() }, "Show me") : null,
        need > 1 ? h("div", { style: { marginTop: "8px", height: "6px", background: "#0006", borderRadius: "3px" } }, h("div", { style: { height: "100%", width: `${Math.min(100, (100 * r.progress) / need)}%`, background: "#e8b84a", borderRadius: "3px" } })) : null,
      ] : [h("p", { style: { margin: "6px 0 0", color: "#f6e3a8" } }, "Lesson complete.")])].filter(Boolean) as HTMLElement[]);
  }

  step(input: SimInput): void {
    if (this.demo) {
      const t = this.demoTick++;
      if (this.runner.step(this.demo.$get(t, new SimInput())) && this.demoDoneAt < 0) this.demoDoneAt = t;
      const end = Math.min(TutorialRunner.track_length(this.demo) + DEMO_TAIL, this.demoDoneAt >= 0 ? this.demoDoneAt + DEMO_TAIL : 1e9);
      if (this.demoTick > end) { const at = this.demoAt; this.demo = null; this.runner = new TutorialRunner(this.lesson, at); this.stepTicks = 0; this.shown = ""; this.refresh(); }
      return;
    }
    if (!this.finished && ++this.stepTicks >= AUTO_DEMO_TICKS && !this.autoPlayed && this.hasDemo()) { this.autoPlayed = true; this.playDemo(); return; }
    if (this.finished) { this.runner.step(input); return; }
    const before = this.runner.step_index;
    this.runner.step(input);
    if (this.runner.step_index !== before) { this.stepTicks = 0; this.autoPlayed = false; }
    this.refresh();
    if (this.runner.is_done()) { this.finished = true; markLesson(this.index); this.onLessonDone(); }
  }

  snapshot(): Snapshot {
    const snap = this.builder.build(this.runner.sim);
    const m = this.runner.marker();
    // The marker to reach: a ring on the floor (with a light so it glows).
    if (m) snap.ground.push({ id: 9000, x: Number(m.x) * 100, y: Number(m.y) * 100, shape: "circle", size: TutorialRunner.MARKER_PX * 1.4, spread: 0, angle: 0, fill: 0.9, kind: "heal" });
    return snap;
  }
  playerShield(): boolean { return !!this.runner.sim.fighters[0].stats.weapon?.shield; }
  listener(): [number, number] { const p = this.runner.sim.fighters[0].pos; return [p.x / 100, p.y / 100]; }
  destroy(): void { this.panel?.remove(); this.panel = null; }

  /** The list of lessons by level (First fight, More moves, Advanced). */
  listScreen(shell: Shell): Screen {
    const rows: HTMLElement[] = [];
    const done = readProgress().lessons;
    [0, 1, 2].forEach((level) => {
      const idx = this.course.indices_of(level);
      if (!idx.length) return;
      rows.push(h("div", { style: { font: "700 15px Cinzel,serif", color: "#e8b84a", margin: "10px 0 4px" } }, TutorialCourse.LEVEL_NAMES[level]));
      for (const i of idx) rows.push(h("button.btn", { "data-f": true, onclick: () => { shell.menu.closeAll(); this.select(i); void shell.prepare(); } }, (done.includes(i) ? "\u2713 " : "") + this.course.lessons[i].title));
    });
    return { title: "Lessons", el: h("div.col", null, ...rows), hints: [{ key: "A", label: "Start" }, { key: "B", label: "Back" }] };
  }

  /** The card at a lesson's end. */
  doneScreen(shell: Shell): Screen {
    const last = this.index >= this.count - 1;
    const btn = (label: string, on: () => void) => h("button.btn", { "data-f": true, onclick: on }, label);
    return { title: "Lesson complete", el: h("div.landing", null,
      h("p", { style: { textAlign: "center" } }, `${this.lesson.title}: done.`),
      last ? null : btn("Next lesson", () => { shell.menu.closeAll(); this.select(this.index + 1); void shell.prepare(); }),
      btn("Replay", () => { shell.menu.closeAll(); this.select(this.index); void shell.prepare(); }),
      btn("All lessons", () => shell.menu.push(this.listScreen(shell))),
      btn("Leave", () => { location.href = backHref(); })),
    hints: [{ key: "A", label: "Choose" }], onBack: () => true };
  }
}
