import { firstPad } from "../client/pads";
import { padCursor } from "../client/pad_cursor";
import { notePad } from "../client/legend";
// Focus navigation shared by every menu: keyboard, gamepad (d-pad and left stick) and mouse hover.
// A focusable control is any element with [data-f] (buttons, tiles). Arrow keys move to the nearest
// control in that direction (spatial, like the Godot MenuNav). A confirms, B backs out one level,
// LB / RB switch tabs, Start closes everything. The pointer moving onto a control focuses it.
/** Set while the Keys page waits for a key: the menu must not take that key press for itself. */
export const keyCapture = { on: false };
export type Device = "keys" | "pad" | "touch";
type Dir = "left" | "right" | "up" | "down";
export interface NavHandlers { back(): void; close(): void; tab(d: number): void; root(): HTMLElement | null }

export class Nav {
  device: Device = "keys";
  private h: NavHandlers;
  private held: Record<string, number> = {};
  private prevBtn: boolean[] = [];
  private raf = 0;
  onDevice: (d: Device) => void = () => {};

  constructor(handlers: NavHandlers) {
    this.h = handlers;
    addEventListener("keydown", this.key, true);
    addEventListener("pointermove", this.move, true);
    addEventListener("pointerdown", this.down, true);
    this.raf = requestAnimationFrame(this.poll);
  }
  destroy() { removeEventListener("keydown", this.key, true); removeEventListener("pointermove", this.move, true); removeEventListener("pointerdown", this.down, true); cancelAnimationFrame(this.raf); }
  private down = (e: PointerEvent) => this.set(e.pointerType === "touch" ? "touch" : "keys");

  private set(d: Device) { if (d !== this.device) { this.device = d; this.onDevice(d); } }

  private key = (e: KeyboardEvent) => {
    if (keyCapture.on) return;
    // Caps Lock or Shift makes "A" of "a": the letters of the menu keys count either way.
    const key = e.key.length === 1 ? e.key.toLowerCase() : e.key;
    if (!this.h.root()) return;
    // A browser shortcut (Ctrl+D, Ctrl+S, Alt+Left...) is not the menu's, and a held Enter, Esc or tab key fires once: a held Esc must not close every level, a held Enter must not buy again.
    if (e.ctrlKey || e.metaKey || e.altKey) return;
    if (e.repeat && !["ArrowLeft", "ArrowRight", "ArrowUp", "ArrowDown", "a", "d", "w", "s"].includes(key)) { if (key === "Enter" || key === " " || key === "Tab") e.preventDefault(); return; }
    const typing = (e.target as HTMLElement)?.matches?.("input,textarea,select");
    // A one line text box keeps its letters and arrows, but up and down leave it (so a keyboard or a pad can get out of a name box).
    if (typing && (e.target as HTMLElement).matches("input") && (key === "ArrowUp" || key === "ArrowDown")) { this.set("keys"); this.go(key === "ArrowUp" ? "up" : "down"); e.preventDefault(); return; }
    if (typing && key !== "Escape") return;
    const dirs: Record<string, Dir> = { ArrowLeft: "left", ArrowRight: "right", ArrowUp: "up", ArrowDown: "down", a: "left", d: "right", w: "up", s: "down" };
    this.set("keys");
    if (dirs[key]) { this.go(dirs[key]); e.preventDefault(); }
    else if (key === "Enter" || key === " ") { (document.activeElement as HTMLElement | null)?.click(); e.preventDefault(); }
    else if (key === "Escape" || key === "Backspace") { this.h.back(); e.preventDefault(); }
    else if (key === "q" || key === "PageUp") this.h.tab(-1);
    else if (key === "e" || key === "PageDown") this.h.tab(1);
    else if (key === "Tab") { this.h.tab(e.shiftKey ? -1 : 1); e.preventDefault(); }
  };

  private move = (e: PointerEvent) => {
    if (e.pointerType === "touch") return;
    const t = (e.target as HTMLElement)?.closest?.("[data-f]") as HTMLElement | null;
    const root = this.h.root();
    if (t && root && t !== document.activeElement && root.contains(t)) t.focus({ preventScroll: true });
  };

