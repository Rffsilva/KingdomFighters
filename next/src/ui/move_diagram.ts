// A weapon move drawn as its job (move_diagram.gd): the fighter from above facing right, the ground the hit covers (a box in front, a cone, a circle all
// around), how far it carries the fighter, a thrown shot, a shove or a pull, a burst per hit and a ring of hyperarmor. Read from the move's data, never
// drawn by hand. SVG, so it scales with its tile. The pose pictures (art/icons/moves/<id>.png) are the Weapon Master's other tile picture.
export const JOBS = ["balanced", "single target", "reach", "mobility", "crowd", "control", "damage over time", "space"] as const;
export type Job = (typeof JOBS)[number];
/** The job colors (ArtStyle: health, mana, parry, timing, barrier, stamina, lock_color, grace_pale). */
export const JOB_COLOR: Record<string, string> = { "single target": "#d4636a", reach: "#6f9fe0", mobility: "#5fd0b0", crowd: "#e8c060", control: "#a66cff", "damage over time": "#8ad07a", space: "#9a8fb0", balanced: "#f6e3a8" };
const BODY = 18, Y_SCALE = 0.8, SHOT_MAX = 220, MOVE_SHOWN = 100, PUSH_SHOWN = 50, MIN_SPAN = 100, HITS_SHOWN = 6;

const isDot = (b: any) => /burn|poison|bleed|wound/.test(String(b?.id ?? "").toLowerCase());
export function jobFromMove(a: any): Job {
  if (!a) return "balanced";
  if (a.area_radius > 0 || a.cone_percent >= 60) return "crowd";
  if (a.move_distance >= 100) return "mobility";
  if (a.push_distance < 0) return "control";
  if (a.hit_status) return isDot(a.hit_status) ? "damage over time" : "control";
  if (a.projectile || a.reach >= 90) return "reach";
  return "balanced";
}
/** The job of a move: its purpose's lead word ("reach: ...") when it has one, else read from the move. */
export function jobOf(purpose: string, a: any): Job {
  const lead = purpose.includes(":") ? purpose.split(":")[0].trim().toLowerCase() : "";
  return (JOBS as readonly string[]).includes(lead) ? (lead as Job) : jobFromMove(a);
}
/** The purpose as one plain sentence ("A slower, harder last hit."). */
export function sentenceOf(purpose: string): string {
  let p = purpose;
  if (p.includes(":") && (JOBS as readonly string[]).includes(p.split(":")[0].trim().toLowerCase())) p = p.slice(p.indexOf(":") + 1).trim();
  if (!p) return "";
  p = p[0].toUpperCase() + p.slice(1);
  return p.endsWith(".") ? p : p + ".";
}
function cone(a: any, normal: number): number {
  if (a.cone_percent !== 0) return Math.max(a.cone_percent, 0);
  return a.area_radius <= 0 && !a.projectile ? normal : 0;
}
const shotRange = (a: any) => (a.projectile ? (a.projectile.speed * a.projectile.lifetime) / 60 : 0);
/** [behind, ahead, side]: the world pixels the picture needs around the fighter's start. */
export function extentOf(a: any, normalCone = 100): [number, number, number] {
  if (!a) return [BODY, BODY, BODY];
  const carry = a.move_distance >= MOVE_SHOWN ? Math.max(a.move_distance, 0) : 0;
  let ahead = carry + BODY + a.reach, behind = BODY, side = a.half_width;
  const c = cone(a, normalCone);
  if (c > 0) side = Math.max(side, (a.reach * c) / 100);
  if (a.area_radius > 0) { ahead = Math.max(ahead, carry + BODY + a.area_radius); behind = Math.max(behind, BODY + a.area_radius - carry); side = Math.max(side, BODY + a.area_radius); }
  if (a.projectile) ahead = Math.max(ahead, carry + BODY + Math.min(shotRange(a), SHOT_MAX));
  if (a.push_distance >= PUSH_SHOWN) ahead += a.push_distance * 0.5;
  return [behind, ahead, side];
}
/** What tells two moves of one job apart: hits, startup, hyperarmor, reach, carry. */
export function marksOf(a: any) {
  if (!a) return { hits: 1, startup: 0, armor: 0, reach: 0, carry: 0 };
  let hits = 1;
  if (a.rehit_interval > 0) hits = Math.max(1, Math.min(HITS_SHOWN, 1 + Math.floor(Math.max(a.active - 1, 0) / a.rehit_interval)));
  return { hits, startup: a.startup, armor: a.hyperarmor_percent, reach: a.reach, carry: a.move_distance >= MOVE_SHOWN ? a.move_distance : 0 };
}

const NS = "http://www.w3.org/2000/svg";
function el(tag: string, attrs: Record<string, any>, ...kids: Node[]): SVGElement {
  const e = document.createElementNS(NS, tag);
  for (const [k, v] of Object.entries(attrs)) e.setAttribute(k, String(v));
  for (const k of kids) e.append(k);
  return e as SVGElement;
}
const star = (cx: number, cy: number, r: number, fill: string) => {
  const pts: string[] = [];
  for (let k = 0; k < 8; k++) { const rr = k % 2 === 0 ? r : r * 0.4, ang = (Math.PI * k) / 4 - Math.PI / 2; pts.push(`${(cx + Math.cos(ang) * rr).toFixed(1)},${(cy + Math.sin(ang) * rr).toFixed(1)}`); }
  return el("polygon", { points: pts.join(" "), fill });
};

