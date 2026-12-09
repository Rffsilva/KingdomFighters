// Recolors a grey Skill glyph with an element's colors on the CPU (port of SkillIcons._recolor: the darkest grey becomes a
// near-black of the glow, the mid greys the glow, white the core) and lays the corner marks over it. Results are cached by key,
// so a hundred Skills of one glyph and element cost one canvas. Needs the glyph textures loaded: until they are, `get` returns
// null and starts nothing; call again next frame.
import { Texture } from "pixi.js";
import type { AssetStore } from "./assets";
import { RARITY_COLORS } from "./palette";
import type { SkillIconSpec } from "./icons";

const SIZE = 96;
const MARK = 34;
const hex = (c: number) => [(c >> 16) & 255, (c >> 8) & 255, c & 255];
const mix = (a: number[], b: number[], t: number) => a.map((v, i) => v + (b[i] - v) * t);

function frameCanvas(t: Texture, size: number): HTMLCanvasElement | null {
  const res: any = t.source?.resource;
  if (!res || t.width < 2) return null;
  const c = document.createElement("canvas");
  c.width = c.height = size;
  const g = c.getContext("2d", { willReadFrequently: true })!;
  const k = t.source.resolution || 1;
  const f = t.frame;
  // Keep the aspect: the glyphs are square, marks too.
  // An atlas frame (the built game) is trimmed of its transparent margin: the glyph keeps its place and size on the picture's own canvas.
  const ow = t.orig?.width || f.width, oh = t.orig?.height || f.height, tx = t.trim ? t.trim.x : 0, ty = t.trim ? t.trim.y : 0;
  g.drawImage(res, f.x * k, f.y * k, f.width * k, f.height * k, (tx / ow) * size, (ty / oh) * size, (f.width / ow) * size, (f.height / oh) * size);
  return c;
}

export class IconCache {
  private done = new Map<string, Texture>();
  constructor(private assets: AssetStore) {}

  /** The finished icon texture of a Skill, or null while its pictures load. `small` drops the stat mark (the HUD's size). */
  skill(spec: SkillIconSpec, small = true): Texture | null {
    const key = spec.key + (small ? "|s" : "");
    const have = this.done.get(key);
    if (have) return have;
    const glyph = this.assets.tex(spec.glyph);
    const g = frameCanvas(glyph, SIZE);
    if (!g) return null;
    const ctx = g.getContext("2d", { willReadFrequently: true })!;
    const img = ctx.getImageData(0, 0, SIZE, SIZE);
    const glow = hex(spec.colors[0]), core = hex(spec.colors[1]);
    const dark = glow.map((v) => v * 0.2);
    const ramp: number[][] = [];
    for (let v = 0; v < 256; v++) {
      const l = Math.min(1, v / 255 / 0.7);
      ramp.push(l < 0.5 ? mix(dark, glow, l / 0.5) : mix(glow, core, (l - 0.5) / 0.5));
    }
    const d = img.data;
    for (let i = 0; i < d.length; i += 4) {
      if (d[i + 3] === 0) continue;
      const c = ramp[Math.round(d[i] * 0.299 + d[i + 1] * 0.587 + d[i + 2] * 0.114)];
      d[i] = c[0]; d[i + 1] = c[1]; d[i + 2] = c[2];
    }
    ctx.putImageData(img, 0, 0);
    // Marks wait for their pictures too: draw those that are ready now, and do not cache until all are.
    let ready = true;
    const lay = (name: string | undefined, cx: number, cy: number, size: number) => {
      if (!name) return;
      const m = frameCanvas(this.assets.tex(name), size);
      if (!m) { ready = false; return; }
      ctx.fillStyle = "#141414";
      ctx.beginPath(); ctx.arc(cx, cy, size / 2 + 2, 0, Math.PI * 2); ctx.fill();
      ctx.drawImage(m, cx - size / 2, cy - size / 2);
    };
    if (small) lay(spec.statusMark, 70, 70, 52);
    else { lay(spec.statusMark, 94 - 17, 94 - 17, MARK); lay(spec.statMark, 94 - 17, 19, MARK); }
    const t = Texture.from(g);
    if (ready) this.done.set(key, t);
    return t;
  }
}

/** The frame color of a Super: gold for a Special, pale for a Super, red for a big one. */
export const SKILL_FRAME = [0x8c6a2c, 0xf6e3a8, 0xdb332e] as const;
export const rarityFrame = (r: number): number => RARITY_COLORS[Math.max(0, Math.min(3, r))];
