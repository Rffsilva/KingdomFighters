// Camp set dressing drawn with vectors (WorldPainter._draw_decor, BarrowPainter.decor, EmberPainter.decor, DragonkinPainter.decor): reeds, tufts, puddles, tents, fires, banners,
// pens, boards, signs and carts of the goblin and orc camps, the skeletons' bone heaps, graves, candles and coffins, the demons' vents and pillars, the dragonkin's eggs, scales,
// rune stones and ice spires. Each draws at its foot (0, 0) into a Pen. Kinds not listed here stay pictures (cauldron, barrel, anvil, bomb crate, shrines, the Quartermaster).
import { Pen, darken, lighten, mix } from "./world_ops";
import type { SetMeta } from "./world_sets";

const TAU = Math.PI * 2;
export const VECTOR_DECOR = new Set(["reed", "tuft", "puddle", "stone", "junk", "tent", "fire", "banner", "hard_banner", "pen", "board", "sign", "cart", "rack", "bone_heap", "gravestone", "candles", "coffin", "gibbet", "crypt_door", "urn", "brimstone_vent", "contract_pillar", "soul_cauldron", "egg_clutch", "scale_pile", "rune_stone", "ice_spire"]);

export function drawDecor(p: Pen, kind: string, seed: number): SetMeta {
  const c = p.c, t = p.tick;
  switch (kind) {
    case "reed":
      for (let i = 0; i < 3; i++) { const sway = Math.sin(t * 0.05 + seed + i) * 4; p.poly([[i * 6 - 9, 0], [i * 6 - 5, 0], [i * 6 - 7 + sway, -26 - i * 4]], darken(c("reeds"), 0.1 + 0.08 * i), false); }
      return { shadowR: 0, shadowH: 0 };
    case "tuft":
      for (let i = 0; i < 3; i++) p.poly([[i * 5 - 7, 0], [i * 5 - 3, 0], [i * 5 - 5 + (i - 1) * 3, -11]], lighten(c("moss"), 0.15), false);
      return { shadowR: 0, shadowH: 0 };
    case "puddle": p.ell(0, 0, 16, 6, lighten(c("water"), 0.1), false); return { shadowR: 0, shadowH: 0 };
    case "stone": p.poly([[-9, 0], [-6, -9], [4, -11], [10, 0]], c("rocks")); return { shadowR: 10, shadowH: 12 };
    case "junk": p.poly([[-8, 0], [-5, -8], [6, -6], [9, 0]], seed % 2 === 0 ? c("iron") : c("rust")); return { shadowR: 0, shadowH: 0 };
    case "tent":
      p.poly([[-50, 0], [50, 0], [0, -72]], c("hide"));
      p.poly([[-18, 0], [18, 0], [0, -34]], p.ink, false);
      p.poly([[8, -30], [30, -14], [14, -8]], c("pennant_b"));
      p.seg([0, -72], [0, -88], c("wood_dark"), 3);
      p.flag(0, -88, seed, c("pennant_a"));
      return { shadowR: 54, shadowH: 60 };
    case "fire": p.fire(0, 0, seed); return { shadowR: 0, shadowH: 0, light: { radius: 230, color: c("fire") } };
    case "rack":
      p.seg([-34, 0], [-34, -44], c("wood_dark"), 4); p.seg([34, 0], [34, -44], c("wood_dark"), 4); p.seg([-38, -42], [38, -42], c("wood"), 5);
      for (let i = 0; i < 4; i++) p.ell(-24 + i * 16, -28 + Math.sin(t * 0.05 + i) * 1.5, 5, 9, lighten(c("goblin"), 0.1));
      return { shadowR: 40, shadowH: 40 };
    case "banner":
      p.seg([0, 0], [0, -92], c("wood_dark"), 4);
      p.flag(0, -92, seed, seed % 2 === 0 ? c("pennant_a") : c("pennant_b"));
      return { shadowR: 0, shadowH: 0 };
    case "hard_banner": {
      const sway = Math.sin(t * 0.06 + seed) * 3;
      p.seg([0, 0], [0, -190], c("wood_dark"), 5);
      p.poly([[2, -186], [40, -184 + sway], [38, -120 + sway], [21, -132], [2, -118]], 0x9e1414);
      p.ell(21, -164 + sway * 0.5, 7, 8, c("bone")); p.ell(0, -192, 5, 5, c("bone"));
      return { shadowR: 20, shadowH: 100, light: { radius: 120, color: 0xff4030 } };
    }
    case "pen":
      for (let i = 0; i < 14; i++) {
        if (i === 3) continue;
        const a = (TAU * i) / 14, px = Math.cos(a) * 120, py = Math.sin(a) * 120 * 0.8;
        p.seg([px, py], [px, py - 28], darken(c("bone"), 0.2), 5); p.seg([px, py], [px, py - 28], p.ink, 1);
        if (i < 13) { const qx = Math.cos((TAU * (i + 1)) / 14) * 120, qy = Math.sin((TAU * (i + 1)) / 14) * 120 * 0.8; p.seg([px, py - 18], [qx, qy - 18], c("wood"), 3); }
      }
      return { shadowR: 0, shadowH: 0 };
    case "board":
      p.seg([-22, 0], [-22, -58], c("wood_dark"), 4); p.seg([22, 0], [22, -58], c("wood_dark"), 4);
      p.poly([[-34, -62], [34, -62], [34, -26], [-34, -26]], c("wood"));
      for (let i = 0; i < 4; i++) { const y = (i % 2) * 14; p.poly([[-28 + i * 16, -56 + y], [-18 + i * 16, -56 + y], [-18 + i * 16, -44 + y], [-28 + i * 16, -44 + y]], c("bone"), false); }
      return { shadowR: 32, shadowH: 58 };
    case "sign":
      p.seg([0, 0], [0, -66], c("wood_dark"), 5);
      p.poly([[-34, -70], [30, -70], [40, -60], [30, -50], [-34, -50]], c("wood"));
      p.ell(-4, -60, 5, 5, c("fire"), false);
      p.glow(-4, -60, 60, 0.22, c("fire"));
      return { shadowR: 0, shadowH: 0, light: { radius: 80, color: c("fire") } };
    case "cart":
      p.box(0, 0, 64, 26, 18, c("wood"), c("wood_dark"));
      p.ell(-20, -2, 12, 12, c("wood_dark")); p.ell(20, -2, 12, 12, c("wood_dark"));
      if (seed % 3 === 0) p.poly([[-30, -26], [0, -50], [30, -26]], c("hide"));
      return { shadowR: 40, shadowH: 30 };
    // The skeletons'
    case "bone_heap":
      p.ell(0, -8, 44, 20, darken(c("bone"), 0.15));
      for (let i = 0; i < 5; i++) { const qx = -26 + i * 13, qy = -22 - (i % 2) * 6; p.ell(qx, qy, 7, 7, c("bone")); p.circ(qx - 2, qy, 1.5, p.ink); p.circ(qx + 2, qy, 1.5, p.ink); }
      return { shadowR: 40, shadowH: 30 };
    case "gravestone":
      p.box(0, 0, 34, 44 + (seed % 3) * 6, 8, c("stone"), lighten(c("stone"), 0.15));
      p.seg([0, -38], [0, -22], c("ink"), 2); p.seg([-6, -32], [6, -32], c("ink"), 2);
      return { shadowR: 24, shadowH: 34 };
    case "candles":
      for (let i = 0; i < 3; i++) {
        const qx = -18 + i * 18, qy = (i % 2) * 8, fl = 0.8 + 0.2 * Math.sin(t * 0.25 + seed + i);
        p.seg([qx, qy], [qx, qy - 16 - i * 3], c("bone"), 4);
        p.circ(qx, qy - 20 - i * 3, 9 * fl, c("fire"), 0.25); p.circ(qx, qy - 19 - i * 3, 3, c("fire"));
      }
      return { shadowR: 0, shadowH: 0, light: { radius: 120, color: c("fire") } };
    case "coffin":
      p.poly([[-20, -4], [20, -4], [30, -26], [-30, -26]], c("wood_dark"));
      p.poly([[-30, -26], [30, -26], [18, -34], [-18, -34]], c("wood"));
      return { shadowR: 40, shadowH: 24 };
    case "gibbet": {
      const sway = Math.sin(t * 0.05 + seed) * 3;
      p.seg([0, 0], [0, -96], c("wood_dark"), 6); p.seg([0, -94], [46, -94], c("wood_dark"), 5);
      p.seg([44, -94], [44 + sway, -76], c("iron"), 2);
      p.ell(44 + sway, -64, 11, 14, c("iron"), true); p.ell(44 + sway, -64, 6, 7, c("bone"), false);
      return { shadowR: 36, shadowH: 90 };
    }
    case "crypt_door":
      p.box(0, 0, 104, 84, 12, c("stone"), lighten(c("stone"), 0.12));
      p.poly([[-20, 0], [20, 0], [20, -46], [0, -60], [-20, -46]], p.ink, false);
      return { shadowR: 54, shadowH: 90 };
    case "urn":
      p.ell(0, -16, 15, 20, c("hide")); p.ell(0, -34, 8, 4, c("hide_dark"), false);
      return { shadowR: 18, shadowH: 30 };
    // The demons'
    case "brimstone_vent": {
      const puff = ((Math.trunc(t / 6) + seed) % 10) / 10;
      p.ell(0, -4, 44, 16, darken(c("rocks"), 0.3)); p.ell(0, -6, 28, 9, c("water"));
      p.circ(Math.sin(puff * 6) * 6, -14 - 70 * puff, 10 + 14 * puff, c("smoke"), 0.35 * (1 - puff));
      return { shadowR: 40, shadowH: 20, light: { radius: 160, color: 0xff6020 } };
    }
    case "contract_pillar":
      p.poly([[-22, 0], [22, 0], [16, -130], [-16, -130]], darken(c("stone"), 0.35));
      p.poly([[0, 0], [22, 0], [16, -130], [0, -130]], darken(c("stone"), 0.5), false);
      for (let k = 0; k < 4; k++) p.seg([-10, -30 - k * 26], [10, -30 - k * 26], c("flame_red"), 3, 0.5 + 0.4 * Math.sin(t * 0.06 + k + seed));
      return { shadowR: 30, shadowH: 130 };
    case "soul_cauldron":
      p.ell(0, -28, 40, 30, darken(c("iron"), 0.4)); p.ell(0, -52, 34, 12, c("flame_green"), false);
      p.circ(Math.sin(t * 0.05 + seed) * 10, -64 - 6 * Math.sin(t * 0.09), 6, c("flame_green"), 0.6);
      return { shadowR: 42, shadowH: 40, light: { radius: 140, color: 0x6fe0a0 } };
    // The dragonkin's
    case "egg_clutch":
      p.ell(0, -6, 80, 30, darken(c("rust"), 0.35));
      for (let k = 0; k < 5; k++) { const ex = -48 + k * 24, ey = -14 + ((k * 7) % 3) * 8; p.ell(ex, ey - 16, 15, 20, darken(c("bone"), 0.1 * (k % 2))); p.circ(ex - 4, ey - 22, 3, lighten(c("bone"), 0.3), 0.8); }
      if ((Math.trunc(t / 40) + seed) % 3 === 0) p.ell(0, -22, 70, 24, c("fire"), false, 0.12);
      return { shadowR: 70, shadowH: 40 };
    case "scale_pile":
      for (let k = 0; k < 18; k++) {
        const a = (TAU * k) / 18, r = 14 + (30 * ((k * 5) % 7)) / 7, ax = Math.cos(a) * r, ay = Math.sin(a) * r * 0.45 - 6 - 12 * (1 - r / 44);
        p.poly([[ax - 8, ay], [ax, ay - 9], [ax + 8, ay], [ax, ay + 5]], k % 3 === 0 ? c("gold") : k % 3 === 1 ? c("goblin") : c("rust"), false);
      }
      return { shadowR: 52, shadowH: 30 };
    case "rune_stone": {
      const glow = 0.4 + 0.6 * (0.5 + 0.5 * Math.sin(t * 0.05 + seed));
      p.poly([[-26, 0], [26, 0], [18, -120], [-4, -140], [-20, -110]], c("stone"));
      for (let k = 0; k < 4; k++) p.seg([-8, -30 - k * 24], [8, -40 - k * 24], c("gold"), 3, glow);
      p.circ(0, -72, 22, c("gold"), 0.12 * glow);
      return { shadowR: 36, shadowH: 120, light: { radius: 120, color: c("gold") } };
    }
    case "ice_spire": {
      const h = 90 + 30 * ((seed % 4) / 3);
      p.poly([[-24, 0], [24, 0], [8, -h], [-6, -h - 20]], lighten(c("water"), 0.15));
      p.poly([[0, 0], [24, 0], [8, -h], [2, -h * 0.6]], darken(c("water"), 0.2), false);
      p.seg([-12, -10], [-2, -h + 10], c("bone"), 2, 0.7);
      return { shadowR: 34, shadowH: h, light: { radius: 110, color: 0x9fd8ff } };
    }
  }
  void mix;
  return { shadowR: 0, shadowH: 0 };
}