/** The move as an SVG picture (100 x 100 units): `normalCone` is the sim config's normal cone, `dim` fades a move that is not available. */
export function moveDiagram(a: any, job: string, normalCone = 100, dim = false): SVGElement {
  const S = 100, e = extentOf(a, normalCone), span = Math.max(e[0] + e[1], e[2] * 2 * Y_SCALE * 1.1, MIN_SPAN), k = (S * 0.84) / span;
  const tint = JOB_COLOR[job] ?? "#f6e3a8", fade = dim ? 0.45 : 1;
  const carry = a.move_distance >= MOVE_SHOWN ? a.move_distance : 0;
  const width = (e[0] + e[1]) * k, ox = (S - width) / 2 + e[0] * k, oy = S / 2;
  const ax = ox + carry * k;
  const P = (x: number, y: number) => `${(ax + x * k).toFixed(1)},${(oy + y * k * Y_SCALE).toFixed(1)}`;
  const g = el("g", { opacity: fade });
  const svg = el("svg", { viewBox: `0 0 ${S} ${S}`, class: "mv-dia", role: "img", "aria-label": `${job}: reach ${a.reach}` }, g);
  const fill = "#e8b84a38";
  if (a.area_radius > 0) g.append(el("ellipse", { cx: ax, cy: oy, rx: (BODY + a.area_radius) * k, ry: (BODY + a.area_radius) * k * Y_SCALE, fill, stroke: tint, "stroke-width": 1.6 }));
  if (a.reach > 0 && a.area_radius <= 0) {
    const near = BODY, far = BODY + a.reach, hw = a.half_width, c = cone(a, normalCone), spread = c > 0 ? Math.max(hw, (a.reach * c) / 100) : hw;
    g.append(el("polygon", { points: [P(near, -hw), P(far, -spread), P(far, spread), P(near, hw)].join(" "), fill, stroke: tint, "stroke-width": 1.6 }));
  }
  if (a.projectile) {
    const x0 = ax + (BODY + 6) * k, x1 = ax + (BODY + Math.min(shotRange(a), SHOT_MAX)) * k;
    g.append(el("line", { x1: x0, y1: oy, x2: x1, y2: oy, stroke: tint, "stroke-width": 1.6, "stroke-dasharray": "1.5 3", "stroke-linecap": "round" }), el("polygon", { points: `${x1 + 5},${oy} ${x1},${oy - 3.5} ${x1},${oy + 3.5}`, fill: tint }));
  }
  if (carry > 0) {
    g.append(el("circle", { cx: ox, cy: oy, r: BODY * k, fill: "#ecdfc447", stroke: "#ecdfc466" }),
      el("line", { x1: ox + BODY * k + 2, y1: oy, x2: ax - BODY * k - 3, y2: oy, stroke: "#5fd0b0", "stroke-width": 2.4, "stroke-dasharray": "4 3" }), el("polygon", { points: `${ax - BODY * k},${oy} ${ax - BODY * k - 6},${oy - 4} ${ax - BODY * k - 6},${oy + 4}`, fill: "#5fd0b0" }));
  }
  const marks = marksOf(a), burst = S * (0.035 + Math.max(0.2, Math.min(1.4, a.damage_percent / 300)) * 0.07);
  if (a.area_radius <= 0 && a.reach > 0) {
    if (marks.hits <= 1) { const [x, y] = P(BODY + a.reach * 0.6, 0).split(",").map(Number); g.append(star(x, y, burst, "#f6e3a8")); }
    else for (let i = 0; i < marks.hits; i++) { const t = i / (marks.hits - 1), [x, y] = P(BODY + a.reach * (0.25 + 0.65 * t), 0).split(",").map(Number); g.append(star(x, y, burst * 0.62, "#f6e3a8")); }
  }
  if (a.push_distance < 0 || a.push_distance >= PUSH_SHOWN) {
    const [tx, ty] = P(BODY + a.reach + 6, a.half_width + 10).split(",").map(Number), len = S * 0.2, dir = a.push_distance < 0 ? -1 : 1, sx = dir > 0 ? tx - len : tx, ex = sx + dir * len;
    g.append(el("line", { x1: sx, y1: ty, x2: ex, y2: ty, stroke: "#1a1418", "stroke-width": 4 }), el("line", { x1: sx, y1: ty, x2: ex, y2: ty, stroke: "#a66cff", "stroke-width": 2.4 }), el("polygon", { points: `${ex + dir * 6},${ty} ${ex},${ty - 4} ${ex},${ty + 4}`, fill: "#a66cff" }));
  }
  g.append(el("ellipse", { cx: ax, cy: oy, rx: BODY * k, ry: BODY * k * Y_SCALE, fill: "#ecdfc4", stroke: "#1a1418", "stroke-width": 1.2 }), el("circle", { cx: ax + BODY * k * 0.5, cy: oy, r: BODY * k * 0.2, fill: "#1a1418" }));
  if (marks.armor > 0) g.append(el("ellipse", { cx: ax, cy: oy, rx: Math.max(BODY * k, S * 0.07) * 1.55, ry: Math.max(BODY * k, S * 0.07) * 1.55 * Y_SCALE, fill: "none", stroke: "#5fd0b0", "stroke-width": Math.max(2.5, S * 0.035) * (1 + marks.armor / 100) }));
  if (a.area_radius > 0) g.append(star(ax, oy - BODY * k * 0.2, burst * 0.9, "#f6e3a8"));
  // The startup as a bar along the bottom (40 frames fill it).
  g.append(el("rect", { x: 8, y: S - 9, width: S - 16, height: 3, rx: 1.5, fill: "#0006" }), el("rect", { x: 8, y: S - 9, width: (S - 16) * Math.min(1, a.startup / 40), height: 3, rx: 1.5, fill: tint }));
  return svg;
}
