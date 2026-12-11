import { firstPad } from "../client/pads";
// The results card at the end of a Survivor run or a siege: what happened and what it paid, with "Play again" and "Back to the castle". DOM over the canvas;
// nothing in the headless tests (no document).
export interface ResultButton { label: string; run: () => void }

export class ResultOverlay {
  private root: HTMLDivElement | null = null;

  /** A button of the card shown last was pressed (so the same key press must not also count as "again"). */
  answered = false;

  show(title: string, good: boolean, lines: string[], buttons: ResultButton[]): void {
    this.hide();
    this.answered = false;
    if (typeof document === "undefined") return;
    const root = document.createElement("div");
    root.style.cssText = "position:fixed;inset:0;z-index:15;pointer-events:none;display:flex;align-items:center;justify-content:center;font-family:Cinzel,serif;color:#ecdfc4";
    const card = document.createElement("div");
    card.style.cssText = "pointer-events:auto;min-width:300px;max-width:440px;padding:22px 28px;border-radius:10px;background:#140f16ee;border:2px solid " + (good ? "#c9a95a" : "#8a3a3a") + ";display:flex;flex-direction:column;gap:10px;text-align:center;box-sizing:border-box;max-height:calc(100vh - 24px);overflow-y:auto";
    const h = document.createElement("div"); h.textContent = title; h.style.cssText = "font-size:30px;letter-spacing:.05em;color:" + (good ? "#f6e3a8" : "#e08a7a"); card.append(h);
    for (const l of lines) { const d = document.createElement("div"); d.textContent = l; d.style.cssText = "font:15px Inter,system-ui,sans-serif"; card.append(d); }
    const row = document.createElement("div"); row.style.cssText = "display:flex;gap:12px;justify-content:center;margin-top:8px";
    for (const b of buttons) {
      const el = document.createElement("button"); el.textContent = b.label; el.dataset.result = b.label;
      el.style.cssText = "padding:8px 16px;border-radius:6px;background:#2a2230;color:inherit;font:inherit;cursor:pointer;border:1px solid #7a6a8a";
      el.onclick = () => { this.answered = true; b.run(); }; row.append(el);
    }
    card.append(row); root.append(card); document.body.append(root); this.root = root;
    // Keys and pad: the first button has the focus, left and right move it, Interact (or Enter) presses the one in focus.
    const els = Array.from(row.children) as HTMLElement[];
    const lit = () => els.forEach((el) => { el.style.borderColor = el === document.activeElement ? "#f6e3a8" : "#7a6a8a"; el.style.background = el === document.activeElement ? "#3a3040" : "#2a2230"; });
    const move = (d: number) => { const i = Math.max(0, els.indexOf(document.activeElement as HTMLElement)); els[(i + d + els.length) % els.length]?.focus({ preventScroll: true }); };
    this.move = move;
    for (const el of els) { el.style.outline = "none"; el.addEventListener("focus", lit); el.addEventListener("blur", lit); }
    card.addEventListener("keydown", (e) => {
      const k = e.key.length === 1 ? e.key.toLowerCase() : e.key; // Caps Lock or Shift makes "A" of "a"
      const d = ["ArrowRight", "ArrowDown", "d", "s"].includes(k) ? 1 : ["ArrowLeft", "ArrowUp", "a", "w"].includes(k) ? -1 : 0;
      if (d) { move(d); e.preventDefault(); }
    });
    els[0]?.focus({ preventScroll: true });
    const read = () => {
      const pad = firstPad();
      return pad ? (pad.buttons[15]?.pressed || (pad.axes[0] ?? 0) > 0.6 ? 1 : pad.buttons[14]?.pressed || (pad.axes[0] ?? 0) < -0.6 ? -1 : 0) : 0;
    };
    // The stick that was running the fighter when it fell is still held: it moves the focus only after a release.
    this.padHeld = read() !== 0;
    const poll = () => {
      if (this.root !== root) return;
      const d = read();
      if (d && !this.padHeld) move(d);
      this.padHeld = d !== 0;
      requestAnimationFrame(poll);
    };
    requestAnimationFrame(poll);
  }
  private padHeld = false;
  private move: (d: number) => void = () => {};

  /** Presses the button in focus (the first one when none is); false when no card is showing. What a mode calls for Interact. */
  press(): boolean {
    const root = this.root;
    if (!root) return false;
    const a = document.activeElement as HTMLElement | null;
    const el = a && root.contains(a) && a.tagName === "BUTTON" ? a : root.querySelector<HTMLElement>("button");
    el?.click();
    return true;
  }
  get shown(): boolean { return !!this.root; }

  hide(): void { this.root?.remove(); this.root = null; }
}
