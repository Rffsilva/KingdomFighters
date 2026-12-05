// The ground a scene stands on: the floor tiles, walls with a lit top face, props, one light with soft cast shadows, and the
// light overlay (ambient darkness with pools cut out around lights). Everything is drawn from an AreaView/PropView; the sim is not touched.
import { Container, Graphics, RenderTexture, Sprite, Texture, type Application } from "pixi.js";
import type { AssetStore } from "./assets";
import type { AreaView, FighterView, GroundView, PropView } from "./contract";
import { toScreenX, toScreenY } from "./iso";
import { ART_SCALE, STYLE, Y_SCALE } from "./style";

/** Soft round gradient (white center to transparent), made once on a canvas. */
function radialTexture(size: number, stops: [number, string][]): Texture {
  const c = document.createElement("canvas");
  c.width = c.height = size;
  const g = c.getContext("2d")!;
  const grad = g.createRadialGradient(size / 2, size / 2, 0, size / 2, size / 2, size / 2);
  for (const [t, col] of stops) grad.addColorStop(t, col);
  g.fillStyle = grad;
  g.fillRect(0, 0, size, size);
  return Texture.from(c);
}

const hash2 = (x: number, y: number) => {
  let h = (x * 374761393 + y * 668265263) | 0;
  h = (h ^ (h >>> 13)) * 1274126177;
  return ((h ^ (h >>> 16)) >>> 0) / 4294967295;
};

export class World {
  readonly floor = new Container();
  readonly shadows = new Container();
  readonly props = new Container(); // props and fighters share depth sorting: the renderer puts both in `things`
  readonly lightOverlay = new Sprite();
  private lightTex: RenderTexture | null = null;
  private lightLayer = new Container();
  private darkness = new Graphics();
  private glowTex = radialTexture(256, [[0, "rgba(255,255,255,1)"], [0.5, "rgba(255,255,255,0.55)"], [1, "rgba(255,255,255,0)"]]);
  private shadowTex = radialTexture(128, [[0, "rgba(0,0,0,0.9)"], [0.65, "rgba(0,0,0,0.5)"], [1, "rgba(0,0,0,0)"]]);
  private shadowSprites: Sprite[] = [];
  private lightSprites: Sprite[] = [];
  private area: AreaView | null = null;
  private areaKey = "";
  private propSprites = new Map<number, Sprite>();
  /** Floor tiles whose texture had not arrived when they were laid; filled in as it loads. */
  private waiting: [Sprite, string][] = [];
  /** The cell-by-cell floor (`AreaView.ground`): chunks of CHUNK x CHUNK cells, built when the camera nears them. */
  private groundLayer = new Container();
  private ground: GroundView | null = null;
  private chunks = new Map<string, { box: Container; waiting: [Sprite, string][] }>();
  private static readonly CHUNK = 16;
  ambient = 1;

  constructor(private app: Application, private assets: AssetStore) {
    this.lightLayer.addChild(this.darkness);
    this.lightOverlay.blendMode = "multiply";
  }

  /** Builds the floor and walls when the area changes. */
  setArea(area: AreaView): void {
    const key = area.key ?? JSON.stringify([area.halfWidth, area.halfHeight, area.theme, area.floorTiles, area.floorTint, area.walls]);
    this.area = area;
    this.ambient = area.ambient;
    if (key === this.areaKey) return;
    this.areaKey = key;
    this.floor.removeChildren().forEach((c) => c.destroy());
    this.waiting = [];
    this.groundLayer = new Container();
    this.chunks.clear();
    this.ground = area.ground ?? null;
    if (area.ground) this.floor.addChild(this.groundLayer);
    const tileW = 192 * ART_SCALE; // 64
    const tileH = tileW * Y_SCALE;
    const hw = area.halfWidth, hh = area.halfHeight * Y_SCALE;
    const cols = Math.ceil((hw * 2) / tileW) + 4, rows = Math.ceil((hh * 2) / tileH) + 4;
    const tiles = area.floorTiles.length ? area.floorTiles : ["terrain/floor_0"];
    const grid = new Container();
    for (let r = 0; r < (area.ground ? 0 : rows); r++) {
      for (let c = 0; c < cols; c++) {
        const t = tiles[Math.floor(hash2(c, r) * tiles.length) % tiles.length];
        const s = new Sprite({ texture: this.assets.tex(t), tint: area.floorTint });
        s.scale.set(ART_SCALE, ART_SCALE * Y_SCALE);
        s.position.set(-hw - 2 * tileW + c * tileW, -hh - 2 * tileH + r * tileH);
        // A touch of per-tile variation so the repeat never shows.
        const v = 0.9 + hash2(c + 91, r + 17) * 0.14;
        s.tint = mulTint(area.floorTint, v);
        if (s.texture === Texture.EMPTY) this.waiting.push([s, t]);
        grid.addChild(s);
      }
    }
    this.floor.addChild(grid);
    // The edge: a dark void past the playable rectangle, as a vignette frame.
    const edge = new Graphics();
    const m = 3000;
    edge.rect(-hw - m, -hh - m, 2 * hw + 2 * m, m).rect(-hw - m, hh, 2 * hw + 2 * m, m).rect(-hw - m, -hh, m, 2 * hh).rect(hw, -hh, m, 2 * hh).fill(STYLE.voidColor);
    this.floor.addChild(edge);
    // Walls: a lit top face and two shaded sides, then the cast shadow beside them.
    for (const w of area.walls) {
      const g = new Graphics();
      const x = w.x, y = w.y * Y_SCALE, ww = w.w, hgt = w.h * Y_SCALE, up = w.height;
      g.rect(x, y - up, ww, hgt).fill(STYLE.stoneLight); // top
      g.rect(x, y + hgt - up, ww, up).fill(STYLE.stone); // front face
      g.rect(x + ww, y - up + 4, up * 0.35, hgt + up - 4).fill({ color: STYLE.ink, alpha: 0.35 }); // cast shadow
      g.rect(x, y + hgt - up, ww, 3).fill({ color: 0xffffff, alpha: 0.06 });
      g.rect(x, y - up, ww, hgt + up).stroke({ color: STYLE.ink, width: 2, alpha: 0.9 });
      this.floor.addChild(g);
    }
  }

