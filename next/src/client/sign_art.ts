// The shared castle's signs drawn in code, in the yards' own style (yard_art.ts: ink outlines, ArtStyle colors, lit from the left): a store
// that fills, racks, a laid feast, crates, banners, trophies with the name of who brought them, the deeds board. One canvas per sign and
// step, drawn at 3x and shown at ART_SCALE like the other procedural art; the foot of every sign is at (0.5, FOOT) of its canvas.
import type { Sign } from "../modes/castle_signs";

const K = { ink: "#1a1418", hay: "#b89a52", hayLight: "#cdb06a", wood: "#6b4a32", woodLight: "#8a6444", woodDark: "#47301f", iron: "#5a5c66", ironLight: "#8a8c98",
  stone: "#5d5666", stoneLight: "#7d7688", stoneDark: "#3e3848", bone: "#ecdfc4", grace: "#e8b84a", gracePale: "#f6e3a8", health: "#b8323a", blood: "#7d2228",
  cloth: "#8a2f35", water: "#8fb4e8", leaf: "#4f6a34", steel: "#9fb6c8", ember: "#e07a2c" };
export const SIGN_W = 132, SIGN_H = 150, FOOT = 0.9;
const CX = SIGN_W / 2, GY = SIGN_H * FOOT;

type P = [number, number];
const hex = (n: number): string => `#${n.toString(16).padStart(6, "0")}`;
const shade = (col: string, f: number): string => {
  const n = parseInt(col.slice(1), 16), ch = (s: number) => Math.max(0, Math.min(255, Math.round(((n >> s) & 255) * (f <= 1 ? f : 1) + (f > 1 ? 255 * (f - 1) : 0))));
  return `rgb(${ch(16)},${ch(8)},${ch(0)})`;
};

export function signKey(s: Pick<Sign, "kind" | "step" | "label" | "by" | "tint" | "shape">): string {
  return `sign/${s.kind}_${s.step}_${s.shape ?? ""}_${s.tint ?? ""}_${s.label ?? ""}_${s.by ?? ""}`;
}

