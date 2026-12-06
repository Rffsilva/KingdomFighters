// The courtyard's work yards drawn in code (scripts/game/courtyard_yards.gd): sheaves on the threshing floor, logs and a chopping block, cut stone, the
// scaffold, the jetty, the merchant's stall, the armourer's bench and the forge. One canvas per yard, shown as a prop standing on the yard's rect.
// Colors are ArtStyle's. Courtyard px map to canvas px as (x, y * 0.8); the canvas is drawn at 3x and shown at ART_SCALE.
export const YARD_COLORS: Record<string, number> = { work_farm: 0x7a6a38, work_lumber: 0x3d3125, work_quarry: 0x4a4048, work_build: 0x4b3c2d, work_pond: 0x4b3c2d, work_stall: 0x4a4048, work_bench: 0x4b3c2d, work_forge: 0x4b3c2d };
const K = { ink: "#1a1418", hay: "#b89a52", wood: "#6b4a32", woodLight: "#8a6444", woodDark: "#47301f", iron: "#5a5c66", stone: "#29232e", stoneLight: "#302935", bone: "#ecdfc4", grace: "#e8b84a", gracePale: "#f6e3a8", health: "#b8323a", mana: "#4a7fd0", water: "#2b4b66" };
const MX = 14, UP = 96, YS = 0.8;

export interface YardArt { canvas: HTMLCanvasElement; anchor: [number, number] }

/** Where the yard's rect corner (left, bottom) sits on its canvas, as a fraction. */
export function yardAnchor(w: number, h: number): [number, number] {
  const W = w + 2 * MX + 20, H = UP + Math.round(h * YS) + 8;
  return [MX / W, (UP + h * YS) / H];
}

