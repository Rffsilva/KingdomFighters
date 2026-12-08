// The Open World's set pieces (WorldPainter._draw_set_*): thin tall things that stand over the wild and in each god's arena: trees, standing stones, giant mushrooms,
// candle stands, obelisks, graves, braziers, spikes, slag, torches, banners, stakes, columns, ribs, crystals, shrooms, lanterns, totems and gold piles. Each draws at its foot
// (0, 0) into a Pen and says how wide and tall its shadow is and which light it throws. Colors from the land's palette; animation from the tick.
import { Pen, darken, lighten, mix, unit as U, type Pt } from "./world_ops";

export interface SetMeta { shadowR: number; shadowH: number; light?: { radius: number; color: number } }

/** The three pieces of each god's arena: a light, a tall landmark, a low heap. */
export const ARENA_SETS: Record<string, string[]> = {
  hoard_arena: ["lantern", "totem", "gold"], hollow_arena: ["candles", "obelisk", "graves"], ember_arena: ["brazier", "spike", "slag"],
  warcamp_arena: ["torch", "banner", "stakes"], sky_roost: ["beacon", "column", "ribs"], ulgrim_arena: ["crystal", "stalagmite", "shrooms"],
};
/** The wild's pieces per land. */
export const WILD_SETS: Record<string, string[]> = {
  scrapmoor: ["dead_tree", "dead_tree", "totem", "standing_stone"], barrowfields: ["dead_tree", "obelisk", "standing_stone", "graves"],
  ember_marches: ["charred", "spike", "spike", "slag"], warcamp: ["dead_tree", "banner", "stakes", "standing_stone"],
  cinderspine: ["spire", "spire", "ribs", "column"], deepmoss: ["giant_shroom", "giant_shroom", "stalagmite", "crystal"],
};
export const ALL_SET_KINDS = ["lantern", "totem", "gold", "candles", "obelisk", "graves", "brazier", "spike", "slag", "torch", "banner", "stakes", "beacon", "column", "ribs", "crystal", "stalagmite", "shrooms", "dead_tree", "charred", "standing_stone", "giant_shroom", "spire"];

const LANTERN_LIGHT = 120, LANTERN_HEIGHT = 128, TOTEM_HEIGHT = 140;

export function drawSet(p: Pen, name: string, k: number): SetMeta {
  const c = p.c, none = [0, 0, 0] as const;
  void none;
  switch (name) {
    case "lantern": return lantern(p, k);
    case "totem": return totem(p, k);
    case "gold": return gold(p, k);
    case "candles": return candles(p, k);
    case "obelisk": return obelisk(p, k);
    case "graves": return graves(p, k);
    case "brazier": return brazier(p, k, c("iron"), 1);
    case "beacon": return brazier(p, k, c("stone"), 1.5);
    case "spike": return spikes(p, k, mix(c("ink"), c("rocks"), 0.25), c("fire_red"));
    case "stalagmite": return spikes(p, k, c("rocks"), undefined);
    case "spire": return spikes(p, k, darken(c("rocks"), 0.25), undefined);
    case "slag": return slag(p, k);
    case "torch": return torch(p, k);
    case "banner": return banner(p, k);
    case "stakes": return stakes(p, k);
    case "column": return column(p, k);
    case "ribs": return ribs(p, k);
    case "crystal": return crystal(p, k);
    case "shrooms": return shrooms(p, k);
    case "dead_tree": return tree(p, k, mix(c("wood_dark"), c("ink"), 0.25));
    case "charred": return tree(p, k, mix(c("ink"), c("rocks"), 0.15), c("fire_red"));
    case "standing_stone": return standingStone(p, k);
    case "giant_shroom": return giantShroom(p, k);
  }
  return { shadowR: 12, shadowH: 30 };
}

