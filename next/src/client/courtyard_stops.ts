// The furniture of the courtyard's stops, ported from CourtyardPainter (_draw_armory, _draw_kingdom_bank, _draw_blacksmith_counter,
// _draw_great_clock, _draw_timeline_counter, _draw_gambler_table, _draw_trainer_rack, _draw_wardrobe, _draw_book, _draw_weapon_master's stand,
// _draw_lectern, the pen's fence, gate posts and sign). The people are the client's own figures (courtyardNpcs); this is what they stand at.
import { Graphics } from "pixi.js";
import { Layer, at, darken, lighten, pal, toRect, type P, type R } from "./courtyard_kit";
import type { Add } from "./courtyard_castle";
import { Parts } from "./courtyard_parts";

const rectP = (x: number, y: number, w: number, h: number): P[] => [[x, y], [x + w, y], [x + w, y + h], [x, y + h]];
const PLINTH = 12, ARMORY_H = 120, BANK_H = 78, CLOCK_H = 112, WARDROBE_H = 112, BOOK_H = 46, LECTERN_H = 34;
const fs = (r: R): [P, P, P, P] => [at(r.x, r.y + r.h), at(r.x + r.w, r.y + r.h), at(r.x, r.y), at(r.x + r.w, r.y)];

/** Every stop's furniture, keyed by id: the stop art table the tests check against the layout's spots. */
export const STOP_ART = ["armory", "kingdom_bank", "blacksmith", "timeline", "gambler", "trainer", "wardrobe", "book", "weapon_master", "online", "arena", "gatekeeper", "helper", "throne"] as const;

export function buildStops(layout: any, parts: Parts, add: Add): void {
  const p = pal();
  const arm = toRect(layout.armory);
  add(arm.y + arm.h, (L) => armory(L, parts, arm));
  const bank = toRect(layout.kingdom_bank);
  add(bank.y + bank.h, (L) => bankArt(L, parts, bank));
  const smith = toRect(layout.blacksmith);
  add(smith.y + smith.h, (L) => smithCounter(L, smith));
  const clock = toRect(layout.timeline_clock);
  add(clock.y + clock.h, (L) => greatClock(L, parts, clock));
  const tl = toRect(layout.timeline);
  add(tl.y + tl.h, (L) => timelineCounter(L, parts, tl));
  const gam = toRect(layout.gambler);
  add(gam.y + gam.h, (L) => gamblerTable(L, gam));
  const tr = toRect(layout.trainer);
  add(tr.y + tr.h, (L) => trainerRack(L, tr));
  const ward = toRect(layout.wardrobe);
  add(ward.y + ward.h, (L) => wardrobe(L, ward));
  const book = toRect(layout.book);
  add(book.y + book.h, (L) => bookDesk(L, book));
  const wm = toRect(layout.weapon_master);
  add(wm.y + wm.h, (L) => weaponStand(L, wm));
  for (const id of ["online", "arena", "dungeon"]) {
    const lec = toRect(layout.lectern_of(id));
    add(lec.y + lec.h, (L) => lectern(L, lec));
  }
  // The pen's fence, its gate posts and the sign.
  const pen = toRect(layout.pen), t = layout.fence_thickness / 2, step = layout.fence_post_step;
  const fr: R = { x: pen.x - t, y: pen.y - t, w: pen.w + 2 * t, h: pen.h + 2 * t };
  const pieces: [P, P][] = [];
  const line = (a: P, b: P) => { const n = Math.max(1, Math.round(Math.hypot(b[0] - a[0], b[1] - a[1]) / step)); for (let k = 0; k < n; k++) pieces.push([[a[0] + ((b[0] - a[0]) * k) / n, a[1] + ((b[1] - a[1]) * k) / n], [a[0] + ((b[0] - a[0]) * (k + 1)) / n, a[1] + ((b[1] - a[1]) * (k + 1)) / n]]); };
  for (const row of [fr.y, fr.y + fr.h]) line([fr.x, row], [fr.x + fr.w, row]);
  line([fr.x, fr.y], [fr.x, fr.y + fr.h]);
  line([fr.x + fr.w, fr.y], [fr.x + fr.w, layout.pen_gate_top]);
  line([fr.x + fr.w, layout.pen_gate_bottom], [fr.x + fr.w, fr.y + fr.h]);
  for (const [a, b] of pieces) add(b[1], (L) => parts.fence(L, a, b));
  for (const gy of [layout.pen_gate_top, layout.pen_gate_bottom]) {
    add(gy, (L) => { const s = 7; L.block({ x: pen.x + pen.w + t - s, y: gy - s, w: s * 2, h: s * 2 }, 40 + layout.pen_gate_post_extra, p.wood_light, p.wood_dark, 0, true); });
  }
  const sg: P = [pen.x + pen.w + layout.fence_thickness + 30, layout.pen_gate_bottom + 40];
  add(sg[1], (L) => parts.postSign(L, at(sg[0], sg[1]), "TRAINING"));
}