/** The picture of a sign (see castle_signs.ts for what each kind and step means). */
export function signArt(s: Pick<Sign, "kind" | "step" | "label" | "by" | "tint" | "shape">): HTMLCanvasElement {
  const c = document.createElement("canvas"); c.width = SIGN_W * 3; c.height = SIGN_H * 3;
  const g = c.getContext("2d")!; g.scale(3, 3); g.lineJoin = "round";
  const poly = (pts: P[], fill: string, line = 1.4) => { g.beginPath(); pts.forEach(([x, y], i) => (i ? g.lineTo(x, y) : g.moveTo(x, y))); g.closePath(); g.fillStyle = fill; g.fill(); if (line) { g.lineWidth = line; g.strokeStyle = K.ink; g.stroke(); } };
  const beam = (a: P, b: P, col: string, t: number) => { g.lineCap = "round"; g.strokeStyle = K.ink; g.lineWidth = t + 2; g.beginPath(); g.moveTo(...a); g.lineTo(...b); g.stroke(); g.strokeStyle = col; g.lineWidth = t; g.beginPath(); g.moveTo(...a); g.lineTo(...b); g.stroke(); };
  const disc = (p: P, r: number, col: string, line = 1.2) => { g.beginPath(); g.arc(p[0], p[1], r, 0, Math.PI * 2); g.fillStyle = col; g.fill(); if (line) { g.lineWidth = line; g.strokeStyle = K.ink; g.stroke(); } };
  const oval = (p: P, rx: number, ry: number, col: string, line = 1.2) => { g.beginPath(); g.ellipse(p[0], p[1], rx, ry, 0, 0, Math.PI * 2); g.fillStyle = col; g.fill(); if (line) { g.lineWidth = line; g.strokeStyle = K.ink; g.stroke(); } };
  const shadow = (x: number, hw: number, y = GY) => { g.fillStyle = "rgba(10,8,12,0.34)"; g.beginPath(); g.ellipse(x + hw * 0.25, y + 1, hw, hw * 0.3, 0, 0, Math.PI * 2); g.fill(); };
  /** A box standing on the ground: front face `w` x `up` with its foot at (x, y), a top face `d` deep above it, lit from the left. */
  const box = (x: number, y: number, w: number, up: number, d: number, col: string) => {
    poly([[x, y - up], [x + w, y - up], [x + w, y], [x, y]], shade(col, 0.78));
    poly([[x + 3, y - up - d], [x + w + 3, y - up - d], [x + w, y - up], [x, y - up]], col);
    g.fillStyle = "rgba(255,255,255,0.10)"; g.fillRect(x + 1, y - up + 1, w * 0.4, up - 2);
  };
  const text = (t: string, x: number, y: number, size: number, col: string, weight = "600") => {
    g.font = `${weight} ${size}px Cinzel, Georgia, serif`; g.textAlign = "center"; g.textBaseline = "middle";
    let str = t; while (str.length > 3 && g.measureText(str).width > SIGN_W - 8) str = str.slice(0, -2);
    if (str !== t) str = str.trimEnd() + ".";
    g.lineWidth = 2.6; g.strokeStyle = "rgba(20,14,18,0.92)"; g.strokeText(str, x, y); g.fillStyle = col; g.fillText(str, x, y);
  };
  const n = Math.max(1, Math.min(4, s.step));

  switch (s.kind) {
    case "sacks": {
      shadow(CX, 30 + n * 4);
      const count = [0, 2, 4, 7, 10][n], rows = [[0], [2], [3, 1], [4, 2, 1], [4, 3, 2, 1]][n];
      let k = 0;
      rows.forEach((per, r) => { for (let i = 0; i < per && k < count; i++, k++) {
        const x = CX - (per - 1) * 9.5 + i * 19, y = GY - 9 - r * 15;
        oval([x, y], 10.5, 9.5, k % 3 === 1 ? K.hayLight : K.hay);
        g.strokeStyle = K.woodDark; g.lineWidth = 1.6; g.beginPath(); g.moveTo(x - 3, y - 8); g.lineTo(x + 3, y - 8); g.stroke();
        poly([[x - 3, y - 9], [x, y - 14], [x + 3, y - 9]], K.hayLight, 1);
      } });
      break; }
    case "logs": {
      shadow(CX, 30 + n * 4);
      const base = n + 2;
      for (let r = 0; r < Math.min(n + 1, 4); r++) for (let i = 0; i < base - r; i++) {
        const x = CX - (base - r - 1) * 8.5 + i * 17, y = GY - 9 - r * 14.5;
        beam([x, y], [x + 16, y - 7], K.woodDark, 15);
        disc([x, y], 8, K.woodLight); disc([x, y], 4.4, K.wood, 0.8); disc([x, y], 1.4, K.woodDark, 0);
      }
      break; }
    case "stone": {
      shadow(CX, 30 + n * 4);
      const spots: [number, number, number][] = [[-30, 0, 26], [2, 0, 30], [-16, 1, 28], [16, 1, 24], [-4, 2, 26], [-28, 1, 0], [8, 2, 0], [-2, 3, 22]];
      const count = [0, 2, 4, 5, 8][n];
      spots.filter((p) => p[2] > 0).slice(0, count).forEach(([dx, row, w], k) => box(CX + dx, GY - row * 17, w, 13, 6, k % 2 ? K.stoneLight : shade(K.stoneLight, 0.9)));
      break; }
    case "fish": {
      shadow(CX, 30);
      for (const x of [CX - 30, CX + 30]) beam([x, GY], [x, GY - 62], K.woodDark, 4);
      const bars = n >= 3 ? 2 : 1;
      for (let b = 0; b < bars; b++) {
        const y = GY - 58 + b * 26; beam([CX - 34, y], [CX + 34, y], K.wood, 3);
        const fishes = b === 0 ? Math.min(6, n * 2) : (n - 2) * 3;
        for (let i = 0; i < fishes; i++) {
          const x = CX - 25 + i * (50 / Math.max(fishes - 1, 1)), fy = y + 4;
          poly([[x - 3.2, fy], [x + 3.2, fy], [x + 2.4, fy + 13], [x, fy + 16], [x - 2.4, fy + 13]], i % 2 ? K.water : "#a9c2dc", 1);
          poly([[x - 3, fy + 16], [x, fy + 13.5], [x + 3, fy + 16], [x, fy + 20]], "#7d9bc0", 0.8);
        }
      }
      break; }
    case "kits": {
      shadow(CX, 34);
      for (const x of [CX - 34, CX + 34]) beam([x, GY], [x, GY - 46], K.woodDark, 4);
      beam([CX - 36, GY - 44], [CX + 36, GY - 44], K.wood, 4); beam([CX - 36, GY - 16], [CX + 36, GY - 16], K.wood, 3);
      for (let i = 0; i < n; i++) {
        const x = CX - 25 + i * 17, y = GY - 30;
        poly([[x - 8, y - 11], [x + 8, y - 11], [x + 8, y + 2], [x, y + 13], [x - 8, y + 2]], i % 2 ? K.ironLight : "#757782");
        poly([[x - 1.5, y - 10], [x + 1.5, y - 10], [x + 1.5, y + 9], [x, y + 11], [x - 1.5, y + 9]], K.cloth, 0);
      }
      for (let i = 0; i < n; i++) { const x = CX + 40 + i * 5; beam([x, GY - 2], [x - 4, GY - 74], K.woodLight, 2); poly([[x - 7, GY - 72], [x - 4.5, GY - 86], [x - 1, GY - 73]], K.ironLight, 1); }
      break; }
    case "steel": {
      shadow(CX, 28);
      box(CX - 26, GY, 52, 14, 9, K.woodLight);
      for (let i = 0; i < n * 2; i++) {
        const row = Math.floor(i / 4), col = i % 4, x = CX - 22 + col * 11.5 + row * 3, y = GY - 15 - row * 6;
        poly([[x, y - 5], [x + 10, y - 5], [x + 12, y], [x + 2, y]], K.steel, 1); poly([[x + 1, y - 9], [x + 11, y - 9], [x + 10, y - 5], [x, y - 5]], "#cfe0ec", 1);
      }
      g.fillStyle = "rgba(143,180,232,0.16)"; g.beginPath(); g.ellipse(CX, GY - 20, 34, 18, 0, 0, Math.PI * 2); g.fill();
      break; }
    case "feast": {
      // The long table itself (the scene draws none) with the feast laid on it.
      const ty = GY - 22, hw = 54;
      shadow(CX, hw);
      for (const x of [CX - hw + 8, CX + hw - 8]) { beam([x - 4, GY], [x + 2, ty], K.woodDark, 3.5); beam([x + 6, GY], [x, ty], K.woodDark, 3.5); }
      poly([[CX - hw + 4, ty - 14], [CX + hw + 4, ty - 14], [CX + hw, ty + 2], [CX - hw, ty + 2]], K.woodLight, 1.4);
      poly([[CX - hw, ty + 2], [CX + hw, ty + 2], [CX + hw, ty + 7], [CX - hw, ty + 7]], K.wood, 1.2);
      poly([[CX - hw + 16, ty - 13], [CX + hw - 10, ty - 13], [CX + hw - 14, ty + 1], [CX - hw + 12, ty + 1]], K.cloth, 1);
      const dishes = n * 2 + 1;
      for (let i = 0; i < dishes; i++) {
        const x = CX - hw + 12 + i * ((hw * 2 - 24) / Math.max(dishes - 1, 1)), y = ty - 5 + (i % 2) * 3;
        oval([x, y], 7, 3.6, "#d9cdb4", 1);
        if (i % 3 === 0) { oval([x, y - 3], 5, 3.6, "#9a5a34", 1); beam([x + 4, y - 4], [x + 8, y - 8], K.bone, 1.5); }
        else if (i % 3 === 1) { disc([x - 2, y - 2], 2.6, K.health, 0.8); disc([x + 2.4, y - 2.2], 2.6, K.leaf, 0.8); disc([x, y - 4.6], 2.4, K.grace, 0.8); }
        else poly([[x - 4, y - 1], [x - 2.5, y - 7], [x + 2.5, y - 7], [x + 4, y - 1]], K.hay, 1);
      }
      for (const x of [CX - hw * 0.5, CX + hw * 0.5]) { beam([x, ty - 6], [x, ty - 17], K.gracePale, 1.6); disc([x, ty - 20], 2.4, K.grace, 0); g.fillStyle = "rgba(246,227,168,0.28)"; g.beginPath(); g.arc(x, ty - 20, 7, 0, Math.PI * 2); g.fill(); }
      break; }
    case "crates": {
      shadow(CX, 30 + n * 4);
      const spots: [number, number, number][] = [[-30, 0, 24], [-2, 0, 22], [-18, 20, 22], [22, 0, 0]];
      spots.slice(0, n).forEach(([dx, up, w], k) => {
        if (w === 0) { // a barrel
          const x = CX + dx + 9; poly([[x - 9, GY], [x - 10.5, GY - 13], [x - 8, GY - 25], [x + 8, GY - 25], [x + 10.5, GY - 13], [x + 9, GY]], K.wood);
          for (const y of [GY - 6, GY - 20]) beam([x - 9.5, y], [x + 9.5, y], K.iron, 1.5); oval([x, GY - 25], 8, 3, K.woodLight, 1);
        } else {
          box(CX + dx, GY - up, w, 17, 7, k % 2 ? K.woodLight : shade(K.woodLight, 0.9));
          g.strokeStyle = K.woodDark; g.lineWidth = 1.5; g.beginPath(); g.moveTo(CX + dx + 2, GY - up - 2); g.lineTo(CX + dx + w - 2, GY - up - 15); g.stroke();
        }
      });
      if (n >= 2) { const x = CX - 18, y = GY - (n >= 3 ? 44 : 24); [K.cloth, "#3d6a9a", K.grace].forEach((col, i) => { beam([x + i * 7, y], [x + 14 + i * 7, y - 5], col, 4); }); }
      break; }
    case "order": {
      shadow(CX, 34);
      for (let i = 0; i < 2 + n; i++) box(CX - 40 + (i % 3) * 14 + Math.floor(i / 3) * 6, GY - Math.floor(i / 3) * 12, 13, 9, 5, K.stoneLight);
      for (let i = 0; i < 3; i++) beam([CX - 38, GY - 34 - i * 4], [CX + 2, GY - 40 - i * 4], i % 2 ? K.woodLight : K.wood, 3.5);
      // The plan on its easel.
      const ex = CX + 26; beam([ex - 12, GY], [ex - 4, GY - 56], K.woodDark, 3); beam([ex + 12, GY], [ex + 4, GY - 56], K.woodDark, 3); beam([ex, GY - 6], [ex, GY - 50], K.woodDark, 2.5);
      poly([[ex - 15, GY - 52], [ex + 15, GY - 52], [ex + 15, GY - 24], [ex - 15, GY - 24]], K.bone, 1.4);
      g.strokeStyle = "#3d6a9a"; g.lineWidth = 1.2; g.strokeRect(ex - 10, GY - 46, 12, 9); g.beginPath(); g.moveTo(ex - 10, GY - 32); g.lineTo(ex + 10, GY - 32); g.moveTo(ex + 5, GY - 46); g.lineTo(ex + 10, GY - 37); g.stroke();
      break; }
    case "banner": case "standard": {
      const std = s.kind === "standard", h = std ? 96 + n * 6 : 58 + n * 12, cloth = std ? K.cloth : hex(s.tint ?? 0x8a2f35);
      shadow(CX, 9);
      poly([[CX - 6, GY], [CX - 4, GY - 7], [CX + 4, GY - 7], [CX + 6, GY]], K.stoneLight);
      beam([CX, GY - 5], [CX, GY - h], K.woodDark, std ? 4 : 3);
      const top = GY - h + 4, w = std ? 34 : 24, len = std ? 54 : 30 + n * 6;
      beam([CX - 2, top], [CX + w + 2, top], K.woodDark, 2.5);
      poly([[CX + 1, top + 1], [CX + w, top + 1], [CX + w, top + len], [CX + w / 2 + 0.5, top + len - 9], [CX + 1, top + len]], cloth);
      poly([[CX + 1, top + 1], [CX + w * 0.42, top + 1], [CX + w * 0.42, top + len - 7.5], [CX + 1, top + len]], "rgba(255,255,255,0.10)", 0);
      g.strokeStyle = std ? K.grace : shade(cloth, 0.6); g.lineWidth = std ? 2 : 1.6; g.beginPath(); g.moveTo(CX + 4, top + 6); g.lineTo(CX + w - 3, top + 6); g.stroke();
      if (std) {
        disc([CX, GY - h - 3], 4, K.grace); if (n >= 3) disc([CX, GY - h - 10], 2.6, K.gracePale);
        // The crown mark and the Kingdom's level.
        const mx = CX + w / 2 + 0.5, my = top + 19;
        poly([[mx - 8, my + 4], [mx - 8, my - 4], [mx - 4, my], [mx, my - 6], [mx + 4, my], [mx + 8, my - 4], [mx + 8, my + 4]], K.grace, 1);
        if (s.label) text(s.label, mx, top + 35, 12, K.gracePale, "700");
        if (n >= 2) for (const x of [CX + 2, CX + w - 1]) beam([x, top + 2], [x - 1, top + 12], K.grace, 1.2);
      } else {
        // The land's mark: a plain diamond in the trim color, one more for each step.
        for (let i = 0; i < n; i++) { const my = top + 15 + i * 9, mx = CX + w / 2 + 0.5; poly([[mx, my - 4], [mx + 4, my], [mx, my + 4], [mx - 4, my]], shade(cloth, 1.5), 0.8); }
        disc([CX, GY - h - 2], 2.6, K.ironLight);
      }
      break; }
    case "trophy": {
      shadow(CX, 17, GY - 14);
      const py = GY - 14; // the plinth's foot; the names are written under it
      box(CX - 15, py, 30, 6, 5, K.stone); box(CX - 11, py - 6, 22, 22, 5, K.stoneLight);
      poly([[CX - 8, py - 22], [CX + 8, py - 22], [CX + 8, py - 12], [CX - 8, py - 12]], K.grace, 1);
      const ty = py - 34; // top of the plinth
      if (s.shape === "mark") {
        g.fillStyle = "rgba(246,227,168,0.22)"; g.beginPath(); g.arc(CX, ty - 14, 24, 0, Math.PI * 2); g.fill();
        for (let i = 0; i < 8; i++) { const a = (Math.PI * 2 * i) / 8; beam([CX + Math.cos(a) * 9, ty - 14 + Math.sin(a) * 9], [CX + Math.cos(a) * 17, ty - 14 + Math.sin(a) * 17], K.grace, 2); }
        disc([CX, ty - 14], 8, K.gracePale, 1.4); disc([CX, ty - 14], 3, K.grace, 0);
      } else if (s.shape === "depth") {
        poly([[CX, ty - 32], [CX + 9, ty - 16], [CX + 5, ty], [CX - 5, ty], [CX - 9, ty - 16]], "#4a3f6e");
        poly([[CX, ty - 32], [CX - 9, ty - 16], [CX - 5, ty], [CX, ty - 12]], "#7a68b0", 0.8);
        g.fillStyle = "rgba(122,104,176,0.25)"; g.beginPath(); g.arc(CX, ty - 15, 20, 0, Math.PI * 2); g.fill();
      } else {
        if (s.shape === "horns") for (const d of [-1, 1]) { g.lineCap = "round"; g.strokeStyle = K.ink; g.lineWidth = 6.5; g.beginPath(); g.moveTo(CX + d * 8, ty - 15); g.quadraticCurveTo(CX + d * 23, ty - 16, CX + d * 20, ty - 34); g.stroke(); g.strokeStyle = "#cdbf9c"; g.lineWidth = 4; g.stroke(); }
        // A skull: the crown, the jaw, the eyes.
        poly([[CX - 10, ty - 8], [CX - 12, ty - 17], [CX - 8, ty - 25], [CX, ty - 28], [CX + 8, ty - 25], [CX + 12, ty - 17], [CX + 10, ty - 8], [CX + 6, ty - 6], [CX + 6, ty], [CX - 6, ty], [CX - 6, ty - 6]], K.bone);
        for (const d of [-1, 1]) oval([CX + d * 5, ty - 15], 3.2, 3.8, K.ink, 0);
        poly([[CX - 1.6, ty - 9], [CX, ty - 12.5], [CX + 1.6, ty - 9]], K.ink, 0);
        g.strokeStyle = K.ink; g.lineWidth = 1; for (const x of [-3, 0, 3]) { g.beginPath(); g.moveTo(CX + x, ty - 5); g.lineTo(CX + x, ty); g.stroke(); }
      }
      if (s.label) text(s.label, CX, GY - 5, 8.5, K.bone);
      if (s.by) text(s.by, CX, GY + 6, 8.5, K.grace, "700");
      break; }
    case "board": {
      shadow(CX, 30);
      for (const x of [CX - 27, CX + 27]) beam([x, GY], [x, GY - 60], K.woodDark, 4.5);
      poly([[CX - 31, GY - 58], [CX + 31, GY - 58], [CX + 31, GY - 18], [CX - 31, GY - 18]], K.wood);
      poly([[CX - 37, GY - 58], [CX, GY - 72], [CX + 37, GY - 58]], K.woodDark);
      const notes: [number, number, number][] = [[-24, -52, 0], [-6, -50, 1], [12, -53, 0], [-20, -36, 1], [-2, -34, 0], [15, -37, 1], [-12, -45, 0], [6, -43, 1]];
      notes.slice(0, n * 2).forEach(([dx, dy, tilt], i) => {
        const x = CX + dx, y = GY + dy; poly([[x, y + tilt], [x + 13, y - tilt], [x + 13.5, y + 13 - tilt], [x + 0.5, y + 13 + tilt]], i % 3 === 2 ? K.gracePale : K.bone, 0.9);
        g.strokeStyle = "rgba(26,20,24,0.55)"; g.lineWidth = 0.8; for (let l = 0; l < 3; l++) { g.beginPath(); g.moveTo(x + 2, y + 3.5 + l * 3); g.lineTo(x + 11 - (l % 2) * 3, y + 3.5 + l * 3); g.stroke(); }
        disc([x + 6.5, y + 1.2], 1.1, K.health, 0);
      });
      text("DEEDS", CX, GY - 64.5, 6.5, K.gracePale, "700");
      break; }
    case "muster": {
      shadow(CX, 30 + n * 4);
      for (let i = 0; i < n; i++) {
        const x = CX - 34 + (i % 2) * 40 + Math.floor(i / 2) * 14, y = GY - Math.floor(i / 2) * 22, col = i % 2 ? "#b7a98a" : K.bone;
        poly([[x, y], [x + 15, y - 26], [x + 30, y]], col); poly([[x + 15, y - 26], [x + 30, y], [x + 22, y]], shade(col, 0.75), 0.8);
        poly([[x + 11, y], [x + 15, y - 13], [x + 19, y]], K.ink, 0); beam([x + 15, y - 26], [x + 15, y - 34], K.woodDark, 1.5); poly([[x + 15, y - 34], [x + 23, y - 31], [x + 15, y - 28]], K.cloth, 0.8);
      }
      for (let i = 0; i < n + 1; i++) { const x = CX + 36 + i * 5; beam([x, GY - 1], [x - 3, GY - 52], K.woodLight, 2); poly([[x - 6, GY - 50], [x - 3.5, GY - 62], [x, GY - 51]], K.ironLight, 1); }
      break; }
  }
  return c;
}

/** A name written over a friend at work: a small plate floating above the figure (the foot of the canvas is the figure's feet). */
export function namePlate(name: string, shift: boolean): HTMLCanvasElement {
  const W = 132, H = 150;
  const c = document.createElement("canvas"); c.width = W * 3; c.height = H * 3;
  const g = c.getContext("2d")!; g.scale(3, 3);
  g.font = "700 10px Cinzel, Georgia, serif"; g.textAlign = "center"; g.textBaseline = "middle";
  let str = name; while (str.length > 3 && g.measureText(str).width > W - 26) str = str.slice(0, -1);
  const w = g.measureText(str).width + 16, y = 42;
  g.fillStyle = "rgba(20,14,18,0.78)"; g.strokeStyle = shift ? "#8a8294" : K.grace; g.lineWidth = 1;
  g.beginPath(); g.roundRect(W / 2 - w / 2, y - 8, w, 16, 4); g.fill(); g.stroke();
  g.fillStyle = shift ? K.bone : K.gracePale; g.fillText(str, W / 2, y + 0.5);
  return c;
}