export function yardArt(id: string, w: number, h: number): YardArt {
  const W = w + 2 * MX + 20, H = UP + Math.round(h * YS) + 8;
  const c = document.createElement("canvas"); c.width = W * 3; c.height = H * 3;
  const g = c.getContext("2d")!; g.scale(3, 3);
  const at = (x: number, y: number): [number, number] => [MX + x, UP + y * YS];
  const poly = (pts: [number, number][], fill: string, line = 1.4) => { g.beginPath(); pts.forEach(([x, y], i) => (i ? g.lineTo(x, y) : g.moveTo(x, y))); g.closePath(); g.fillStyle = fill; g.fill(); if (line) { g.lineWidth = line; g.strokeStyle = K.ink; g.stroke(); } };
  const beam = (a: [number, number], b: [number, number], col: string, t: number) => { g.lineCap = "round"; g.strokeStyle = col; g.lineWidth = t; g.beginPath(); g.moveTo(...a); g.lineTo(...b); g.stroke(); };
  const disc = (p: [number, number], r: number, col: string, line = 0) => { g.beginPath(); g.arc(p[0], p[1], r, 0, Math.PI * 2); g.fillStyle = col; g.fill(); if (line) { g.lineWidth = line; g.strokeStyle = K.ink; g.stroke(); } };
  const shadow = (p: [number, number], hw: number) => { g.fillStyle = "rgba(10,8,12,0.32)"; g.beginPath(); g.ellipse(p[0] + hw * 0.5, p[1], hw, hw * 0.3, 0, 0, Math.PI * 2); g.fill(); };
  /** A box on the ground at courtyard rect (x, y, bw, bd), `up` tall: top, front and right side. */
  const block = (x: number, y: number, bw: number, bd: number, up: number, top: string, front: string) => {
    const [fx, fy] = at(x, y + bd), [bx, by] = at(x, y), d = bd * YS;
    shadow([fx, fy], bw * 0.6);
    g.fillStyle = front; g.fillRect(fx, fy - up, bw, up);
    g.fillStyle = "rgba(10,8,12,0.28)"; g.fillRect(fx + bw, by - up + 2, 0, 0);
    g.fillStyle = top; g.fillRect(bx, by - up, bw, d);
    g.lineWidth = 1.4; g.strokeStyle = K.ink; g.strokeRect(bx, by - up, bw, d + up);
  };
  const sheaf = (x: number, y: number, lean: number) => {
    const [fx, fy] = at(x, y), top: [number, number] = [fx + lean, fy - 30];
    shadow([fx, fy], 11);
    poly([[fx - 11, fy], [fx + 11, fy], [top[0] + 5, top[1]], [top[0] - 5, top[1]]], K.hay);
    const b: [number, number] = [fx + lean * 0.4, fy - 12]; beam([b[0] - 8, b[1]], [b[0] + 8, b[1]], K.woodDark, 2.5);
    for (let k = 0; k < 3; k++) beam([top[0] - 4 + k * 4, top[1]], [top[0] - 7 + k * 7, top[1] - 9], "#cdb06a", 1.5);
  };
  switch (id) {
    case "work_farm":
      for (let k = 0; k < 7; k++) sheaf(12 + (k % 4) * ((w - 24) / 3) + (k >= 4 ? 20 : 0), k < 4 ? 14 : 40, ((k % 3) - 1) * 3);
      { const f = at(w - 10, h - 6); beam(f, [f[0] - 8, f[1] - 40], K.woodDark, 3.5); beam([f[0] - 8, f[1] - 40], [f[0] - 26, f[1] - 36], K.wood, 3); }
      break;
    case "work_lumber": {
      for (let k = 0; k < 6; k++) { const row = Math.floor(k / 3), col = k % 3, f = at(10 + col * 17 + row * 8, 14), c: [number, number] = [f[0], f[1] - 10 - row * 13];
        beam(c, [c[0] + 34, c[1] - 4], K.woodDark, 12); disc(c, 6.5, K.woodLight, 1.2); disc(c, 3, K.wood); }
      block(w - 42, h - 36, 22, 18, 20, K.woodLight, K.wood);
      const t = at(w - 31, h - 27); beam([t[0], t[1] - 18], [t[0] + 16, t[1] - 46], K.woodDark, 3.5); poly([[t[0] + 10, t[1] - 40], [t[0] + 24, t[1] - 46], [t[0] + 20, t[1] - 32]], K.iron, 1.2);
      break; }
    case "work_quarry": {
      [[8, 6, 34, 22], [52, 10, 30, 20], [20, 38, 28, 20], [62, 40, 34, 22]].forEach(([x, y, bw, bd], k) => block(x, y, bw, bd, 22 - (k % 2) * 6, K.stoneLight, K.stone));
      const f = at(w - 8, h - 4); beam(f, [f[0] - 4, f[1] - 32], K.woodDark, 3.5); beam([f[0] - 16, f[1] - 36], [f[0] + 10, f[1] - 34], K.iron, 3.5);
      for (let k = 0; k < 5; k++) disc(at(56 + k * 6, h - 6 - (k % 2) * 4), 3.5, k % 3 === 0 ? "#3a3340" : "#463e52");
      break; }
    case "work_build": {
      block(14, 14, w - 28, 22, 36, K.stoneLight, K.stone);
      for (const x of [6, w - 6]) for (const y of [8, h - 8]) { const f = at(x, y); beam(f, [f[0], f[1] - 78], K.woodDark, 5); }
      for (const lv of [0.45, 0.85]) { const a = at(6, h - 8), b = at(w - 6, h - 8); beam([a[0], a[1] - 78 * lv], [b[0], b[1] - 78 * lv], K.wood, 7); }
      { const a = at(6, h - 8), b = at(w - 6, 8); beam([a[0], a[1] - 78 * 0.45], [b[0], b[1] - 78 * 0.85], K.woodDark, 3.5); const hp: [number, number] = [a[0] + 14, a[1] - 78 * 0.45 - 8]; beam(hp, [hp[0] + 14, hp[1] - 4], K.woodLight, 3); g.fillStyle = K.iron; g.fillRect(hp[0] + 12, hp[1] - 12, 10, 8); }
      break; }
    case "work_pond": {
      block(20, -6, 26, h + 6, 6, K.woodLight, K.wood);
      for (const dx of [0, 26]) { const f = at(20 + dx, 4); beam(f, [f[0], f[1] - 16], K.woodDark, 4); }
      const hand = at(33, h - 8); beam([hand[0], hand[1] - 8], [hand[0] + 10, hand[1] - 52], K.woodDark, 2.5);
      g.strokeStyle = "rgba(236,223,196,0.7)"; g.lineWidth = 1; g.beginPath(); g.moveTo(hand[0] + 10, hand[1] - 52); g.lineTo(hand[0] + 14, hand[1] - 12); g.stroke();
      const bk = at(w - 14, h - 8); poly([[bk[0] - 8, bk[1] - 12], [bk[0] + 8, bk[1] - 12], [bk[0] + 6, bk[1]], [bk[0] - 6, bk[1]]], K.wood, 1.2);
      poly([[bk[0] - 5, bk[1] - 14], [bk[0] + 1, bk[1] - 18], [bk[0] + 6, bk[1] - 13]], "#8fb4e8", 0);
      break; }
    case "work_stall": {
      const cx = 8, cy = 22, cw = w * 0.55;
      block(cx, cy, cw, 20, 18, K.woodLight, K.wood);
      for (const x of [cx + 2, cx + cw - 2]) { const f = at(x, cy + 2); beam(f, [f[0], f[1] - 56], K.woodDark, 4); }
      const a = at(cx - 4, cy + 2), b = at(cx + cw + 4, cy + 2);
      for (let k = 0; k < 5; k++) { const s0 = a[0] + (b[0] - a[0]) * k / 5, s1 = a[0] + (b[0] - a[0]) * (k + 1) / 5, y = a[1] - 56; poly([[s0, y], [s1, y], [s1, y + 14], [s0, y + 14]], k % 2 ? K.bone : "#a02f35", 1); }
      const top = at(cx + cw / 2, cy + 10); [K.hay, "#7aa0e0", K.grace].forEach((col, k) => disc([top[0] - 16 + 16 * k, top[1] - 22], 5, col));
      block(w - 36, 28, 30, 18, 12, K.woodLight, K.wood); { const wh = at(w - 21, 46); disc([wh[0], wh[1] - 6], 7, K.woodDark, 1.2); disc([wh[0], wh[1] - 6], 2, K.iron); }
      break; }
    case "work_bench": {
      block(6, 30, w * 0.55, 18, 20, K.woodLight, K.wood);
      const t = at(6 + w * 0.275, 39); beam([t[0] - 14, t[1] - 20], [t[0] - 2, t[1] - 26], K.woodLight, 3); g.fillStyle = K.iron; g.fillRect(t[0] - 4, t[1] - 32, 12, 7);
      const st = at(w - 22, 40); for (const dx of [-12, 12]) beam([st[0] + dx, st[1]], [st[0] + dx, st[1] - 20], K.woodDark, 3.5);
      disc([st[0], st[1] - 16], 13, K.stone, 1.5); disc([st[0], st[1] - 16], 4, K.stoneLight); disc([st[0] + 18, st[1] - 10], 1.6, K.gracePale);
      for (let k = 0; k < 2; k++) { const s = at(18 + 30 * k, 14), cy = s[1] - 24; poly([[s[0] - 9, cy - 10], [s[0] + 9, cy - 10], [s[0] + 9, cy + 2], [s[0], cy + 12], [s[0] - 9, cy + 2]], k ? "#8a8c98" : "#757782", 1.2); }
      const sp = at(82, 16); beam(sp, [sp[0], sp[1] - 46], K.woodDark, 3); poly([[sp[0] - 4, sp[1] - 44], [sp[0], sp[1] - 56], [sp[0] + 4, sp[1] - 44]], "#9a9caa", 1);
      break; }
    case "work_forge": {
      block(6, 6, w * 0.42, 22, 26, K.stoneLight, K.stone);
      const m = at(6 + w * 0.21, 28); g.fillStyle = K.ink; g.fillRect(m[0] - 9, m[1] - 24, 18, 12); disc([m[0], m[1] - 16], 6, K.grace); disc([m[0], m[1] - 15], 3, K.gracePale);
      const ch = at(16, 12); g.fillStyle = K.stone; g.fillRect(ch[0] - 5, ch[1] - 48, 10, 20);
      const sp = at(w - 52, 40); shadow(sp, 12); g.fillStyle = K.wood; g.fillRect(sp[0] - 8, sp[1] - 14, 16, 14);
      poly([[sp[0] - 14, sp[1] - 22], [sp[0] + 14, sp[1] - 22], [sp[0] + 8, sp[1] - 14], [sp[0] - 8, sp[1] - 14]], "#7a7c88", 1.2);
      beam([sp[0] + 6, sp[1] - 22], [sp[0] + 18, sp[1] - 34], K.woodLight, 2.5); g.fillStyle = K.iron; g.fillRect(sp[0] + 14, sp[1] - 38, 9, 6);
      block(w - 34, 12, 30, 16, 9, K.woodLight, K.wood); { const tw = at(w - 19, 20); g.fillStyle = "#3c6a8a"; g.fillRect(tw[0] - 10, tw[1] - 12, 20, 5); }
      break; }
  }
  return { canvas: c, anchor: yardAnchor(w, h) };
}