function tree(p: Pen, k: number, bark: number, glow?: number): SetMeta {
  const c = p.c, ink = p.ink, h = 120 + 70 * U(k, 31), lean = (U(k, 32) - 0.5) * 36;
  const top: Pt = [lean, -h * 0.55];
  p.poly([[-11, 0], [11, 0], [top[0] + 6, top[1]], [top[0] - 6, top[1]]], bark);
  p.poly([[3, 0], [11, 0], [top[0] + 6, top[1]], [top[0] + 2, top[1]]], ink, false, 0.3);
  for (const side of [-1, 1]) p.poly([[side * 6, -8], [side * 22, 3], [side * 8, 2]], bark, false);
  const limbs = 3 + Math.trunc(U(k, 33) * 2);
  for (let i = 0; i < limbs; i++) {
    const a = -Math.PI / 2 + (i / (limbs - 1) - 0.5) * 2.1 + (U(k, 40 + i) - 0.5) * 0.4;
    const from: Pt = [top[0], top[1] + h * 0.12 * U(k, 50 + i)];
    const elbow: Pt = [from[0] + Math.cos(a) * h * (0.22 + 0.1 * U(k, 60 + i)), from[1] + Math.sin(a) * h * (0.22 + 0.1 * U(k, 60 + i))];
    const b = a - 0.5 + U(k, 70 + i);
    const tip: Pt = [elbow[0] + Math.cos(b) * h * 0.2, elbow[1] + (Math.sin(b) - 0.35) * h * 0.2];
    p.line([from, elbow, tip], ink, 8); p.line([from, elbow, tip], bark, 4.5);
    p.seg(elbow, [elbow[0] + Math.cos(a + 0.9) * h * 0.11, elbow[1] + (Math.sin(a + 0.9) - 0.3) * h * 0.11], ink, 3);
  }
  if (glow !== undefined) {
    const pulse = 0.45 + 0.35 * Math.sin(p.tick * 0.05 + k);
    p.line([[-2, -6], [3 + lean * 0.3, -h * 0.2], [-1 + lean * 0.7, -h * 0.4]], glow, 2.5, pulse);
  }
  void c;
  return { shadowR: 16, shadowH: h * 0.8 };
}

function standingStone(p: Pen, k: number): SetMeta {
  const c = p.c, h = 90 + 50 * U(k, 34), lean = (U(k, 35) - 0.5) * 22, rock = mix(c("rocks"), c("stone"), 0.4);
  p.poly([[-20, 0], [20, 0], [16 + lean, -h * 0.8], [4 + lean, -h], [-14 + lean, -h * 0.88]], rock);
  p.poly([[6, 0], [20, 0], [16 + lean, -h * 0.8], [4 + lean, -h]], p.ink, false, 0.28);
  p.seg([-15, -6], [-11 + lean, -h * 0.84], lighten(rock, 0.35), 1.5, 0.7);
  p.seg([-6 + lean * 0.4, -h * 0.45], [8 + lean * 0.4, -h * 0.5], p.ink, 1.5, 0.5);
  p.poly([[-22, 0], [-16, -12], [-4, -5], [6, -10], [22, 0]], darken(c("moss"), 0.15), false);
  return { shadowR: 24, shadowH: h * 0.8 };
}

function giantShroom(p: Pen, k: number): SetMeta {
  const c = p.c, h = 110 + 60 * U(k, 36), lean = (U(k, 37) - 0.5) * 26, cap = mix(c("reeds"), c("flame_blue"), 0.35);
  const top: Pt = [lean, -h];
  p.poly([[-9, 0], [9, 0], [top[0] + 5, top[1]], [top[0] - 5, top[1]]], darken(c("bone"), 0.2));
  p.poly([[2, 0], [9, 0], [top[0] + 5, top[1]], [top[0] + 1, top[1]]], p.ink, false, 0.25);
  const w = 46 + 20 * U(k, 38);
  p.ell(top[0], top[1] + 4, w * 0.8, 9, c("flame_blue"), false, 0.55);
  const dome: Pt[] = [];
  for (let i = 0; i < 9; i++) { const a = Math.PI + (Math.PI * i) / 8; dome.push([top[0] + Math.cos(a) * w, top[1] + Math.sin(a) * w * 0.55 + 4]); }
  p.poly(dome, cap);
  for (let i = 0; i < 3; i++) p.circ(top[0] + (i - 1) * w * 0.45, top[1] - w * 0.25 - (1 - Math.abs(i - 1)) * 6, 4, c("bone"), 0.6);
  p.arc(top[0], top[1] + 4, w * 0.8, Math.PI * 1.15, Math.PI * 1.45, lighten(cap, 0.4), 2, 0.7, 6);
  return { shadowR: 30, shadowH: h * 0.7 };
}

