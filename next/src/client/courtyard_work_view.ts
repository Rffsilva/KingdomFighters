// The working picture at a courtyard yard, ported from WorkMode.draw (work_mode.gd): the closing ring over the head with its clean
// window, a plate under the feet (the yard's pay line and the trade's level bar) and the floats that rise and fade. A smaller version:
// the plate shows the pay as one line (no good icon or friend heads). View-side only: it reads the WorkSession, never writes it.
import { Container, Graphics, Text } from "pixi.js";
import { pal } from "./courtyard_kit";
import { Y_SCALE } from "./style";
import { FLOAT_TICKS, MISS_TICKS, STROKE_TICKS, WINDOW_CLOSE, WINDOW_OPEN, type WorkSession } from "../modes/work";

export const RING_START = 50, RING_END = 16, FLOAT_RISE = 54;
/** The closing ring's radius `t` ticks into a stroke (WorkMode.ring_radius). */
export const ringRadius = (t: number): number => RING_START + (RING_END - RING_START) * Math.min(1, Math.max(0, t / STROKE_TICKS));
/** The float's rise and alpha at `age` ticks (WorkMode.draw). */
export function floatLook(age: number): { rise: number; alpha: number } {
  const t = age / FLOAT_TICKS;
  return { rise: FLOAT_RISE * t, alpha: 1 - Math.max(0, (t - 0.6) / 0.4) };
}

/** What the page's mode sets each step: the session and where its worker stands (courtyard px). */
export const workView: { session: WorkSession | null; at: { x: number; y: number } | null } = { session: null, at: null };

/** The overlay node (drawn above everything) and its per-frame update. */
export function workOverlay(): { node: Container; tick(): void } {
  const node = new Container(), g = new Graphics(), plateText = new Text({ text: "", style: { fontFamily: "Inter, sans-serif", fontSize: 15, fill: pal().bone } });
  const lv = new Text({ text: "", style: { fontFamily: "Inter, sans-serif", fontSize: 13, fill: pal().grace_pale } });
  const floats: Text[] = [];
  node.addChild(g, plateText, lv);
  let cached = { yard: "", strokes: -1, line: "", level: 0, frac: 0 };
  const tick = () => {
    g.clear(); plateText.visible = lv.visible = false;
    const w = workView.session, at = workView.at, p = pal();
    for (const f of floats) f.visible = false;
    if (!w || !at || (!w.active && !w.floats.length)) return;
    const cx = at.x, cy = at.y * Y_SCALE - 70, fx = at.x, fy = at.y * Y_SCALE;
    if (w.active) {
      g.circle(cx, cy, RING_START + 6).fill({ color: p.ink, alpha: 0.35 });
      const near = ringRadius(WINDOW_CLOSE), far = ringRadius(WINDOW_OPEN), lit = w.inWindow() || w.clean;
      g.circle(cx, cy, (near + far) / 2).stroke({ color: lit ? p.grace_pale : p.grace, alpha: lit ? 1 : 0.7, width: far - near + 2 });
      g.circle(cx, cy, ringRadius(w.tick)).stroke({ color: p.bone, alpha: 0.95, width: 3 });
      if (w.miss > 0) g.circle(cx, cy, RING_START + 3).stroke({ color: p.health, alpha: w.miss / MISS_TICKS, width: 3 });
      if (w.clean) g.circle(cx, cy, 6).fill({ color: p.grace_pale });
      // The plate: what the yard pays and the trade's level, refreshed once a stroke (the desk reads the Kingdom's numbers).
      if (cached.yard !== w.yard || cached.strokes !== w.strokes) {
        const trade = w.desk.trade(w.yard), pr = w.desk.progress(trade);
        cached = { yard: w.yard, strokes: w.strokes, line: w.desk.plate(w.yard).split("\n")[0], level: w.desk.level(trade), frac: pr[1] > 0 ? Math.min(1, pr[0] / pr[1]) : 0 };
      }
      const x0 = fx - 110, y0 = fy + 6;
      g.rect(x0, y0, 220, 46).fill({ color: p.ink, alpha: 0.85 }).stroke({ color: p.grace_dark, width: 2 });
      g.rect(x0 + 10, y0 + 30, 150, 8).fill({ color: p.ink }).stroke({ color: p.grace_dark, width: 1 });
      g.rect(x0 + 10, y0 + 30, 150 * cached.frac, 8).fill({ color: p.grace });
      plateText.text = cached.line; plateText.position.set(x0 + 10, y0 + 6); plateText.style.wordWrap = true; plateText.style.wordWrapWidth = 200; plateText.visible = true;
      lv.text = `Lv ${cached.level}`; lv.position.set(x0 + 168, y0 + 26); lv.visible = true;
    }
    w.floats.forEach((f, i) => {
      const t = (floats[i] ??= node.addChild(new Text({ text: "", style: { fontFamily: "Cinzel, Georgia, serif", fontSize: 18, fontWeight: "700", fill: p.grace_pale, stroke: { color: p.ink, width: 4 } } })));
      const look = floatLook(f.age);
      t.text = f.text; t.anchor.set(0.5, 1); t.position.set(cx, cy - 20 - look.rise); t.alpha = look.alpha; t.visible = true;
    });
  };
  return { node, tick };
}
