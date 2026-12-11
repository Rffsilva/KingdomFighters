// The run-level card picker (Survivor): three cards over the dimmed game, left / right (or the pad's d-pad and stick) to choose, Interact or a click to take.
// DOM over the canvas; the mode holds the fight still while it is up. Cards are the plain dictionaries SurvivorCards.draw gives.
import { firstPad } from "../client/pads";
import { isCoarse } from "../client/touch_layout";
import { cardArt } from "../ui/card_icons";
const KIND: Record<string, string> = { empower: "Empower", upgrade: "Skill upgrade", stat: "Training", magnet: "Boon", heal: "Boon", boon: "Boon", evolve: "Evolution" };
const STAT_COLOR = ["#e08a5a", "#6ab0ff", "#7ed07a", "#f2d060"];

export class CardOverlay {
  private root: HTMLDivElement | null = null;
  private cards: any[] = [];
  private index = 0;
  private lockedUntil = 0;
  private onPick: ((i: number) => void) | null = null;
  /** The pause menu is over the cards: its keys and the pad's A belong to it, not to a card. */
  private menuOver = (): boolean => typeof document !== "undefined" && !!document.querySelector(".kf-menu:not([hidden])");
  private keys = (e: KeyboardEvent) => {
    if (!this.root || this.menuOver()) return;
    if (e.code === "ArrowLeft" || e.code === "KeyA") this.move(-1);
    else if (e.code === "ArrowRight" || e.code === "KeyD") this.move(1);
    else if (e.code === "Enter" || e.code === "KeyP" || e.code === "Space") { if (!e.repeat) this.pick(); }
    else return;
    e.preventDefault(); e.stopPropagation();
  };
  private padHeld = [false, false, false];

  get open(): boolean { return this.root !== null; }

  show(cards: any[], title: string, onPick: (i: number) => void): void {
    this.hide();
    // No page (the headless tests): the first card is taken.
    if (typeof document === "undefined") { onPick(0); return; }
    this.cards = cards; this.index = 0; this.onPick = onPick; this.lockedUntil = performance.now() + 350;
    const root = document.createElement("div");
    root.style.cssText = "position:fixed;inset:0;z-index:20;background:#0d0b10d0;display:flex;flex-direction:column;align-items:center;justify-content:safe center;gap:18px;overflow-y:auto;box-sizing:border-box;padding:12px 0;font-family:Cinzel,serif;color:#ecdfc4";
    const h = document.createElement("div"); h.textContent = title; h.style.cssText = "font-size:30px;color:#f6e3a8;letter-spacing:.05em"; root.append(h);
    const row = document.createElement("div"); row.style.cssText = "display:flex;gap:16px;flex-wrap:wrap;justify-content:center;padding:0 12px"; root.append(row);
    cards.forEach((c, i) => {
      const el = document.createElement("button");
      el.dataset.card = String(i);
      el.style.cssText = "width:min(250px, max(150px, calc((100vw - 64px) / 3)));min-height:min(210px, 52vh);box-sizing:border-box;padding:14px;border-radius:8px;background:#1a1418;color:inherit;font:inherit;text-align:center;cursor:pointer;border:2px solid #463e52";
      const stat = c.get("kind") === "stat" ? STAT_COLOR[c.get("stat") ?? 0] : "#f6e3a8";
      el.innerHTML = `<div style="font-size:20px;color:${stat};margin-bottom:4px">${esc(String(c.get("title")))}</div><div style="opacity:.65;font-size:13px;margin-bottom:14px">${KIND[String(c.get("kind"))] ?? ""}</div><div style="font:15px Inter,system-ui,sans-serif">${esc(String(c.get("text")))}</div>`;
      const art = cardArt(c);
      if (art) el.prepend(art);
      el.onclick = () => { this.index = i; this.pick(); };
      el.onpointerenter = () => { this.index = i; this.paint(); };
      row.append(el);
    });
    const hint = document.createElement("div"); hint.textContent = isCoarse() ? "Tap a card to take it" : "Left / right to choose, then Interact"; hint.style.cssText = "opacity:.6;font:14px Inter,system-ui,sans-serif"; root.append(hint);
    document.body.append(root); this.root = root;
    window.addEventListener("keydown", this.keys, true);
    this.padHeld = this.padState();
    this.paint();
  }

  hide(): void { this.root?.remove(); this.root = null; if (typeof window !== "undefined") window.removeEventListener("keydown", this.keys, true); }

  /** Polls the first gamepad (d-pad, left stick, A) while the cards are up; call once a frame. */
  pollPad(): void {
    if (!this.root || this.menuOver()) return;
    const state = this.padState();
    if (state[0] && !this.padHeld[0]) this.move(-1);
    if (state[1] && !this.padHeld[1]) this.move(1);
    if (state[2] && !this.padHeld[2]) this.pick();
    this.padHeld = state;
  }

  /** Left, right and A on the pad now. Held when the cards open (the stick that was running the fighter), they count only after a release. */
  private padState(): boolean[] {
    const pad = firstPad();
    if (!pad) return [false, false, false];
    const x = pad.axes[0] ?? 0;
    return [!!pad.buttons[14]?.pressed || x < -0.6, !!pad.buttons[15]?.pressed || x > 0.6, !!pad.buttons[0]?.pressed];
  }
  private move(d: number): void { this.index = (this.index + d + this.cards.length) % this.cards.length; this.paint(); }
  private pick(): void { if (performance.now() < this.lockedUntil) return; const f = this.onPick; const i = this.index; this.hide(); f?.(i); }
  private paint(): void {
    this.root?.querySelectorAll<HTMLElement>("[data-card]").forEach((el) => {
      const on = Number(el.dataset.card) === this.index;
      el.style.borderColor = on ? "#e8b84a" : "#463e52"; el.style.background = on ? "#2a2230" : "#1a1418"; el.style.opacity = on ? "1" : "0.8";
    });
  }
}
const esc = (t: string) => t.replace(/[&<>]/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;" } as any)[c]);