function candles(p: Pen, k: number): SetMeta {
  const c = p.c, h = 96;
  p.poly([[-12, 0], [12, 0], [0, -10]], c("iron"));
  p.seg([0, 0], [0, -h], p.ink, 7); p.seg([0, 0], [0, -h], c("iron"), 4);
  p.seg([-22, -h + 8], [22, -h + 8], p.ink, 6); p.seg([-22, -h + 8], [22, -h + 8], c("iron"), 3);
  for (let i = 0; i < 3; i++) {
    const x = (i - 1) * 20, y = -h + (i === 1 ? 0 : 6);
    p.rect(x - 3, y - 12, 6, 12, c("bone"));
    p.flame(x, y - 12, k + i, 0.5);
  }
  return { shadowR: 12, shadowH: h, light: { radius: LANTERN_LIGHT, color: c("fire") } };
}

function obelisk(p: Pen, k: number): SetMeta {
  const c = p.c, h = 110 + 50 * U(k, 14);
  p.box(0, 0, 44, 14, 8, darken(c("stone"), 0.25), darken(c("stone"), 0.1));
  p.poly([[-15, -14], [15, -14], [11, -h + 16], [2, -h], [-10, -h + 8]], c("stone"));
  p.poly([[4, -14], [15, -14], [11, -h + 16], [2, -h]], p.ink, false, 0.25);
  const glow = 0.45 + 0.35 * Math.sin(p.tick * 0.03 + k), my = -h * 0.55;
  p.seg([-2, my - 14], [-2, my + 14], c("fire"), 3, glow);
  p.seg([-9, my - 4], [5, my + 4], c("fire"), 3, glow);
  return { shadowR: 20, shadowH: h };
}

function graves(p: Pen, k: number): SetMeta {
  const c = p.c;
  for (let i = 0; i < 3; i++) {
    const x = (i - 1) * 34 + (U(k, 20 + i) - 0.5) * 10, y = (i % 2) * -14, h = 34 + 14 * U(k, 30 + i), lean = (U(k, 40 + i) - 0.5) * 8;
    p.poly([[x - 12, y], [x + 12, y], [x + 12 + lean, y - h], [x + 6 + lean, y - h - 8], [x - 6 + lean, y - h - 8], [x - 12 + lean, y - h]], darken(c("stone"), 0.1 * i));
    p.seg([x + lean * 0.6, y - h * 0.7], [x + lean * 0.6, y - h * 0.3], p.ink, 2, 0.5);
    p.seg([x - 5 + lean * 0.6, y - h * 0.58], [x + 5 + lean * 0.6, y - h * 0.58], p.ink, 2, 0.5);
    p.ell(x, y + 4, 16, 5, darken(c("mud"), 0.2), false);
  }
  return { shadowR: 40, shadowH: 30 };
}

function brazier(p: Pen, k: number, body: number, size: number): SetMeta {
  const c = p.c, h = 58 * size;
  if (size > 1.2) p.box(0, 0, 34, h - 10, 8, darken(body, 0.15), body);
  else for (const sx of [-1, 0, 1]) { p.seg([sx * 14, 0], [sx * 4, -h + 6], p.ink, 6); p.seg([sx * 14, 0], [sx * 4, -h + 6], body, 3); }
  const ty = -h;
  p.poly([[-20 * size, ty - 6 * size], [20 * size, ty - 6 * size], [13 * size, ty + 8 * size], [-13 * size, ty + 8 * size]], darken(body, 0.3));
  p.ell(0, ty - 6 * size, 20 * size, 6 * size, darken(c("fire_red"), 0.3));
  p.flame(0, ty - 6 * size, k, 1.1 * size);
  return { shadowR: 18 * size, shadowH: h, light: { radius: LANTERN_LIGHT * (0.9 + 0.2 * size), color: c("fire") } };
}

