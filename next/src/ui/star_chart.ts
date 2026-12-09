// A Skill's star chart (star_chart.gd): one spoke per axis scored 0 to 10, filled as a star. Scores from data/skill_charts.json.
import "./m1.css";
import "./review_a.css";
const NS = "http://www.w3.org/2000/svg";
/** Axes in drawing order, clockwise from the top, and their labels. */
export const AXES = ["dmg", "cast", "rng", "area", "hs", "dur", "disp", "util", "poise"];
export const AXIS_LABELS: Record<string, string> = { dmg: "Dmg", cast: "Cast", rng: "Range", area: "Area", hs: "Hitstun", dur: "Duration", disp: "Push", util: "Utility", poise: "Poise" };
const MAX = 10;
const el = (tag: string, a: Record<string, string | number>) => { const e = document.createElementNS(NS, tag); for (const [k, v] of Object.entries(a)) e.setAttribute(k, String(v)); return e; };

/** The axes drawn for a set of scores (the ones it has), in order. */
export const axesOf = (scores: Record<string, number>) => AXES.filter((a) => a in scores);

export function starChart(scores: Record<string, number>): SVGElement | null {
  const axes = axesOf(scores);
  if (axes.length < 3) return null;
  const W = 280, H = 170, cx = W / 2, cy = H / 2, r = Math.min(W / 2 - 84, H / 2 - 24);
  const dir = (i: number) => [Math.sin((Math.PI * 2 * i) / axes.length), -Math.cos((Math.PI * 2 * i) / axes.length)];
  const pt = (i: number, k: number) => `${(cx + dir(i)[0] * r * k).toFixed(1)},${(cy + dir(i)[1] * r * k).toFixed(1)}`;
  const svg = el("svg", { viewBox: `0 0 ${W} ${H}`, class: "star", role: "img", "aria-label": axes.map((a) => `${AXIS_LABELS[a]} ${scores[a]}`).join(", ") });
  for (const ring of [0.5, 1]) svg.append(el("polygon", { points: axes.map((_, i) => pt(i, ring)).join(" "), fill: "none", stroke: "#302935", "stroke-width": 1 }));
  axes.forEach((_, i) => svg.append(el("line", { x1: cx, y1: cy, x2: pt(i, 1).split(",")[0], y2: pt(i, 1).split(",")[1], stroke: "#302935" })));
  svg.append(el("polygon", { points: axes.map((a, i) => pt(i, Math.max(0, Math.min(MAX, scores[a])) / MAX)).join(" "), fill: "#e8b84a59", stroke: "#e8b84a", "stroke-width": 2 }));
  axes.forEach((a, i) => { const [dx, dy] = dir(i); const t = el("text", { x: cx + dx * (r + 8), y: cy + dy * (r + 8) + 4, "text-anchor": dx > 0.3 ? "start" : dx < -0.3 ? "end" : "middle", "font-size": 11.5, fill: "#ecdfc4", "font-family": "system-ui" }); t.textContent = `${AXIS_LABELS[a]} ${scores[a]}`; svg.append(t); });
  return svg as unknown as SVGElement;
}
