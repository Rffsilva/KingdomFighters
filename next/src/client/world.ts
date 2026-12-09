// The ground a scene stands on: the floor tiles, walls with a lit top face, props, one light with soft cast shadows, and the
// light overlay (ambient darkness with pools cut out around lights). Everything is drawn from an AreaView/PropView; the sim is not touched.
import { Container, Graphics, RenderTexture, Sprite, Text, Texture, type Application } from "pixi.js";
import type { AssetStore } from "./assets";
import type { AreaView, FighterView, GroundView, PropView, SceneryBuild, TileMapView } from "./contract";
import { toScreenX, toScreenY } from "./iso";
import { ART_SCALE, STYLE, Y_SCALE } from "./style";
import { DungeonPaint, type DungeonDyn } from "./dungeon_paint";
import { drawOps, type Op } from "./vec_ops";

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
  /** The lit pools sit in their own container so the wall-top masks can be drawn over them. */
  private pools = new Container();
  private masks = new Graphics();
  private vignette = new Sprite();
  /** A dungeon floor's walls, dressing, gate and lights (area.dungeon). */
  private dpaint: DungeonPaint | null = null;
  private dpaintAttached = false;
  /** The scene light's gradient (SceneLight: full at the center, a bright core, a soft long tail). */
  private poolTex = radialTexture(256, [[0, "rgba(255,255,255,1)"], [0.3, "rgba(255,255,255,0.62)"], [0.65, "rgba(255,255,255,0.18)"], [1, "rgba(255,255,255,0)"]]);
  private vignetteTex = radialTexture(256, [[0, "rgba(255,255,255,0)"], [0.5, "rgba(255,255,255,0)"], [1, "rgba(255,255,255,1)"]]);
  private darkness = new Graphics();
  private glowTex = radialTexture(256, [[0, "rgba(255,255,255,1)"], [0.5, "rgba(255,255,255,0.55)"], [1, "rgba(255,255,255,0)"]]);
  private shadowTex = radialTexture(128, [[0, "rgba(0,0,0,0.9)"], [0.65, "rgba(0,0,0,0.5)"], [1, "rgba(0,0,0,0)"]]);
  private shadowSprites: Sprite[] = [];
  private lightSprites: Sprite[] = [];
  private area: AreaView | null = null;
  private areaKey = "";
  private propSprites = new Map<number, Sprite>();
  private propArt = new Map<number, { g: Graphics; ops: readonly Op[] }>();
  /** Floor tiles whose texture had not arrived when they were laid; filled in as it loads. */
  private waiting: [Sprite, string][] = [];
  /** The cell-by-cell floor (`AreaView.ground`): chunks of CHUNK x CHUNK cells, built when the camera nears them. */
  private groundLayer = new Container();
  private ground: GroundView | null = null;
  private chunks = new Map<string, { box: Container; waiting: [Sprite, string][]; ops?: Graphics }>();
  /** Vector art lying on the cell floor (roads, rings), one Graphics per chunk, above every chunk's ground. */
  private opsLayer = new Container();
  /** This tick's floor art (`Snapshot.floorOps`, ground px) and air art (`Snapshot.airOps`, screen-plane px). */
  readonly dynFloor = new Graphics();
  readonly air = new Graphics();
  private groundOps: AreaView["groundOps"] | undefined;
  private lastFloorOps: readonly Op[] | undefined;
  private lastAirOps: readonly Op[] | undefined;
  private static readonly CHUNK = 16;
  /** The courtyard's painted scenery (`AreaView.scenery`), and the container its standing things were added to. */
  private scenery: SceneryBuild | null = null;
  private sceneryInto: Container | null = null;
  ambient = 1;
  ambientColor: number | undefined;

  constructor(private app: Application, private assets: AssetStore) {
    this.lightLayer.addChild(this.darkness, this.pools, this.masks, this.vignette);
    this.vignette.texture = this.vignetteTex;
    this.vignette.tint = STYLE.ink;
    this.vignette.alpha = 0.3;
    this.lightOverlay.blendMode = "multiply";
  }

  /** Builds the floor and walls when the area changes. */
  setArea(area: AreaView): void {
    const key = area.key ?? JSON.stringify([area.halfWidth, area.halfHeight, area.theme, area.floorTiles, area.floorTint, area.walls, area.outline, area.patches, area.labels, area.tileMap]);
    this.area = area;
    this.ambient = area.ambient;
    this.ambientColor = area.ambientColor;
    if (key === this.areaKey) return;
    this.areaKey = key;
    this.floor.removeChildren().forEach((c) => c.destroy());
    this.dpaint?.destroy();
    this.dpaint = null;
    this.dpaintAttached = false;
    if (this.scenery) for (const p of this.scenery.props) p.node.destroy({ children: true });
    this.scenery = null; this.sceneryInto = null;
    this.waiting = [];
    this.groundLayer = new Container();
    this.opsLayer = new Container();
    this.chunks.clear();
    this.ground = area.ground ?? null;
    this.groundOps = area.groundOps;
    if (area.ground) this.floor.addChild(this.groundLayer, this.opsLayer);
    const tileW = 192 * ART_SCALE; // 64
    const tileH = tileW * Y_SCALE;
    const hw = area.halfWidth, hh = area.halfHeight * Y_SCALE;
    const cols = Math.ceil((hw * 2) / tileW) + 4, rows = Math.ceil((hh * 2) / tileH) + 4;
    const tiles = area.floorTiles.length ? area.floorTiles : ["terrain/floor_0"];
    const grid = new Container();
    const tm = area.tileMap;
    if (area.dungeon && tm) {
      // The rock and void past the floor, in the theme's void color.
      const v = new Graphics();
      v.rect(-hw - 400, -hh - 400, 2 * hw + 800, 2 * hh + 800).fill(area.voidColor ?? STYLE.voidColor);
      this.floor.addChild(v);
    }
    for (let r = 0; r < rows && !tm && !area.ground; r++) {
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
    if (tm) this.buildTileFloor(grid, area, tm);
    if (area.outline) {
      const mask = new Graphics();
      mask.poly(area.outline.flatMap(([x, y]) => [x, y * Y_SCALE])).fill(0xffffff);
      this.floor.addChild(mask);
      grid.mask = mask;
    }
    this.floor.addChild(grid);
    if (area.dungeon && tm) {
      this.dpaint = new DungeonPaint(area.dungeon, tm.cells, this.assets);
      this.floor.addChild(this.dpaint.deco);
    }
    if (!area.scenery) for (const pt of area.patches ?? []) this.addPatch(pt);
    // The edge: a dark void past the playable rectangle, as a vignette frame.
    const edge = new Graphics();
    const m = 3000;
    edge.rect(-hw - m, -hh - m, 2 * hw + 2 * m, m).rect(-hw - m, hh, 2 * hw + 2 * m, m).rect(-hw - m, -hh, m, 2 * hh).rect(hw, -hh, m, 2 * hh).fill(area.voidColor ?? STYLE.voidColor);
    this.floor.addChild(edge);
    if (area.scenery) { this.scenery = area.scenery.build(this.assets); this.floor.addChild(this.scenery.ground); for (const pt of area.patches ?? []) this.addPatch(pt); }
    if (area.outline && !area.scenery) {
      const rim = new Graphics();
      rim.poly(area.outline.flatMap(([x, y]) => [x, y * Y_SCALE])).stroke({ color: STYLE.ink, width: 6, alpha: 0.9 });
      this.floor.addChild(rim);
    }
    for (const l of area.labels ?? []) {
      const t = new Text({ text: l.text, style: { fontFamily: "Cinzel, Georgia, serif", fontSize: l.size ?? 22, fill: l.color ?? STYLE.bone, fontWeight: "700", letterSpacing: 1, stroke: { color: STYLE.ink, width: 4, join: "round" } } });
      t.anchor.set(0.5);
      // Names on the ground must read on grass and stone: an ink edge and enough ink in the letters (the faint letters were lost).
      t.alpha = Math.max(l.alpha ?? 0.35, 0.8);
      t.position.set(l.x, l.y * Y_SCALE);
      this.floor.addChild(t);
    }
    if (tm && !area.dungeon) this.buildTileWalls(area, tm);
    // Walls: a lit top face and two shaded sides, then the cast shadow beside them.
    for (const w of area.walls) {
      const g = new Graphics();
      const x = w.x, y = w.y * Y_SCALE, ww = w.w, hgt = w.h * Y_SCALE, up = w.height;
      g.rect(x, y - up, ww, hgt).fill(w.top ?? STYLE.stoneLight); // top
      if (w.roof !== undefined) {
        // A pitched roof: two slopes meeting at a ridge along the long side, eaves overhanging the walls.
        const e = 6, rx = x - e, rw = ww + 2 * e, ry = y - up - e, rh = hgt + 2 * e;
        g.rect(rx, ry, rw, rh).fill(w.roof);
        if (rw >= rh) { g.rect(rx, ry + rh / 2 - 2, rw, 4).fill({ color: 0x000000, alpha: 0.3 }); g.rect(rx, ry + rh / 2, rw, rh / 2).fill({ color: 0x000000, alpha: 0.12 }); }
        else { g.rect(rx + rw / 2 - 2, ry, 4, rh).fill({ color: 0x000000, alpha: 0.3 }); g.rect(rx + rw / 2, ry, rw / 2, rh).fill({ color: 0x000000, alpha: 0.12 }); }
      }
      g.rect(x, y + hgt - up, ww, up).fill(w.front ?? STYLE.stone); // front face
      g.rect(x + ww, y - up + 4, up * 0.35, hgt + up - 4).fill({ color: STYLE.ink, alpha: 0.35 }); // cast shadow
      g.rect(x, y + hgt - up, ww, 3).fill({ color: 0xffffff, alpha: 0.06 });
      g.rect(x, y - up, ww, hgt + up).stroke({ color: STYLE.ink, width: 2, alpha: 0.9 });
      this.floor.addChild(g);
    }
  }

  private addPatch(pt: NonNullable<AreaView["patches"]>[number]): void {
    const y = pt.y * Y_SCALE, h = pt.h * Y_SCALE;
    if (!pt.tile?.length) {
      const g = new Graphics();
      g.roundRect(pt.x, y, pt.w, h, 14).fill({ color: pt.color, alpha: pt.alpha ?? 0.6 });
      this.floor.addChild(g);
      return;
    }
    const box = new Container();
    const tileW = 192 * ART_SCALE, tileH = tileW * Y_SCALE;
    for (let yy = 0; yy < h; yy += tileH) {
      for (let xx = 0; xx < pt.w; xx += tileW) {
        const name = pt.tile[Math.floor(hash2(Math.round(pt.x + xx), Math.round(pt.y + yy)) * pt.tile.length) % pt.tile.length];
        const s = new Sprite({ texture: this.assets.tex(name), tint: mulTint(pt.color, 0.92 + hash2(Math.round(xx), Math.round(yy)) * 0.14) });
        s.scale.set(ART_SCALE, ART_SCALE * Y_SCALE);
        s.position.set(pt.x + xx, y + yy);
        if (s.texture === Texture.EMPTY) this.waiting.push([s, name]);
        box.addChild(s);
      }
    }
    const m = new Graphics();
    m.roundRect(pt.x, y, pt.w, h, 14).fill(0xffffff);
    box.mask = m;
    box.alpha = pt.alpha ?? 1;
    this.floor.addChild(m, box);
  }

  /** A dungeon's floor: one tile sprite per floor cell, tinted by its room. */
  private buildTileFloor(grid: Container, area: AreaView, tm: TileMapView): void {
    const tiles = area.floorTiles.length ? area.floorTiles : ["terrain/floor_0"];
    for (let r = 0; r < tm.rows; r++) {
      for (let c = 0; c < tm.cols; c++) {
        const i = r * tm.cols + c;
        if (tm.cells[i] === "0") continue;
        const name = tm.exact ? tiles[Math.abs(c * 7 + r * 3 + ((c * r) % 5)) % tiles.length] : tiles[Math.floor(hash2(c, r) * tiles.length) % tiles.length];
        const s = new Sprite({ texture: this.assets.tex(name) });
        s.scale.set(ART_SCALE, ART_SCALE * Y_SCALE);
        s.position.set(tm.ox + c * tm.tile, (tm.oy + r * tm.tile) * Y_SCALE);
        if (tm.exact) {
          s.tint = tm.tints?.[i] ?? area.floorTint;
          if (s.texture === Texture.EMPTY) this.waiting.push([s, name]);
          grid.addChild(s);
          continue;
        }
        let k = 0.92 + hash2(c + 91, r + 17) * 0.14;
        if (tm.cells[i] === "2") k *= 1.1; else if (tm.cells[i] === "3") k *= 0.88;
        s.tint = mulTint(tm.tints?.[i] ?? area.floorTint, k);
        if (s.texture === Texture.EMPTY) this.waiting.push([s, name]);
        grid.addChild(s);
      }
    }
  }

  /** Dungeon walls: every blocked cell that touches floor gets a cap, and a front face where floor lies south of it. */
  private buildTileWalls(area: AreaView, tm: TileMapView): void {
    const g = new Graphics();
    const solid = (c: number, r: number) => c < 0 || r < 0 || c >= tm.cols || r >= tm.rows || tm.cells[r * tm.cols + c] === "0";
    const near = (c: number, r: number) => {
      for (let dy = -1; dy <= 1; dy++) for (let dx = -1; dx <= 1; dx++) if (!solid(c + dx, r + dy)) return true;
      return false;
    };
    const up = tm.wallHeight;
    for (let r = 0; r < tm.rows; r++) {
      for (let c = 0; c < tm.cols; c++) {
        if (!solid(c, r) || !near(c, r)) continue;
        const x = tm.ox + c * tm.tile, y = (tm.oy + r * tm.tile) * Y_SCALE, w = tm.tile, h = tm.tile * Y_SCALE;
        const faced = !solid(c, r + 1);
        g.rect(x, y - up, w, h + (faced ? 0 : up)).fill(tm.wallTop);
        if (faced) {
          g.rect(x, y + h - up, w, up).fill(tm.wallFront);
          g.rect(x, y + h - 3, w, 3).fill({ color: STYLE.ink, alpha: 0.5 });
        }
        if (solid(c, r - 1) === false) g.rect(x, y - up, w, 2).fill({ color: 0xffffff, alpha: 0.08 });
      }
    }
    this.floor.addChild(g);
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
      g.decorate?.(box, cx * C, cy * C, C);
      this.groundLayer.addChild(box);
      const rec: { box: Container; waiting: [Sprite, string][]; ops?: Graphics } = { box, waiting };
      if (this.groundOps) {
        const ops = this.groundOps(cx * size, cy * size, (cx + 1) * size, (cy + 1) * size);
        if (ops.length) {
          const og = new Graphics();
          og.scale.y = Y_SCALE;
          drawOps(og, ops);
          this.opsLayer.addChild(og);
          rec.ops = og;
        }
      }
      this.chunks.set(k, rec);
    }
    for (const [k, c] of this.chunks) {
      const [cx, cy] = k.split(",").map(Number);
      if (!want.has(k) && (cx < x0 - 2 || cx > x1 + 2 || cy < y0 - 2 || cy > y1 + 2)) { c.box.destroy({ children: true }); c.ops?.destroy(); this.chunks.delete(k); continue; }
      if (c.waiting.length) c.waiting = c.waiting.filter(([s, name]) => { const t = this.assets.tex(name); if (t === Texture.EMPTY) return true; s.texture = t; return false; });
    }
  }

  /** A dungeon's depth-sorted walls and gate join the scene's `things`, then follow the frame (see-through walls, torches, gate, spikes). */
  syncDungeon(dyn: DungeonDyn | undefined, things: Container, fighters: FighterView[], camX: number, camY: number, halfW: number, halfH: number): void {
    const p = this.dpaint;
    if (!p) return;
    if (!this.dpaintAttached) { p.attach(things); this.dpaintAttached = true; }
    if (!dyn) return;
    this.dview = { x0: camX - halfW, y0: camY - halfH, x1: camX + halfW, y1: camY + halfH };
    this.dtick = dyn.tick;
    p.update(dyn, this.dview, fighters.filter((f) => !f.flags.ko).map((f) => ({ x: toScreenX(f.x), y: toScreenY(f.y) })));
  }
  private dview = { x0: 0, y0: 0, x1: 0, y1: 0 };
  private dtick = 0;
  /** A blow landed at sim units (x, y): the dungeon's torches feel it. */
  gust(x: number, y: number, rung: number): void { this.dpaint?.gust(x / 100, y / 100, rung, this.dtick); }

  /** Gives late-loading floor tiles their texture. */
  refreshFloor(): void {
    this.dpaint?.refresh();
    this.scenery?.tick?.(performance.now() / 1000);
    if (!this.waiting.length) return;
    this.waiting = this.waiting.filter(([s, name]) => {
      const t = this.assets.tex(name);
      if (t === Texture.EMPTY) return true;
      s.texture = t;
      return false;
    });
  }

  /** The tick's floor and air vector art: redrawn only when the lists change. */
  syncArt(floor: readonly Op[] | undefined, air: readonly Op[] | undefined): void {
    if (floor !== this.lastFloorOps) {
      this.lastFloorOps = floor;
      this.dynFloor.clear();
      this.dynFloor.scale.y = Y_SCALE;
      if (floor) drawOps(this.dynFloor, floor);
    }
    if (air !== this.lastAirOps) {
      this.lastAirOps = air;
      this.air.clear();
      if (air) drawOps(this.air, air);
    }
  }

  /** Update props (static scenery sorted with fighters). Returns the sprites so the renderer can sort them. */
  syncProps(list: PropView[], into: Container): void {
    if (this.scenery && this.sceneryInto !== into) {
      this.sceneryInto = into;
      for (const p of this.scenery.props) { p.node.zIndex = p.y * Y_SCALE; into.addChild(p.node); }
    }
    const seen = new Set<number>();
    for (const p of list) {
      seen.add(p.id);
      if (p.ops) {
        let a = this.propArt.get(p.id);
        if (!a) { a = { g: new Graphics(), ops: [] }; this.propArt.set(p.id, a); into.addChild(a.g); }
        if (a.ops !== p.ops) { a.ops = p.ops; a.g.clear(); drawOps(a.g, p.ops); }
        a.g.position.set(p.x / 100, (p.y / 100) * Y_SCALE);
        a.g.zIndex = a.g.y;
        continue;
      }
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
    for (const [id, a] of this.propArt) if (!seen.has(id)) { a.g.destroy(); this.propArt.delete(id); }
  }

  /** Soft cast shadows along the one light's direction, plus a contact blob under every fighter. */
  syncShadows(fighters: FighterView[], props: PropView[]): void {
    const spots: { x: number; y: number; r: number; a: number; cast: boolean; h: number }[] = [];
    for (const f of fighters) {
      if (f.flags.ko) continue;
      spots.push({ x: f.x / 100, y: (f.y / 100) * Y_SCALE, r: f.radius * 1.25 * f.size, a: STYLE.shadowAlpha * (f.z > 0 ? 0.6 : 1), cast: true, h: 60 * f.size });
    }
    for (const p of props) if (p.shadow) spots.push({ x: p.x / 100, y: (p.y / 100) * Y_SCALE, r: p.shadowR ?? 26, a: STYLE.shadowAlpha * 0.8, cast: true, h: p.shadowH ?? 40 });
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
    const dun = this.dpaint ? this.area?.dungeon : undefined;
    if (this.dpaint && dun) lights = [...lights, ...this.dpaint.lights(this.dtick, this.dview)];
    const dark = 1 - this.ambient;
    if (dark <= 0.01 && lights.length === 0 && this.ambientColor === undefined) {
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
    // A dungeon theme's own ambient color (its look's `ambient`: the scene with nothing lit); the rest a cold dark blue-grey.
    let col = dun ? dun.look.ambient : (base << 16) | (Math.round(base * 0.95) << 8) | Math.round(Math.min(255, base * 1.15));
    if (!dun && this.ambientColor !== undefined) col = this.ambientColor; // the scene's own ambient color (SceneLight): used as it is
    this.darkness.clear().rect(0, 0, w, h).fill(col);
    for (const s of this.lightSprites) s.visible = false;
    while (this.lightSprites.length < lights.length) {
      const s = new Sprite({ texture: this.glowTex, anchor: 0.5 });
      s.blendMode = "add";
      this.pools.addChild(s);
      this.lightSprites.push(s);
    }
    lights.forEach((l, i) => {
      const s = this.lightSprites[i];
      s.visible = true;
      s.position.set(((l.x - camX) * zoom + screenW / 2) * q, ((l.y - camY) * zoom + screenH / 2) * q);
      const d = (l.radius * 2 * zoom * q) / 256;
      s.scale.set(d, d * (dun ? Y_SCALE : Y_SCALE * 1.15));
      s.texture = dun ? this.poolTex : this.glowTex;
      s.tint = dun ? l.color : warm(l.color);
      s.alpha = Math.min(1, l.intensity);
    });
    // Where no light reaches: the tops of the walls (the rock between rooms) stay a share of the ambient light.
    this.masks.clear();
    this.vignette.visible = !!dun;
    if (dun && this.dpaint) {
      const k = 0.8, r = ((dun.look.ambient >> 16) & 255) * k, g = ((dun.look.ambient >> 8) & 255) * k, b = (dun.look.ambient & 255) * k;
      const mc = (Math.round(r) << 16) | (Math.round(g) << 8) | Math.round(b);
      for (const o of this.dpaint.occluders(this.dview)) this.masks.rect(((o.x - camX) * zoom + screenW / 2) * q, ((o.y - camY) * zoom + screenH / 2) * q, o.w * zoom * q, o.h * zoom * q).fill(mc);
      this.vignette.position.set(0, 0); this.vignette.width = w; this.vignette.height = h;
    }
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