function spikes(p: Pen, k: number, rock: number, crack: number | undefined): SetMeta {
  const h = 100 + 60 * U(k, 14);
  for (let i = 0; i < 3; i++) {
    const x = (i - 1) * 20, y = (1 - Math.abs(i - 1)) * 4, hh = h * (i === 1 ? 1 : 0.45 + 0.25 * U(k, 50 + i)), lean = (i - 1) * 8 + (U(k, 60 + i) - 0.5) * 10;
    const tip: Pt = [x + lean, y - hh];
    p.poly([[x - 13, y], [x + 13, y], tip], rock);
    p.poly([[x + 2, y], [x + 13, y], tip], p.ink, false, 0.3);
    p.seg([x - 9, y - 2], tip, lighten(rock, 0.35), 1.5, 0.7);
    if (crack !== undefined && i === 1) {
      const pulse = 0.5 + 0.4 * Math.sin(p.tick * 0.05 + k);
      p.line([[x - 2, y - 4], [x + 3 + lean * 0.3, y - hh * 0.35], [x - 2 + lean * 0.6, y - hh * 0.6]], crack, 2.5, pulse);
    }
  }
  return { shadowR: 26, shadowH: h * 0.8 };
}

function slag(p: Pen, k: number): SetMeta {
  const c = p.c, r = 42 + 26 * U(k, 15), dark = mix(c("ink"), c("rocks"), 0.3);
  p.ell(0, -r * 0.14, r, r * 0.44, dark);
  p.ell(-r * 0.1, -r * 0.36, r * 0.6, r * 0.3, lighten(dark, 0.08));
  const pulse = 0.45 + 0.4 * Math.sin(p.tick * 0.04 + k);
  for (let i = 0; i < 4; i++) {
    const x = (U(k, 20 + i) - 0.5) * r * 1.3, y = -r * (0.1 + 0.35 * U(k, 30 + i));
    p.seg([x, y], [x + 10 * (U(k, 40 + i) - 0.5) * 2, y - 8], c("fire"), 2.5, pulse);
  }
  return { shadowR: r * 0.9, shadowH: r * 0.5 };
}

function torch(p: Pen, k: number): SetMeta {
  const c = p.c, h = 104, tx = ((k % 3) - 1) * 5, ty = -h;
  p.seg([0, 0], [tx, ty], p.ink, 9); p.seg([0, 0], [tx, ty], c("wood_dark"), 6);
  p.poly([[tx - 8, ty + 4], [tx + 8, ty + 4], [tx + 10, ty - 8], [tx - 10, ty - 8]], c("iron"));
  p.flame(tx, ty - 8, k, 1);
  return { shadowR: 10, shadowH: h, light: { radius: LANTERN_LIGHT, color: c("fire") } };
}

function banner(p: Pen, k: number): SetMeta {
  const c = p.c, h = 170, ty = -h;
  p.seg([0, 0], [0, ty], p.ink, 8); p.seg([0, 0], [0, ty], c("wood"), 5);
  const wave = Math.sin(p.tick * 0.07 + k) * 5, col = k % 2 === 0 ? c("pennant_a") : c("flame_red");
  p.poly([[3, ty + 8], [44, ty + 12 + wave], [40, ty + 46 + wave * 0.5], [22, ty + 70 - wave], [3, ty + 58]], col);
  p.seg([12, ty + 22], [30, ty + 44 + wave * 0.4], p.ink, 4, 0.6);
  p.seg([30, ty + 22 + wave * 0.5], [12, ty + 44], p.ink, 4, 0.6);
  p.circ(0, ty, 10, p.ink); p.circ(0, ty, 8, c("bone")); p.circ(-3, ty - 1, 2, p.ink); p.circ(3, ty - 1, 2, p.ink);
  return { shadowR: 12, shadowH: h };
}