  /** Lays the chunks of the cell floor the camera sees (screen-plane px, as the camera) and drops the far ones. */
  cullGround(camX: number, camY: number, halfW: number, halfH: number): void {
    const g = this.ground;
    if (!g) return;
    const C = World.CHUNK, size = g.cell * C; // chunk size in world px
    const x0 = Math.floor((camX - halfW - 80) / size), x1 = Math.floor((camX + halfW + 80) / size);
    const y0 = Math.floor((camY - halfH - 80) / (size * Y_SCALE)), y1 = Math.floor((camY + halfH + 80) / (size * Y_SCALE));
    const want = new Set<string>();
    for (let cy = y0; cy <= y1; cy++) for (let cx = x0; cx <= x1; cx++) {
      const k = `${cx},${cy}`;
      want.add(k);
      if (this.chunks.has(k)) continue;
      const box = new Container();
      const waiting: [Sprite, string][] = [];
      for (let j = 0; j < C; j++) for (let i = 0; i < C; i++) {
        const gx = cx * C + i, gy = cy * C + j;
        const { tex, tint } = g.at(gx, gy);
        const s = new Sprite({ texture: this.assets.tex(tex), tint });
        s.scale.set(g.cell / 192, (g.cell / 192) * Y_SCALE);
        s.position.set(gx * g.cell, gy * g.cell * Y_SCALE);
        if (s.texture === Texture.EMPTY) waiting.push([s, tex]);
        box.addChild(s);
      }
      if (g.clutter) for (let j = 0; j < C; j++) for (let i = 0; i < C; i++) {
        const gx = cx * C + i, gy = cy * C + j;
        for (const c of g.clutter(gx, gy)) {
          const s = new Sprite({ texture: this.assets.tex(c.tex), tint: c.tint, anchor: { x: c.anchor[0], y: c.anchor[1] } });
          s.scale.set(ART_SCALE * c.scale, ART_SCALE * c.scale * Y_SCALE * 1.25);
          s.position.set(gx * g.cell + c.dx, (gy * g.cell + c.dy) * Y_SCALE);
          if (s.texture === Texture.EMPTY) waiting.push([s, c.tex]);
          box.addChild(s);
        }
      }
      this.groundLayer.addChild(box);
      this.chunks.set(k, { box, waiting });
    }
    for (const [k, c] of this.chunks) {
      const [cx, cy] = k.split(",").map(Number);
      if (!want.has(k) && (cx < x0 - 2 || cx > x1 + 2 || cy < y0 - 2 || cy > y1 + 2)) { c.box.destroy({ children: true }); this.chunks.delete(k); continue; }
      if (c.waiting.length) c.waiting = c.waiting.filter(([s, name]) => { const t = this.assets.tex(name); if (t === Texture.EMPTY) return true; s.texture = t; return false; });
    }
  }

  /** Gives late-loading floor tiles their texture. */
  refreshFloor(): void {
    if (!this.waiting.length) return;
    this.waiting = this.waiting.filter(([s, name]) => {
      const t = this.assets.tex(name);
      if (t === Texture.EMPTY) return true;
      s.texture = t;
      return false;
    });
  }

  /** Update props (static scenery sorted with fighters). Returns the sprites so the renderer can sort them. */
  syncProps(list: PropView[], into: Container): void {
    const seen = new Set<number>();
    for (const p of list) {
      seen.add(p.id);
      let s = this.propSprites.get(p.id);
      if (!s) {
        s = new Sprite({ anchor: { x: p.anchor?.[0] ?? 0.5, y: p.anchor?.[1] ?? 0.9 } });
        this.propSprites.set(p.id, s);
        into.addChild(s);
      }
      s.texture = this.assets.tex(p.texture);
      s.tint = p.tint ?? 0xffffff;
      const sc = (p.scale ?? 1) * ART_SCALE;
      s.scale.set(sc, sc);
      s.position.set(p.x / 100, (p.y / 100) * Y_SCALE);
      s.zIndex = s.y;
    }
    for (const [id, s] of this.propSprites) if (!seen.has(id)) { s.destroy(); this.propSprites.delete(id); }
  }

