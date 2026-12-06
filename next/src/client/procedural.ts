// The courtyard's set dressing drawn in code, as Godot's CourtyardPainter does (shrub, broadleaf tree, lamp post): each piece is drawn once onto
// a canvas and registered as a texture, so the renderer treats it like art. Ported from scripts/game/courtyard_painter.gd (_draw_shrub, _draw_tree,
// _draw_lamp); colors from ArtStyle.
const C = { ink: "#1a1418", leaf: "#4f6a34", leafDark: "#33472a", woodDark: "#47301f", iron: "#3a3640", keepStone: "#6a6470", grace: "#e8b84a", gracePale: "#f6e3a8" };

export const noise = (k: number): number => { const v = Math.sin(k * 12.9898 + 78.233) * 43758.5453; return v - Math.floor(v); };

function facets(cx: number, cy: number, r: number, seed: number, n = 7): [number, number][] {
  const out: [number, number][] = [];
  for (let k = 0; k < n; k++) { const a = (Math.PI * 2 * k) / n + 0.3, rr = r * (0.82 + 0.3 * noise(seed * 17 + k)); out.push([cx + Math.cos(a) * rr, cy + Math.sin(a) * 0.82 * rr]); }
  return out;
}
function poly(g: CanvasRenderingContext2D, pts: [number, number][], fill: string, stroke = 1.5): void {
  g.beginPath(); pts.forEach(([x, y], i) => (i ? g.lineTo(x, y) : g.moveTo(x, y))); g.closePath();
  g.fillStyle = fill; g.fill(); if (stroke) { g.lineWidth = stroke; g.strokeStyle = C.ink; g.stroke(); }
}
function lit(g: CanvasRenderingContext2D, c: [number, number], pts: [number, number][], base: string): void {
  g.beginPath(); g.moveTo(c[0], c[1]); for (const i of [4, 5, 6]) g.lineTo(pts[i][0], pts[i][1]); g.closePath();
  g.fillStyle = base; g.globalAlpha = 1; g.fill();
}
const lighten = (hex: string, f: number): string => {
  const n = parseInt(hex.slice(1), 16), ch = (s: number) => Math.min(255, Math.round(((n >> s) & 255) * (1 - f) + 255 * f));
  return `rgb(${ch(16)},${ch(8)},${ch(0)})`;
};
function canvas(w: number, h: number): [HTMLCanvasElement, CanvasRenderingContext2D] {
  const c = document.createElement("canvas"); c.width = w * 3; c.height = h * 3; // art is drawn at 3x and shown at ART_SCALE
  const g = c.getContext("2d")!; g.scale(3, 3);
  return [c, g];
}

/** A low shrub: three clumps of faceted leaves. Foot at (0.5, 0.92) of the canvas. */
export function shrub(seed: number): HTMLCanvasElement {
  const [c, g] = canvas(64, 44), fx = 32, fy = 40;
  for (let k = 0; k < 3; k++) {
    const cx = fx + (k - 1) * 11, cy = fy - 8 - (k % 2) * 6, pts = facets(cx, cy, 13, seed + k);
    poly(g, pts, k !== 1 ? C.leafDark : C.leaf);
    lit(g, [cx, cy], pts, lighten(C.leaf, 0.1));
  }
  return c;
}

/** A broadleaf tree: a forked trunk and a crown of five faceted clumps lit from the left. Foot at (0.5, 0.95). */
export function tree(seed: number): HTMLCanvasElement {
  const H = 128, [c, g] = canvas(150, 190), px = 75, py = 180, lean = (noise(seed) - 0.5) * 12;
  const fork: [number, number] = [px + lean, py - H * 0.45];
  poly(g, [[px - 9, py], [px + 9, py], [fork[0] + 6, fork[1]], [fork[0] - 6, fork[1]]], C.woodDark, 0);
  for (const [dx, dy] of [[-22, -26], [20, -30]]) { g.beginPath(); g.moveTo(fork[0], fork[1]); g.lineTo(fork[0] + dx, fork[1] + dy); g.lineWidth = 6; g.strokeStyle = C.woodDark; g.stroke(); }
  const crown: [number, number] = [px + lean, py - H * 0.72];
  [[-30, 8, 30], [28, 6, 30], [0, -22, 36], [-6, 14, 30], [16, -6, 28]].forEach(([dx, dy, r], k) => {
    const cx = crown[0] + dx, cy = crown[1] + dy, pts = facets(cx, cy, r, seed + k);
    poly(g, pts, k < 2 ? C.leafDark : C.leaf);
    lit(g, [cx, cy], pts, lighten(C.leaf, 0.12));
  });
  return c;
}

/** A lamp post: an iron arm over a stone foot, the lantern at its end. Foot at (0.35, 0.96); the lantern glow is a light on the prop. */
export function lamp(): HTMLCanvasElement {
  const H = 86, [c, g] = canvas(48, 100), px = 16, py = 96;
  poly(g, [[px - 6, py - 6], [px + 6, py - 6], [px + 6, py], [px - 6, py]], C.keepStone);
  g.lineCap = "round"; g.strokeStyle = C.iron; g.lineWidth = 4; g.beginPath(); g.moveTo(px, py - 4); g.lineTo(px, py - H); g.stroke();
  g.lineWidth = 3; g.beginPath(); g.moveTo(px, py - H); g.lineTo(px + 10, py - H); g.stroke();
  const lx = px + 10, ly = py - H + 20;
  g.fillStyle = C.ink; g.fillRect(lx - 6, ly - 12, 12, 16);
  g.fillStyle = C.grace; g.fillRect(lx - 4, ly - 10, 8, 12);
  g.fillStyle = C.gracePale; g.fillRect(lx - 2, ly - 8, 4, 6);
  g.strokeStyle = C.iron; g.lineWidth = 1.5; g.beginPath(); g.moveTo(lx, py - H); g.lineTo(lx, ly - 12); g.stroke();
  return c;
}