function stakes(p: Pen, k: number): SetMeta {
  const c = p.c;
  for (let i = 0; i < 5; i++) {
    const x = (i - 2) * 18, y = (i % 2) * 5, lean = (i - 2) * 5 + (U(k, 20 + i) - 0.5) * 8, h = 48 + 18 * U(k, 30 + i);
    p.poly([[x - 6, y], [x + 6, y], [x + 5 + lean, y - h + 14], [x + lean, y - h], [x - 5 + lean, y - h + 14]], i % 2 === 0 ? c("wood") : c("wood_dark"));
  }
  p.seg([-42, -18], [42, -16], p.ink, 6); p.seg([-42, -18], [42, -16], c("hide"), 3);
  return { shadowR: 44, shadowH: 40 };
}

function column(p: Pen, k: number): SetMeta {
  const c = p.c, h = 90 + 80 * U(k, 14), stone = lighten(c("stone"), 0.15);
  p.box(0, 0, 50, 12, 8, darken(stone, 0.2), darken(stone, 0.05));
  p.box(0, -12, 34, h - 12, 8, stone, lighten(stone, 0.1));
  for (let i = 0; i < 3; i++) { const x = (i - 1) * 9; p.seg([x, -18], [x, -h + 4], p.ink, 2, 0.22); }
  p.poly([[-17, -h], [-4, -h - 14], [6, -h - 4], [17, -h - 10], [17, -h]], stone, false);
  return { shadowR: 22, shadowH: h };
}

function ribs(p: Pen, k: number): SetMeta {
  const c = p.c, flip = k % 2 === 0 ? -1 : 1;
  for (let i = 0; i < 4; i++) {
    const x = (i - 1.5) * 26, y = (i % 2) * 4, h = 62 + 22 * Math.sin(i * 1.1 + 0.6), pts: Pt[] = [];
    for (let j = 0; j < 7; j++) { const t = j / 6; pts.push([x + flip * 34 * Math.sin(t * Math.PI * 0.62), y - h * Math.sin(t * Math.PI * 0.5)]); }
    p.line(pts, p.ink, 9); p.line(pts, c("bone"), 6);
  }
  return { shadowR: 50, shadowH: 50 };
}

function crystal(p: Pen, k: number): SetMeta {
  const c = p.c, col = c("flame_green"), pulse = 0.75 + 0.25 * Math.sin(p.tick * 0.04 + k);
  for (let i = 0; i < 3; i++) p.circ(0, -26, 46 - i * 12, col, 0.07 * pulse);
  for (let i = 0; i < 4; i++) {
    const x = (i - 1.5) * 13, y = (i % 2) * 3, h = 34 + 34 * U(k, 20 + i), lean = (i - 1.5) * 7, tx = x + lean, ty = y - h;
    p.poly([[x - 8, y], [x + 8, y], [tx + 5, ty + 8], [tx, ty], [tx - 5, ty + 8]], mix(darken(col, 0.25), col, pulse * 0.6));
    p.seg([x - 3, y - 3], [tx - 2, ty + 6], lighten(col, 0.6), 1.5, 0.8);
  }
  return { shadowR: 22, shadowH: 40, light: { radius: LANTERN_LIGHT, color: col } };
}

function shrooms(p: Pen, k: number): SetMeta {
  const c = p.c;
  p.ell(0, 0, 40, 12, darken(c("rocks"), 0.3), false);
  for (let i = 0; i < 4; i++) {
    const x = (i - 1.5) * 20 + (U(k, 20 + i) - 0.5) * 8, y = (i % 2) * 5 - 2, h = 20 + 26 * U(k, 30 + i);
    p.seg([x, y], [x, y - h], p.ink, 7); p.seg([x, y], [x, y - h], darken(c("bone"), 0.15), 4);
    p.ell(x, y - h, 13 + h * 0.15, 7 + h * 0.06, mix(c("reeds"), c("flame_green"), 0.35));
    p.circ(x - 4, y - h - 1, 2, lighten(c("flame_green"), 0.4), 0.8);
  }
  return { shadowR: 34, shadowH: 26 };
}