function glow(L: Layer, pts: P[]): void { void L; void pts; }

function armory(L: Layer, parts: Parts, r: R): void {
  const p = pal();
  L.block(r, PLINTH, p.keep_light, p.keep_stone, 0.5);
  const [fl0, fr0, bl0, br0] = fs(r), up = (q: P): P => [q[0], q[1] - PLINTH], fl = up(fl0), fr = up(fr0), bl = up(bl0), br = up(br0), width = br[0] - bl[0];
  L.woodFace({ x: bl[0], y: bl[1] - ARMORY_H, w: width, h: ARMORY_H }, p.wood_dark);
  L.frame(bl[0], bl[1] - ARMORY_H, width, ARMORY_H, p.ink, 2);
  L.prop("prop_weapon_rack", [bl[0] + width * 0.08 + 30, bl[1] - 2], 0xffffff, 1, 1, 1, false);
  const stand: P = [br[0] - width * 0.2, bl[1] - 2];
  L.prop("prop_armor_stand", stand, 0xffffff, 1, 1, 1, false);
  L.prop("prop_round_shield", [stand[0] + 34, stand[1] - 22], 0xffffff, 1, 1, 1, false);
  // The account's chest in the middle, on the plinth.
  L.chest([(fl[0] + fr[0]) / 2, fl[1] - 14]);
  for (const c of [fl, fr]) L.beam(c, [c[0], c[1] - ARMORY_H], p.wood, 8, "prop_wood_face");
  L.rect(bl[0], bl[1] - ARMORY_H, width, 26, p.ink, 0.35);
  L.shadeFace({ x: bl[0], y: bl[1] - ARMORY_H, w: width, h: ARMORY_H });
  parts.roof(L, r, PLINTH + ARMORY_H, 48, "thatch", 14);
  const mid = (fl[0] + fr[0]) / 2;
  L.fillTex(rectP(mid - 16, fl[1] - ARMORY_H - 1, 32, 18), "prop_cloth", darken(p.health, 0.25), 1.5);
  L.prop("prop_crossed_swords", [mid, fl[1] - ARMORY_H + 16], 0xffffff, 1, 1, 1, false);
  glow(L, [fl, fr]);
}

function bankArt(L: Layer, parts: Parts, r: R): void {
  const p = pal();
  L.block(r, BANK_H, p.keep_light, p.keep_stone, 1.25);
  const [fl, fr] = fs(r), w = fr[0] - fl[0];
  for (let k = 1; k < 6; k++) L.line([fl[0], fl[1] - (BANK_H * k) / 6], [fr[0], fl[1] - (BANK_H * k) / 6], p.ink, 1.5, 0.28);
  for (const x of [fl[0] + 6, fr[0] - 6]) { L.line([x, fl[1]], [x, fl[1] - BANK_H], p.ink, 11); L.line([x, fl[1]], [x, fl[1] - BANK_H], darken(p.bone, 0.1), 8); }
  const win: R = { x: fl[0] + w * 0.14, y: fl[1] - 56, w: w * 0.3, h: 38 };
  L.pl(rectP(win.x, win.y, win.w, win.h), lighten(p.ink, 0.05), 2);
  L.stone("prop_grille", win.x, win.y, win.w, win.h, p.iron);
  L.fillTex(rectP(win.x - 4, win.y + win.h, win.w + 8, 6), "prop_wood_top", p.wood_light, 1.5);
  parts.door(L, [fl[0] + w * 0.76, fl[1]], 32, 48);
  for (const x of [0.57, 0.93]) { const wc: P = [fl[0] + w * x, fl[1] - 50]; parts.window(L, wc, 16, 22, false, false); for (let k = -1; k < 2; k++) L.line([wc[0] + k * 4, wc[1] - 2], [wc[0] + k * 4, wc[1] - 20], p.iron, 1.8); }
  const sc: P = [fr[0] + 10, fl[1] - BANK_H * 0.8];
  L.line([sc[0] - 12, sc[1] - 6], [sc[0] + 24, sc[1] - 8], p.iron, 3);
  L.fillTex(rectP(sc[0] + 6, sc[1] - 4, 34, 26), "prop_wood_top", p.wood_dark, 1.5);
  L.circle(sc[0] + 23, sc[1] + 9, 8, p.grace); L.g.circle(sc[0] + 23, sc[1] + 9, 8).stroke({ color: p.ink, width: 1.5 });
  L.shadeFace({ x: fl[0], y: fl[1] - BANK_H, w, h: BANK_H });
  parts.roof(L, r, BANK_H, 40, "slate", 9);
}