  private poll = (t: number) => {
    this.raf = requestAnimationFrame(this.poll);
    const pad = firstPad();
    // With no menu open the buttons are still tracked: a Start that opened the pause menu must not count as a fresh press that closes it.
    // A pad button pressed while no menu is open (the Start that opens the pause menu) still tells the menu's hints a pad is in use.
    if (!this.h.root() || keyCapture.on) { if (pad) { const nb = pad.buttons.map((x) => x.pressed); if (!keyCapture.on && nb.some((x, i) => x && !this.prevBtn[i])) { notePad(pad.id); this.set("pad"); } this.prevBtn = nb; } return; }
    if (!pad) return;
    const b = pad.buttons.map((x) => x.pressed);
    const edge = (i: number) => b[i] && !this.prevBtn[i];
    if (b.some((x, i) => x && !this.prevBtn[i]) || Math.hypot(pad.axes[0] ?? 0, pad.axes[1] ?? 0) > 0.6) { notePad(pad.id); this.set("pad"); }
    if (edge(0) && !padCursor.shown) (document.activeElement as HTMLElement | null)?.click(); // while the pad cursor is shown, A is its click
    if (edge(1)) this.h.back();
    if (edge(9)) this.h.close();
    if (edge(4)) this.h.tab(-1);
    if (edge(5)) this.h.tab(1);
    const ax = pad.axes[0] ?? 0, ay = pad.axes[1] ?? 0;
    const want: Dir[] = [];
    if (b[14] || ax < -0.6) want.push("left");
    if (b[15] || ax > 0.6) want.push("right");
    if (b[12] || ay < -0.6) want.push("up");
    if (b[13] || ay > 0.6) want.push("down");
    for (const d of want) {
      const last = this.held[d] ?? 0;
      // first press at once, then repeat every 160 ms after a 320 ms hold
      if (last === 0) { this.go(d); this.held[d] = t + 320; } else if (t >= last) { this.go(d); this.held[d] = t + 160; }
    }
    for (const d of ["left", "right", "up", "down"] as Dir[]) if (!want.includes(d)) this.held[d] = 0;
    this.prevBtn = b;
  };

  /** Move focus to the nearest control in a direction inside the top window. */
  go(dir: Dir) {
    const root = this.h.root();
    if (!root) return;
    const cur = document.activeElement as HTMLElement | null;
    // The header's Close button is for the mouse and the finger: the D-pad never steps onto it (B backs, Start closes), and a press on it with the mouse leaves the D-pad
    // one step from the body: any direction from it goes to the first control of the page.
    const items = Array.from(root.querySelectorAll<HTMLElement>("[data-f]")).filter((e) => !e.hasAttribute("disabled") && e.offsetParent !== null && !e.classList.contains("closex"));
    if (!items.length) return;
    if (!cur || !items.includes(cur)) { (items.find((e) => !e.closest("header")) ?? items[0]).focus(); return; }
    // A control that takes left and right itself (a slider, [data-adjust]) is turned, on keys and on the pad alike; focus stays.
    if (cur.hasAttribute("data-adjust") && (dir === "left" || dir === "right")) { cur.dispatchEvent(new CustomEvent("kfadjust", { detail: dir === "right" ? 1 : -1 })); return; }
    const a = cur.getBoundingClientRect();
    const ac = { x: a.left + a.width / 2, y: a.top + a.height / 2 };
    const horiz = dir === "left" || dir === "right";
    let best: HTMLElement | null = null, bestScore = Infinity;
    for (const it of items) {
      if (it === cur) continue;
      const r = it.getBoundingClientRect();
      const dx = r.left + r.width / 2 - ac.x, dy = r.top + r.height / 2 - ac.y;
      const along = horiz ? (dir === "right" ? dx : -dx) : (dir === "down" ? dy : -dy);
      const across = Math.abs(horiz ? dy : dx);
      if (along <= 1 || across > along * 2.2 + (horiz ? a.height : a.width) / 2) continue;
      const score = along + across * 2.4;
      if (score < bestScore) { bestScore = score; best = it; }
    }
    if (best) { best.focus({ preventScroll: true }); best.scrollIntoView({ block: "nearest", inline: "nearest" }); }
  }
}