  /** Soft cast shadows along the one light's direction, plus a contact blob under every fighter. */
  syncShadows(fighters: FighterView[], props: PropView[]): void {
    const spots: { x: number; y: number; r: number; a: number; cast: boolean; h: number }[] = [];
    for (const f of fighters) {
      if (f.flags.ko) continue;
      spots.push({ x: f.x / 100, y: (f.y / 100) * Y_SCALE, r: f.radius * 1.25 * f.size, a: STYLE.shadowAlpha * (f.z > 0 ? 0.6 : 1), cast: true, h: 60 * f.size });
    }
    for (const p of props) if (p.shadow) spots.push({ x: p.x / 100, y: (p.y / 100) * Y_SCALE, r: 26, a: STYLE.shadowAlpha * 0.8, cast: true, h: 40 });
    while (this.shadowSprites.length < spots.length * 2) {
      const s = new Sprite({ texture: this.shadowTex, anchor: 0.5 });
      this.shadows.addChild(s);
      this.shadowSprites.push(s);
    }
    let n = 0;
    const [dx, dy] = STYLE.shadowDir;
    for (const sp of spots) {
      const blob = this.shadowSprites[n++];
      blob.visible = true;
      blob.position.set(sp.x, sp.y);
      blob.scale.set((sp.r * 2) / 128, (sp.r * 2 * Y_SCALE) / 128);
      blob.alpha = sp.a;
      blob.rotation = 0;
      const cast = this.shadowSprites[n++];
      cast.visible = sp.cast;
      // The cast shadow is a longer, fainter ellipse that peeks out to the lit side's opposite, along the shadow direction.
      cast.position.set(sp.x + dx * sp.h * 0.5, sp.y + dy * sp.h * 0.5);
      cast.scale.set((sp.r * 3.2) / 128, (sp.r * 1.2) / 128);
      cast.alpha = sp.a * 0.5;
      cast.rotation = Math.atan2(dy, dx) * 0.4;
    }
    for (; n < this.shadowSprites.length; n++) this.shadowSprites[n].visible = false;
  }

  /**
   * The light overlay: the screen filled with the ambient darkness and a pool cut out around each light, drawn at a quarter of the
   * resolution and multiplied over the world (the HUD is drawn after it, so it is never dimmed).
   */
  drawLight(lights: { x: number; y: number; radius: number; color: number; intensity: number }[], screenW: number, screenH: number, camX: number, camY: number, zoom: number): void {
    const dark = 1 - this.ambient;
    if (dark <= 0.01 && lights.length === 0) {
      this.lightOverlay.visible = false;
      return;
    }
    this.lightOverlay.visible = true;
    const q = 0.25;
    const w = Math.max(16, Math.ceil(screenW * q)), h = Math.max(16, Math.ceil(screenH * q));
    if (!this.lightTex || this.lightTex.width !== w || this.lightTex.height !== h) {
      this.lightTex?.destroy(true);
      this.lightTex = RenderTexture.create({ width: w, height: h });
      this.lightOverlay.texture = this.lightTex;
    }
    // Base: the ambient color (a cold dark blue-grey), the pools lighten it to white.
    const base = Math.round(255 * (1 - dark * 0.82));
    const col = (base << 16) | (Math.round(base * 0.95) << 8) | Math.round(Math.min(255, base * 1.15));
    this.darkness.clear().rect(0, 0, w, h).fill(col);
    for (const s of this.lightSprites) s.visible = false;
    while (this.lightSprites.length < lights.length) {
      const s = new Sprite({ texture: this.glowTex, anchor: 0.5 });
      s.blendMode = "add";
      this.lightLayer.addChild(s);
      this.lightSprites.push(s);
    }
    lights.forEach((l, i) => {
      const s = this.lightSprites[i];
      s.visible = true;
      s.position.set(((l.x - camX) * zoom + screenW / 2) * q, ((l.y - camY) * zoom + screenH / 2) * q);
      const d = (l.radius * 2 * zoom * q) / 256;
      s.scale.set(d, d * Y_SCALE * 1.15);
      s.tint = warm(l.color);
      s.alpha = Math.min(1, l.intensity);
    });
    this.app.renderer.render({ container: this.lightLayer, target: this.lightTex, clear: true });
    this.lightOverlay.width = screenW;
    this.lightOverlay.height = screenH;
  }
}

/** Light color softened toward white so a pool lifts the shadow rather than painting the floor. */
function warm(c: number): number {
  const r = (c >> 16) & 255, g = (c >> 8) & 255, b = c & 255;
  const k = 0.55;
  return (Math.round(r + (255 - r) * k) << 16) | (Math.round(g + (255 - g) * k) << 8) | Math.round(b + (255 - b) * k);
}

function mulTint(c: number, k: number): number {
  const r = Math.min(255, Math.round(((c >> 16) & 255) * k)), g = Math.min(255, Math.round(((c >> 8) & 255) * k)), b = Math.min(255, Math.round((c & 255) * k));
  return (r << 16) | (g << 8) | b;
}

export { toScreenX, toScreenY };
