// The dungeon's minimap (scripts/game/dungeon_minimap.gd): the tiles the player has been near, the player's dot and the end chest once seen.
// A small canvas over the page, top right under the menu button.
export interface MinimapData { w: number; h: number; floor: Uint8Array; player: { x: number; y: number }; chests: { x: number; y: number }[] }

const BOX = { w: 240, h: 150 };

export class Minimap {
  private c = document.createElement("canvas");
  private last = 0;
  constructor(parent: HTMLElement = document.body) {
    const phone = typeof matchMedia !== "undefined" && matchMedia("(pointer: coarse)").matches;
    // On a phone it sits left of the menu button, clear of the Use button.
    Object.assign(this.c.style, { position: "fixed", right: phone ? "64px" : "14px", top: phone ? "10px" : "64px", pointerEvents: "none", opacity: "0.9", display: "none", zIndex: "5" });
    parent.appendChild(this.c);
  }
  /** Draws `m` (null hides the map); at most 10 times a second. */
  update(m: MinimapData | null, now = performance.now()): void {
    if (!m) { this.c.style.display = "none"; return; }
    if (now - this.last < 100) return;
    this.last = now;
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
}
