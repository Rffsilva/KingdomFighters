// A bow's string and nocked arrow (port of character_painter.gd _tips_of and _draw_bow_string): the string runs from the stave's two
// tips (the topmost and lowest opaque rows of the weapon art, centered on it) through the nock, which the drawing hand pulls back.
import { Graphics, type Texture } from "pixi.js";

type Tips = [number, number][];
const cache = new WeakMap<Texture, Tips>();

/** The stave's two tips in art px, centered on the texture (empty when the pixels cannot be read). */
export function bowTips(tex: Texture): Tips {
  const hit = cache.get(tex);
  if (hit) return hit;
  let tips: Tips = [];
  try {
    const res = tex.source.resource as CanvasImageSource | undefined;
    const fr = tex.frame;
    const sx = (tex.source.pixelWidth || fr.width) / (tex.source.width || fr.width);
    const w = Math.round(fr.width * sx), h = Math.round(fr.height * sx);
    if (res && w > 0 && h > 0) {
      const c = document.createElement("canvas");
      c.width = w; c.height = h;
      const ctx = c.getContext("2d", { willReadFrequently: true })!;
      ctx.drawImage(res, Math.round(fr.x * sx), Math.round(fr.y * sx), w, h, 0, 0, w, h);
      const px = ctx.getImageData(0, 0, w, h).data;
      for (const top of [true, false]) {
        for (let k = 0; k < h; k++) {
          const y = top ? k : h - 1 - k;
          let sum = 0, n = 0;
          for (let x = 0; x < w; x++) if (px[(y * w + x) * 4 + 3] > 76) { sum += x; n++; }
          if (n > 0) { tips.push([sum / n + 0.5 - w / 2, y + 0.5 - h / 2]); break; }
        }
      }
    }
  } catch { tips = []; }
  if (tex.label !== "EMPTY" && tex.width > 1) cache.set(tex, tips);
  return tips;
}

export interface BowDraw {
  tex: Texture;
  /** The bow's transform: where its center is, its turn and its scale. */
  at: [number, number];
  angle: number;
  scale: number;
  /** The drawing hand, in the same space as `at`. */
  hand: [number, number];
  pull: number;
  /** -1 none, else 0..1 flight. */
  arrow: number;
  color: number;
  width: number;
  arrowColor: number;
  arrowHead: number;
  arrowLength: number;
  arrowFly: number;
}

export function drawBowString(g: Graphics, b: BowDraw): void {
  g.clear();
  const tips = bowTips(b.tex);
  if (tips.length < 2) return;
  const c = Math.cos(b.angle), s = Math.sin(b.angle);
  const xf = (p: [number, number]): [number, number] => [b.at[0] + (p[0] * c - p[1] * s) * b.scale, b.at[1] + (p[0] * s + p[1] * c) * b.scale];
  const a = xf(tips[0]), e = xf(tips[1]);
  const mid: [number, number] = [(a[0] + e[0]) / 2, (a[1] + e[1]) / 2];
  const nock: [number, number] = [mid[0] + (b.hand[0] - mid[0]) * b.pull, mid[1] + (b.hand[1] - mid[1]) * b.pull];
  g.moveTo(a[0], a[1]).lineTo(nock[0], nock[1]).lineTo(e[0], e[1]).stroke({ width: b.width, color: b.color });
  if (b.arrow < 0) return;
  let ax = b.at[0] - nock[0], ay = b.at[1] - nock[1];
  const len = Math.hypot(ax, ay);
  if (len < 1) return;
  ax /= len; ay /= len;
  const tail: [number, number] = [nock[0] + ax * b.arrowFly * b.arrow, nock[1] + ay * b.arrowFly * b.arrow];
  const head: [number, number] = [tail[0] + ax * b.arrowLength, tail[1] + ay * b.arrowLength];
  g.moveTo(tail[0], tail[1]).lineTo(head[0], head[1]).stroke({ width: 1.4, color: b.arrowColor });
  const sx = -ay * 1.8, sy = ax * 1.8;
  g.poly([head[0] + ax * 3.5, head[1] + ay * 3.5, head[0] + sx, head[1] + sy, head[0] - sx, head[1] - sy]).fill(b.arrowHead);
}