function smithCounter(L: Layer, r: R): void {
  const p = pal();
  L.block(r, 34, darken(p.bone, 0.12), darken(p.bone, 0.42), 0.5);
  const [fl, fr] = fs(r), topY = fl[1] - 34, mid = (fl[0] + fr[0]) / 2, steel = lighten(p.iron, 0.1);
  L.line([fl[0], topY + 3], [fr[0], topY + 3], p.grace, 2);
  L.pl([[mid - 11, topY], [mid - 8, topY - 7], [mid + 8, topY - 7], [mid + 11, topY]], darken(steel, 0.2), 2);
  L.pl([[mid - 5, topY - 7], [mid - 4, topY - 11], [mid + 4, topY - 11], [mid + 5, topY - 7]], darken(steel, 0.1), 2);
  L.pl([[mid - 17, topY - 11], [mid - 17, topY - 15], [mid + 11, topY - 15], [mid + 14, topY - 11]], lighten(steel, 0.12), 2);
  const jewels = [p.grace, 0x8fd3e8, 0xa66cff];
  for (const k of [0, 2]) {
    const x = fl[0] + 20 + ((fr[0] - 20 - fl[0] - 20) * k) / 2, g: P = [x, topY - 6];
    L.circle(g[0], g[1] + 3, 7, p.banner, 0.9);
    L.pl([[g[0], g[1] - 7], [g[0] + 5, g[1] - 2], [g[0] + 3, g[1] + 4], [g[0] - 3, g[1] + 4], [g[0] - 5, g[1] - 2]], jewels[k], 1.2);
  }
}

