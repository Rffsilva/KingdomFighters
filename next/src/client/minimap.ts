// The dungeon's minimap (scripts/game/dungeon_minimap.gd): the tiles the player has been near, the player's dot and the end chest once seen.
// A small canvas over the page, top right under the menu button.
import { YARD_BOX, toYardMap, yardScale, type YardMapData } from "../modes/courtyard_minimap";
export interface MinimapData { w: number; h: number; floor: Uint8Array; player: { x: number; y: number }; chests: { x: number; y: number }[]; /** The place and its second line, written over the map. */ title?: string; sub?: string }

const BOX = { w: 240, h: 150 };

export class Minimap {
  private c = document.createElement("canvas");
  private last = 0;
  constructor(parent: HTMLElement = document.body) {
    const phone = typeof matchMedia !== "undefined" && matchMedia("(pointer: coarse)").matches;
    // On a phone it sits left of the menu button, clear of the Use button.
    Object.assign(this.c.style, { position: "fixed", right: phone ? "64px" : "14px", top: phone ? "10px" : "64px", pointerEvents: "none", opacity: "0.9", display: "none", zIndex: "5" });
    parent.appendChild(this.c);
    // The place's name sits over the map (the old game's "Crypt  Floor 2 / Monsters level 10"); a phone has no room for it beside the buttons.
    Object.assign(this.name.style, { position: "fixed", right: "70px", top: "14px", pointerEvents: "none", display: "none", zIndex: "5", textAlign: "right", background: "rgba(18,15,22,.72)", padding: "5px 10px", borderRadius: "6px", font: '600 16px "Noto Sans","Segoe UI",system-ui,sans-serif', color: "#e8b84a" });
    this.name.dataset.place = "";
    if (!phone) parent.appendChild(this.name);
  }
  private name = document.createElement("div");
  private nameKey = "";
  private place(title = "", sub = ""): void {
    const key = title + "|" + sub;
    if (key === this.nameKey) return;
    this.nameKey = key;
    this.name.style.display = title ? "block" : "none";
    this.name.replaceChildren(title, ...(sub ? [Object.assign(document.createElement("div"), { textContent: sub, style: "font-weight:400;font-size:13px;color:#ecdfc4" })] : []));
  }
  /** Draws `m` (null hides the map); at most 10 times a second. */
  update(m: MinimapData | YardMapData | null, now = performance.now()): void {
    if (!m) { this.c.style.display = "none"; this.place(); return; }
    this.place("kind" in m ? "" : m.title, "kind" in m ? "" : m.sub);
    if (now - this.last < 100) return;
    this.last = now;
    if ("kind" in m) return this.yard(m);
    const k = Math.min(BOX.w / m.w, BOX.h / m.h);
    const W = Math.ceil(m.w * k) + 8, H = Math.ceil(m.h * k) + 8;
    if (this.c.width !== W || this.c.height !== H) { this.c.width = W; this.c.height = H; }
    this.c.style.display = "block";
    // On a phone the map shrinks so it stays clear of the thumb buttons.
    const s = typeof matchMedia !== "undefined" && matchMedia("(pointer: coarse)").matches ? 0.5 : 1;
    this.c.style.width = `${W * s}px`; this.c.style.height = `${H * s}px`;
    const g = this.c.getContext("2d")!;
    g.clearRect(0, 0, W, H);
    g.fillStyle = "rgba(14,10,12,0.75)"; g.fillRect(0, 0, W, H);
    g.fillStyle = "rgba(226,214,190,0.8)";
    for (let y = 0; y < m.h; y++) for (let x = 0; x < m.w; x++) if (m.floor[y * m.w + x]) g.fillRect(4 + x * k, 4 + y * k, Math.ceil(k), Math.ceil(k));
    g.fillStyle = "#d9a441";
    for (const c of m.chests) g.fillRect(4 + c.x * k - 1, 4 + c.y * k - 1, k + 2, k + 2);
    const r = Math.max(k, 2.5);
    g.fillStyle = "#f3e6b0"; g.beginPath(); g.arc(4 + (m.player.x + 0.5) * k, 4 + (m.player.y + 0.5) * k, r, 0, Math.PI * 2); g.fill();
  }

  /** The courtyard (courtyard_minimap.gd): walls, doors and stations as gold squares, the player's dot and the friends'. */
  private yard(m: YardMapData): void {
    const k = yardScale(m.bounds), W = Math.ceil(m.bounds.w * k) + 8, H = Math.ceil(m.bounds.h * k) + 8;
    if (this.c.width !== W || this.c.height !== H) { this.c.width = W; this.c.height = H; }
    this.c.style.display = "block";
    const s = typeof matchMedia !== "undefined" && matchMedia("(pointer: coarse)").matches ? 0.5 : 1;
    this.c.style.width = `${W * s}px`; this.c.style.height = `${H * s}px`;
    const g = this.c.getContext("2d")!;
    g.clearRect(0, 0, W, H);
    g.fillStyle = "rgba(26,20,24,0.75)"; g.fillRect(0, 0, W, H);
    g.fillStyle = "rgba(34,29,39,0.9)"; g.fillRect(4, 4, W - 8, H - 8);
    g.fillStyle = "rgba(236,223,196,0.45)";
    for (const w of m.walls) { const p = toYardMap(m.bounds, w); g.fillRect(4 + p.x, 4 + p.y, Math.max(1, w.w * k), Math.max(1, w.h * k)); }
    g.fillStyle = "#e8b84a";
    for (const sp of m.spots) { const p = toYardMap(m.bounds, sp); g.fillRect(4 + p.x - 1.5, 4 + p.y - 1.5, 3, 3); }
    for (const o of m.others) { const p = toYardMap(m.bounds, o); g.fillStyle = "#1a1418"; g.beginPath(); g.arc(4 + p.x, 4 + p.y, 3.5, 0, Math.PI * 2); g.fill(); g.fillStyle = o.color; g.beginPath(); g.arc(4 + p.x, 4 + p.y, 2.5, 0, Math.PI * 2); g.fill(); }
    const me = toYardMap(m.bounds, m.player);
    g.fillStyle = "#f6e3a8"; g.beginPath(); g.arc(4 + me.x, 4 + me.y, 5, 0, Math.PI * 2); g.fill();
    g.fillStyle = "#e8b84a"; g.beginPath(); g.arc(4 + me.x, 4 + me.y, 3.5, 0, Math.PI * 2); g.fill();
    void YARD_BOX;
  }
}