function lantern(p: Pen, k: number): SetMeta {
  const c = p.c, side = k % 2 === 0 ? -1 : 1, top: Pt = [side * 6, -LANTERN_HEIGHT], arm: Pt = [top[0] + side * 26, top[1] + 4];
  const sway = Math.sin(p.tick * 0.05 + k) * 2.5, lamp: Pt = [arm[0] + sway, arm[1] + 20];
  p.seg([0, 0], top, p.ink, 9); p.seg([0, 0], top, c("wood_dark"), 6); p.seg([-1.5, 0], [top[0] - 1.5, top[1]], c("wood"), 2);
  p.seg(top, arm, p.ink, 7); p.seg(top, arm, c("wood_dark"), 4); p.seg(arm, lamp, c("iron"), 2);
  const fl = 0.8 + 0.2 * Math.sin(p.tick * 0.31 + k * 1.7);
  for (let i = 0; i < 3; i++) p.circ(lamp[0], lamp[1] + 8, 30 - i * 9, c("fire"), 0.1 * fl);
  p.poly([[lamp[0] - 8, lamp[1]], [lamp[0] + 8, lamp[1]], [lamp[0] + 10, lamp[1] + 18], [lamp[0] - 10, lamp[1] + 18]], c("rust"));
  p.poly([[lamp[0] - 5, lamp[1] + 4], [lamp[0] + 5, lamp[1] + 4], [lamp[0] + 6, lamp[1] + 15], [lamp[0] - 6, lamp[1] + 15]], mix(c("fire"), c("fire_red"), 0.3 * (1 - fl)), false);
  p.poly([[lamp[0] - 10, lamp[1]], [lamp[0] + 10, lamp[1]], [lamp[0], lamp[1] - 8]], c("iron"));
  return { shadowR: 12, shadowH: LANTERN_HEIGHT, light: { radius: LANTERN_LIGHT, color: c("fire") } };
}

function totem(p: Pen, k: number): SetMeta {
  const c = p.c, h = TOTEM_HEIGHT * (0.85 + 0.3 * U(k, 14));
  p.box(0, 0, 18, h, 6, c("wood_dark"), c("wood"));
  p.seg([-5, -6], [-5, -h + 6], c("wood"), 2, 0.7);
  for (let i = 0; i < 2 + (k % 2); i++) {
    const y = -h * (0.42 + 0.2 * i);
    p.circ(0, y, 10, p.ink); p.circ(0, y, 8, c("bone")); p.circ(-3, y - 1, 2, p.ink); p.circ(3, y - 1, 2, p.ink);
  }
  const by = -h + 12;
  p.seg([-30, by], [30, by], p.ink, 8); p.seg([-30, by], [30, by], c("wood"), 5);
  p.flag(-28, by + 2, k, k % 2 === 0 ? c("rust") : c("goblin_dark"));
  p.arc(22, by + 12, 8, 0, Math.PI * 2, p.ink, 5, 1, 12); p.arc(22, by + 12, 8, 0, Math.PI * 2, c("gold"), 3, 1, 12);
  return { shadowR: 16, shadowH: h };
}

function gold(p: Pen, k: number): SetMeta {
  const c = p.c, r = 44 + 30 * U(k, 15), g = c("gold");
  p.ell(0, -r * 0.12, r, r * 0.42, darken(g, 0.45));
  p.ell(-r * 0.08, -r * 0.3, r * 0.72, r * 0.34, darken(g, 0.2));
  p.ell(r * 0.05, -r * 0.5, r * 0.4, r * 0.22, g);
  for (let i = 0; i < 5; i++) {
    const x = (U(k, 20 + i) - 0.5) * r * 1.3, y = -r * (0.15 + 0.5 * U(k, 30 + i)), glint = Math.max(Math.sin(p.tick * 0.06 + k + i * 2.1), 0);
    p.circ(x, y, 2 + 2.5 * glint, lighten(g, 0.6), 0.35 + 0.65 * glint);
  }
  if (k % 3 === 0) { p.seg([r * 0.3, -r * 0.4], [r * 0.55, -r * 1.15], p.ink, 6); p.seg([r * 0.3, -r * 0.4], [r * 0.55, -r * 1.15], lighten(c("iron"), 0.2), 3); }
  return { shadowR: r * 0.9, shadowH: r * 0.5 };
}
