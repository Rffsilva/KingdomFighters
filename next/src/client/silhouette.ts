// A white silhouette of a texture (its alpha kept, every color white), cached: the rim light tints it flat (rig rim_color).
import { Texture } from "pixi.js";

const cache = new WeakMap<Texture, Texture>();

export function silhouette(tex: Texture): Texture | null {
  if (tex === Texture.EMPTY || tex.width <= 1 || tex.label === "EMPTY") return null;
  const hit = cache.get(tex);
  if (hit) return hit;
  try {
    const res = tex.source.resource as CanvasImageSource | undefined;
    if (!res) return null;
    const fr = tex.frame;
    const sx = (tex.source.pixelWidth || fr.width) / (tex.source.width || fr.width);
    const w = Math.max(1, Math.round(fr.width * sx)), h = Math.max(1, Math.round(fr.height * sx));
    const c = document.createElement("canvas");
    c.width = w; c.height = h;
    const ctx = c.getContext("2d")!;
    ctx.drawImage(res, Math.round(fr.x * sx), Math.round(fr.y * sx), w, h, 0, 0, w, h);
    ctx.globalCompositeOperation = "source-in";
    ctx.fillStyle = "#fff";
    ctx.fillRect(0, 0, w, h);
    const out = Texture.from(c);
    out.source.scaleMode = "linear";
    cache.set(tex, out);
    return out;
  } catch { return null; }
}
