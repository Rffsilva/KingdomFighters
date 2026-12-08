// The Open World's minimap (top right) and full map (N): the land's open cells, what the party has seen, the gate and the player. DOM canvas over the game.
import type { MinimapData } from "./world_paint";

const SEEN_PX = 1700;

export class Minimap {
  private el: HTMLCanvasElement | null = null;
  private data: MinimapData | null = null;
  private seen = new Set<string>();
  private cells = new Set<string>();
  private all = false;
  private big = false;
  private px = 0;
  private py = 0;

  private canvas(): HTMLCanvasElement | null {
    if (typeof document === "undefined") return null;
    if (!this.el) {
      const c = document.createElement("canvas");
      c.style.cssText = "position:fixed;right:64px;top:calc(10px + env(safe-area-inset-top));z-index:5;border:2px solid #8c6a2c;background:#120f16cc;pointer-events:none;border-radius:4px";
      document.body.append(c);
      this.el = c;
      this.resize();
      // A turned phone or a resized window: the big map and the small one follow the new screen.
      window.addEventListener("resize", () => { this.resize(); this.draw(); });
    }
    return this.el;
  }

  private resize(): void {
    if (!this.el) return;
    const small = typeof matchMedia !== "undefined" && matchMedia("(pointer: coarse)").matches ? 84 : 150; // on a phone it stays clear of the thumb buttons (the Super button sits just under it)
    const s = this.big ? Math.min(460, Math.min(innerWidth, innerHeight) - 40) : small;
    this.el.width = this.el.height = s;
    this.el.style.width = this.el.style.height = s + "px";
    this.el.style.right = this.big ? `calc(50% - ${s / 2}px)` : "64px";
    this.el.style.top = this.big ? `calc(50% - ${s / 2}px)` : "calc(10px + env(safe-area-inset-top))";
  }

  setMap(d: MinimapData): void { this.data = d; this.seen.clear(); this.cells.clear(); this.all = false; this.update(0, 0); }
  setOpen(on: boolean): void { this.big = on; this.resize(); this.draw(); }
  revealAll(): void { this.all = true; }

  update(px: number, py: number): void {
    this.px = px; this.py = py;
    const d = this.data;
    if (!d) return;
    const cx = Math.floor((px + d.half) / d.cell), cy = Math.floor((py + d.half) / d.cell);
    for (const [dx, dy] of [[0, 0], [1, 0], [-1, 0], [0, 1], [0, -1]]) this.cells.add(`${cx + dx},${cy + dy}`);
    d.places.forEach((p, i) => { if (this.all || Math.hypot(p.x - px, p.y - py) <= SEEN_PX) this.seen.add(String(i)); });
    this.draw();
  }

  private draw(): void {
    const c = this.canvas(), d = this.data;
    if (!c || !d) return;
    const g = c.getContext("2d")!, S = c.width, k = S / (d.half * 2);
    g.clearRect(0, 0, S, S);
    g.fillStyle = "#1c1a14"; g.fillRect(0, 0, S, S);
    // A god's arena has no cell list: all of it is open ground.
    if (d.open.length === 0) { g.fillStyle = "#4a5a3a"; g.fillRect(3, 3, S - 6, S - 6); }
    for (const [x, y] of d.open) {
      if (!this.all && !this.cells.has(`${x},${y}`)) continue;
      g.fillStyle = "#4a5a3a";
      g.fillRect(x * d.cell * k, y * d.cell * k, d.cell * k + 1, d.cell * k + 1);
    }
    const col: Record<string, string> = { camp: "#d8b04a", hard: "#e05a40", boss: "#c040d0", mast: "#9fd0ff", crypt: "#bbbbbb", hoard: "#ffffff", brazier: "#ff9a26" };
    d.places.forEach((p, i) => {
      if (!this.seen.has(String(i))) return;
      g.fillStyle = col[p.kind] ?? "#fff";
      const r = p.kind === "boss" ? 4 : 3;
      g.fillRect((p.x + d.half) * k - r, (p.y + d.half) * k - r, r * 2, r * 2);
    });
    g.fillStyle = "#6fd070"; g.fillRect((d.gate[0] + d.half) * k - 3, (d.gate[1] + d.half) * k - 3, 6, 6);
    g.fillStyle = "#ffffff"; g.beginPath(); g.arc((this.px + d.half) * k, (this.py + d.half) * k, 3.5, 0, Math.PI * 2); g.fill();
  }
}