/** A clock face (hands set from `minutes`), static in the scene (the Courtyard ticks it with the others). */
function dial(L: Layer, parts: Parts, c: P, r: number): void {
  const g = new Graphics();
  L.add(g);
  parts.clock.push({ g, c, r });
  parts.clockFace(g, c, r, 0);
}
function greatClock(L: Layer, parts: Parts, r: R): void {
  const p = pal();
  L.block(r, CLOCK_H, lighten(p.wood_dark, 0.1), p.wood_dark, 0, true);
  const [fl, fr] = fs(r), cx = (fl[0] + fr[0]) / 2, w = fr[0] - fl[0];
  L.pl([[fl[0] - 2, fl[1] - CLOCK_H], [cx, fl[1] - CLOCK_H - 12], [fr[0] + 2, fl[1] - CLOCK_H]], darken(p.wood_dark, 0.15), 2);
  dial(L, parts, [cx, fl[1] - CLOCK_H + w * 0.5], w * 0.36);
  const win: R = { x: fl[0] + w * 0.22, y: fl[1] - CLOCK_H * 0.62, w: w * 0.56, h: CLOCK_H * 0.42 };
  L.rect(win.x, win.y, win.w, win.h, lighten(p.ink, 0.05));
  L.line([cx, win.y + 2], [cx + Math.sin(0.25) * (win.h - 9), win.y + 2 + Math.cos(0.25) * (win.h - 9)], p.grace_dark, 1.5);
  L.circle(cx + Math.sin(0.25) * (win.h - 9), win.y + 2 + Math.cos(0.25) * (win.h - 9), 4, p.grace);
  L.frame(win.x, win.y, win.w, win.h, p.ink, 2);
}
function hourglass(L: Layer, c: P, h: number, run: number): void {
  const p = pal(), w = h * 0.62, X = (x: number, y: number): P => [c[0] + x, c[1] + y];
  L.pl([X(-w, -h + 2), X(w, -h + 2), X(1.5, -1), X(-1.5, -1)], 0x4f6a78, 1);
  L.pl([X(-1.5, 1), X(1.5, 1), X(w, h - 2), X(-w, h - 2)], 0x4f6a78, 1);
  const top = 1 - run;
  if (top > 0.02) { const y = -1 - (h - 3) * top, half = 1.5 + (w - 1.5) * top; L.poly([X(-half, y), X(half, y), X(1.2, -1), X(-1.2, -1)], p.grace); }
  if (run > 0.02) L.poly([X(-w * 0.9, h - 2), X(w * 0.9, h - 2), X(0, h - 2 - (h - 3) * run)], p.grace);
  L.rect(c[0] - w - 3, c[1] - h - 2, 2 * w + 6, 4, p.grace_dark); L.rect(c[0] - w - 3, c[1] + h - 2, 2 * w + 6, 4, p.grace_dark);
}
function timelineCounter(L: Layer, parts: Parts, r: R): void {
  const p = pal();
  L.block(r, 34, p.wood_light, p.wood, 0, true);
  const [fl, fr] = fs(r), topY = fl[1] - 34, mid = (fl[0] + fr[0]) / 2;
  L.pl([[mid - 20, topY - 1], [mid + 20, topY - 1], [mid + 18, topY + 16], [mid, topY + 21], [mid - 18, topY + 16]], darken(0xa66cff, 0.45), 1.2);
  L.circle(mid, topY + 11, 3, p.grace);
  dial(L, parts, [fl[0] + 16, topY - 6], 5);
  const sun: P = [fl[0] + 36, topY - 5];
  L.ellipse(sun[0], sun[1], 8, 6.4, darken(p.bone, 0.15)); L.g.ellipse(sun[0], sun[1], 8, 6.4).stroke({ color: p.ink, width: 1 });
  L.pl([sun, [sun[0] - 1, sun[1] - 9], [sun[0] + 3, sun[1]]], p.grace_dark, 1);
  hourglass(L, [fr[0] - 30, topY - 9], 7, 0.3);
  hourglass(L, [fr[0] - 14, topY - 9], 7, 0.7);
}
function gamblerTable(L: Layer, r: R): void {
  const p = pal();
  L.block(r, 32, p.wood, p.wood_dark, 0, true);
  const [fl, fr, bl, br] = fs(r), up = 32, baize = darken(0x6f9a4a, 0.45);
  L.pl([[fl[0] + 3, fl[1] - up - 2], [bl[0] + 3, bl[1] - up + 2], [br[0] - 3, br[1] - up + 2], [fr[0] - 3, fr[1] - up - 2]], baize, 1.2);
  const top: P = [(fl[0] + fr[0] + bl[0] + br[0]) / 4, (fl[1] + fr[1] + bl[1] + br[1]) / 4 - up];
  for (let k = 0; k < 3; k++) {
    const base: P = [fl[0] + 14 + k * 9, top[1] + 3 - (k % 2) * 4];
    for (let c = 0; c < 2 + ((k * 2) % 3); c++) { L.ellipse(base[0], base[1] - c * 2.2, 4.2, 3.4, p.grace_dark); L.ellipse(base[0], base[1] - c * 2.2, 3.2, 2.6, p.grace); }
  }
  const pips = (face: number): P[] => { const o: P[] = []; if (face % 2 === 1) o.push([0, 0]); if (face >= 2) o.push([-1, -1], [1, 1]); if (face >= 4) o.push([1, -1], [-1, 1]); if (face === 6) o.push([-1, 0], [1, 0]); return o; };
  for (let k = 0; k < 2; k++) {
    const d: P = [top[0] - 4 + k * 13, top[1] + 1 - k * 3];
    L.rect(d[0] - 3.5, d[1] - 3.5, 7, 7, p.bone); L.frame(d[0] - 3.5, d[1] - 3.5, 7, 7, p.ink, 1);
    for (const pp of pips(1 + ((3 + k * 2) * 5 + k * 4) % 6)) L.circle(d[0] + pp[0] * 2, d[1] + pp[1] * 2, 0.9, p.ink);
  }
  for (let k = 0; k < 3; k++) { const c: P = [fr[0] - 30 + k * 8, top[1] + 2 - k * 1.5]; L.pl([[c[0] - 4, c[1] - 3], [c[0] + 4, c[1] - 4], [c[0] + 5, c[1] + 3], [c[0] - 3, c[1] + 4]], darken(0xa66cff, 0.3), 1); L.circle(c[0], c[1], 1.3, p.grace); }
}
function trainerRack(L: Layer, r: R): void {
  const p = pal();
  L.block(r, 30, p.wood_light, p.wood, 0, true);
  const [fl, fr] = fs(r), topY = fl[1] - 30;
  for (let k = 0; k < 3; k++) { const x = fl[0] + 22 + ((fr[0] - 40 - fl[0] - 22) * k) / 2; L.line([x, topY + 2], [x + 6, topY - 26], p.wood_dark, 4); L.line([x - 4, topY - 4], [x + 10, topY - 3], p.iron, 3); }
  const sh: P = [fr[0] - 18, topY - 8];
  L.circle(sh[0], sh[1], 12, p.wood); L.g.circle(sh[0], sh[1], 12).stroke({ color: p.iron, width: 2.5 }); L.circle(sh[0], sh[1], 3.5, p.iron);
}
function wardrobe(L: Layer, r: R): void {
  const p = pal(), cab: R = { x: r.x, y: r.y, w: r.w * 0.68, h: r.h };
  L.block(cab, WARDROBE_H, p.wood_light, p.wood, 0, true);
  const [fl, fr] = fs(cab), mid = (fl[0] + fr[0]) / 2;
  L.line([mid, fl[1] - 8], [mid, fl[1] - WARDROBE_H + 8], p.wood_dark, 3);
  for (const dx of [-9, 9]) L.circle(mid + dx, fl[1] - WARDROBE_H * 0.45, 4, p.iron);
  const m = at(r.x + r.w - 12, r.y + r.h);
  L.rect(m[0] - 17, m[1] - 92, 34, 88, p.wood_dark); L.rect(m[0] - 12, m[1] - 87, 24, 78, darken(p.bone, 0.2));
}
function bookDesk(L: Layer, r: R): void {
  const p = pal(), foot = at(r.x + r.w / 2, r.y + r.h), top: P = [foot[0], foot[1] - BOOK_H];
  L.cast(foot, 20, 40);
  L.rect(foot[0] - 6, foot[1] - BOOK_H, 12, BOOK_H, p.wood_dark); L.rect(foot[0] - 18, foot[1] - 6, 36, 6, p.wood);
  L.poly([[top[0] - 30, top[1] + 4], [top[0] + 30, top[1] + 4], [top[0] + 24, top[1] - 12], [top[0] - 24, top[1] - 12]], p.wood);
  L.poly([[top[0] - 26, top[1]], [top[0] - 1, top[1] + 2], [top[0] - 1, top[1] - 16], [top[0] - 22, top[1] - 18]], p.bone);
  L.poly([[top[0] + 1, top[1] + 2], [top[0] + 26, top[1]], [top[0] + 22, top[1] - 18], [top[0] + 1, top[1] - 16]], darken(p.bone, 0.08));
  for (let k = 0; k < 3; k++) { const y = -12 + k * 4; L.line([top[0] - 20, top[1] + y], [top[0] - 5, top[1] + y + 1], p.wood_dark, 1); L.line([top[0] + 5, top[1] + y + 1], [top[0] + 20, top[1] + y], p.wood_dark, 1); }
  L.polyline([[top[0] - 26, top[1]], [top[0] - 22, top[1] - 18], [top[0], top[1] - 17], [top[0] + 22, top[1] - 18], [top[0] + 26, top[1]]], p.grace, 2);
}
function weaponStand(L: Layer, r: R): void {
  const p = pal(), f = at(r.x + 12, r.y + r.h);
  L.cast(f, 22, 60);
  L.line([f[0] - 16, f[1]], [f[0] - 16, f[1] - 62], p.wood_dark, 4); L.line([f[0] + 16, f[1]], [f[0] + 16, f[1] - 62], p.wood_dark, 4);
  L.line([f[0] - 20, f[1] - 58], [f[0] + 20, f[1] - 58], p.wood, 4);
  L.line([f[0] - 10, f[1] - 54], [f[0] - 10, f[1] - 8], p.wood_dark, 3);
  L.rect(f[0] - 17, f[1] - 60, 14, 10, p.iron);
  L.line([f[0] + 10, f[1] - 56], [f[0] + 10, f[1] - 6], p.wood, 3);
}
function lectern(L: Layer, r: R): void {
  const p = pal();
  L.block(r, LECTERN_H, p.wood_light, p.wood, 0, true);
  const topY = at(r.x + r.w / 2, r.y + r.h)[1] - LECTERN_H, page: P = [at(r.x + r.w / 2, r.y + r.h / 2)[0], topY - 4];
  L.pl([[page[0] - 20, page[1] + 4], [page[0] - 1, page[1] - 4], [page[0] - 1, page[1] + 6], [page[0] - 20, page[1] + 14]], p.bone, 1.2);
  L.pl([[page[0] + 1, page[1] - 4], [page[0] + 20, page[1] + 4], [page[0] + 20, page[1] + 14], [page[0] + 1, page[1] + 6]], darken(p.bone, 0.08), 1.2);
}
