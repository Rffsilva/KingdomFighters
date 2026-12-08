// A small frame-time readout for lag hunting (scripts/game/perf_readout.gd): F3 shows or hides it, a line of the frames a second and how long the scene's
// tick took (average and worst of the last second in ms; a tick has 16.7 ms at 60 a second), and how many ticks went over budget.
export const WINDOW_TICKS = 60;
export const BUDGET_MS = 16.667;

export class PerfReadout {
  private sum = 0; private worst = 0; private count = 0; private slow = 0;
  private el: HTMLElement | null = null;
  private lastFrame = 0; private fps = 0;
  visible = false;
  /** The line for the window just ended, "" until one is complete. */
  text = "";

  constructor() {
    if (typeof window !== "undefined") window.addEventListener("keydown", (e) => { if (e.code === "F3" && !e.repeat) { e.preventDefault(); this.toggle(); } });
  }
  toggle(): void { this.visible = !this.visible; if (this.el) this.el.style.display = this.visible ? "block" : "none"; if (this.visible) this.show(); }
  /** The time one tick took, in ms; called once per tick. */
  record(ms: number): void {
    this.sum += ms; this.worst = Math.max(this.worst, ms); this.count++;
    if (ms > BUDGET_MS) this.slow++;
    if (this.count >= WINDOW_TICKS) {
      this.text = perfLine(this.fps, this.sum, this.worst, this.slow, this.count);
      this.sum = 0; this.worst = 0; this.count = 0; this.slow = 0;
      this.show();
    }
  }
  /** Called once per drawn frame with its timestamp (ms): the frames a second, smoothed. */
  frame(now: number): void {
    if (this.lastFrame) { const f = 1000 / Math.max(1, now - this.lastFrame); this.fps = this.fps ? this.fps * 0.95 + f * 0.05 : f; }
    this.lastFrame = now;
  }
  private show(): void {
    if (typeof document === "undefined" || !this.visible) return;
    if (!this.el) {
      this.el = document.createElement("div");
      this.el.dataset.perf = "1";
      this.el.style.cssText = "position:fixed;left:8px;top:120px;z-index:40;pointer-events:none;font:14px monospace;color:#ecdfc4;text-shadow:0 1px 2px #000;white-space:pre";
      document.body.appendChild(this.el);
    }
    this.el.style.display = "block";
    this.el.textContent = this.text || "measuring...";
  }
}
/** "60 fps  tick avg 1.2 ms  worst 4.0 ms  over budget 0/60". */
export const perfLine = (fps: number, sum: number, worst: number, slow: number, count: number): string =>
  `${Math.round(fps)} fps  tick avg ${(sum / count).toFixed(1)} ms  worst ${worst.toFixed(1)} ms  over budget ${slow}/${count}`;
