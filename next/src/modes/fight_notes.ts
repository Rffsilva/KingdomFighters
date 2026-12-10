// What the old game lays over the fight's HUD besides the bars (arena_view.gd `TipTracker.draw`, `_draw_legend`): the one line tip on a dark
// plate at the bottom middle (fading out) and, in the first runs, the legend of every button of the kit by name at the bottom right. DOM
// notes over the canvas; nothing without a document. A phone's buttons are their own legend, so only a keyboard or a pad shows it.
import { LEGEND_ROWS, type TipTracker } from "./tip_tracker";

export class FightNotes {
  private tip: HTMLElement | null = null;
  private legend: HTMLElement | null = null;
  private lastText = "";
  private tipTouch: boolean | null = null;
  private make(css: string): HTMLElement {
    const el = document.createElement("div");
    el.style.cssText = "position:fixed;pointer-events:none;z-index:5;display:none;" + css;
    document.body.appendChild(el);
    return el;
  }
  /** `name(action)` gives the button of the device in the player's hands; `touch` hides the legend. */
  update(t: TipTracker, name: (action: string) => string, touch: boolean, show = true): void {
    if (typeof document === "undefined") return;
    this.tip ??= this.make("padding:8px 16px;background:rgba(20,14,18,0.88);border:2px solid #8c6a2c;border-radius:6px;font:400 15px Inter,sans-serif;color:#ecdfc4");
    // The place follows the device in hand every tick it changes (a phone with a keyboard, a laptop with a touch screen): never left over from the other one.
    if (this.tipTouch !== touch) {
      this.tipTouch = touch;
      const st = this.tip.style;
      if (touch) { st.left = "14px"; st.top = "92px"; st.bottom = "auto"; st.maxWidth = "38vw"; st.transform = "none"; }
      else { st.left = "50%"; st.top = "auto"; st.bottom = "150px"; st.maxWidth = "70vw"; st.transform = "translateX(-50%)"; }
    }
    const on = show && !!t.text;
    this.tip.style.display = on ? "block" : "none";
    if (on) {
      if (t.text !== this.lastText) { this.lastText = t.text; this.tip.replaceChildren(Object.assign(document.createElement("b"), { textContent: "Tip  ", style: "color:#e8b84a" }), t.text); }
      this.tip.style.opacity = String(Math.max(0, Math.min(1, t.ticks / 30)));
    } else this.lastText = "";
    this.legend ??= this.make("right:16px;bottom:12px;text-align:right;font:500 13px Inter,sans-serif;line-height:1.5;color:rgba(236,223,196,0.7);text-shadow:0 1px 2px #000;white-space:pre");
    const lit = show && t.legend && !touch;
    this.legend.style.display = lit ? "block" : "none";
    if (lit) this.legend.textContent = LEGEND_ROWS.map((row) => row.map(([label, a]) => `${label}: ${name(a)}`).join("     ")).join("\n");
  }
  hide(): void { if (this.tip) this.tip.style.display = "none"; if (this.legend) this.legend.style.display = "none"; this.lastText = ""; }
}
