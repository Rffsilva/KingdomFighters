// The renderer: owns the Pixi Application and the layer stack, and turns a Snapshot into a frame.
//
//   world (camera-moved)      floor -> shadows -> floorFx -> things (fighters, props, projectiles, depth sorted by foot y) -> topFx
//   overlay                   light multiply layer, then the HUD (never dimmed)
//
// `render(snapshot, dt)` is the whole API: call it once per animation frame with the newest snapshot (interpolate positions before
// if the sim runs at a different rate). The renderer never mutates the snapshot and never calls into the sim.
import { Application, Container, Graphics } from "pixi.js";
import { AssetStore } from "./assets";
import { CharacterView } from "./character";
import type { FighterView, Snapshot } from "./contract";
import { Effects } from "./effects";
import { combatOptions } from "./sim_input";
import { Hud } from "./hud";
import { Marks } from "./marks";
import { Y_SCALE } from "./style";
import { toScreenX, toScreenY } from "./iso";
import { World } from "./world";
import { BossLook } from "./boss_look";

export interface RendererOptions {
  /** "webgl" | "webgpu"; WebGL is the safe default (iPad and phones). */
  preference?: "webgl" | "webgpu";
  /** Visible world height in px at zoom 1; the zoom keeps this much of the world on screen whatever the window. */
  viewHeight?: number;
  base?: string;
}

export class Renderer {
  private dimG = new Graphics();
  readonly app = new Application();
  readonly assets: AssetStore;
  readonly world: World;
  readonly fx = new Effects();
  readonly hud: Hud;
  readonly marks: Marks;
  private worldRoot = new Container();
  private things = new Container();
  /** Boss floor and sky effects, bursts, beams, heal waves, bolts and sky strikes (arena_view.gd). */
  readonly boss = new BossLook(this.things);
  private chars = new Map<number, CharacterView>();
  private camX = 0;
  private camY = 0;
  private zoom = 1;
  private time = 0;
  private lastTick = -1;
  /** World px visible top to bottom at zoom 1. */
  viewHeight: number;
  /** Events of the latest snapshot, for the audio layer to read. */
  onEvent: ((e: Snapshot["events"][number]) => void) | null = null;
  uiScale = 1;
  /** Settings: screen shake, the one-line hints, big text (the HUD 25% larger). */
  shakeOn = true; hintsOn = true; bigText = false;
  stats = { fighters: 0, sprites: 0 };

  constructor(private opts: RendererOptions = {}) {
    this.assets = new AssetStore(opts.base ?? "");
    this.fx.assets = this.assets;
    this.world = new World(this.app, this.assets);
    this.hud = new Hud(this.assets);
    this.marks = new Marks(this.assets);
    this.viewHeight = opts.viewHeight ?? 620;
  }

  async init(host: HTMLElement = document.body): Promise<void> {
    await this.app.init({
      resizeTo: window, background: "#120f16", preference: this.opts.preference ?? "webgl", antialias: false,
      resolution: Math.min(devicePixelRatio, 2), autoDensity: true,
    });
    host.appendChild(this.app.canvas);
    this.app.canvas.style.touchAction = "none";
    await this.assets.init();
    if (this.assets.manifest?.idle?.length) this.assets.prefetch(this.assets.manifest.idle);
    this.things.sortableChildren = true;
    this.worldRoot.addChild(this.world.floor, this.world.dynFloor, this.world.shadows, this.fx.floor, this.boss.floor, this.marks.floorItems, this.marks.under, this.things, this.fx.top, this.boss.air, this.marks.over, this.world.air);
    this.things.addChild(this.fx.projectileLayer);
    this.fx.projectileLayer.sortableChildren = true;
    this.app.stage.addChild(this.worldRoot, this.boss.screen, this.dimG, this.world.lightOverlay, this.hud.root);
    this.assets.onLoaded = () => { /* sprites pick new textures up on their next update */ };
  }

  get screen() {
    return this.app.screen;
  }

  /** World point (screen-plane px) under a CSS pixel, for pointer aiming. */
  screenToWorld(px: number, py: number): [number, number] {
    return [(px - this.screen.width / 2) / this.zoom + this.camX, (py - this.screen.height / 2) / this.zoom + this.camY];
  }

  /** Names of the textures a snapshot needs, so a scene can preload before its first frame. */
  static textureNames(s: Snapshot): Set<string> {
    const out = new Set<string>();
    for (const t of s.area.floorTiles) out.add(t);
    for (const t of s.area.groundTextures ?? []) out.add(t);
    for (const p of s.props) if (p.texture) out.add(p.texture);
    for (const f of s.fighters) for (const p of f.parts) for (const d of ["E", "NE", "N", "SE", "S"]) {
      for (let fr = 0; fr < (/\{f\}/.test(p.pattern) ? 5 : 1); fr++) {
        const n = p.pattern.replace("{d}", d).replace("{f}", String(fr));
        out.add(n); out.add(`${n}_ink`);
        for (const k of Object.keys(p.dyes ?? {})) out.add(`${n}_${k}`);
      }
    }
    out.add("human/base/arm_ink"); out.add("human/base/arm_skin"); out.add("human/base/arm_cloth");
    return out;
  }

  render(s: Snapshot, dt: number): void {
    dt = Math.min(dt, 0.1);
    this.time += dt;
    const w = this.screen.width, h = this.screen.height;
    this.uiScale = Math.max(0.8, Math.min(1.6, Math.min(w, h) / 720));
    this.zoom = (h / this.viewHeight) * (s.zoom ?? 1) * (1 + (this.shakeOn ? this.fx.punch : 0) / 100);

    this.world.setArea(s.area);
    this.world.refreshFloor();
    // Events play once per new tick.
    if (s.tick !== this.lastTick) {
      this.lastTick = s.tick;
      for (const e of s.events) {
        this.fx.play(e);
        if (e.type === "bossfx") this.boss.add(e);
        if (e.type === "hit") { this.chars.get(e.targetId)?.hurt(); this.world.gust(e.x, e.y, e.rung ?? e.weight); }
        this.onEvent?.(e);
      }
    }
    this.fx.look.fighterAt = (id) => { const c = this.chars.get(id); return c ? { x: c.root.x, y: c.root.y } : undefined; };
    // Fighters: create, update, remove.
    const seen = new Set<number>();
    let target: FighterView | undefined;
    for (const f of s.fighters) {
      seen.add(f.id);
      let c = this.chars.get(f.id);
      if (!c) {
        c = new CharacterView(this.assets);
        this.chars.set(f.id, c);
        this.things.addChild(c.root);
      }
      const fx = toScreenX(f.x), fy = toScreenY(f.y);
      c.update(f, fx, fy, { time: this.time, dt });
      if (c.weaponTip && c.weaponGrip) this.fx.look.noteSwing(f.id, !!f.swing?.live, f.swing?.serial ?? 0, f.swing?.rung ?? 1, f.swing?.colors ?? [0xffffff, 0xffffff], fx, fy, c.weaponGrip[0], c.weaponGrip[1], c.weaponTip[0], c.weaponTip[1], 95 * f.size);
      else this.fx.look.noteSwing(f.id, false, 0, 1, [0, 0], fx, fy, 0, 0, 0, 0, 0);
      c.root.visible = !f.marks?.tomb; // a fallen player's tombstone stands in for the body
      c.root.zIndex = fy + (f.z > 0 ? 0 : 0);
      if (f.id === s.cameraTarget) target = f;
    }
    for (const [id, c] of this.chars) if (!seen.has(id)) { c.destroy(); this.chars.delete(id); }
    this.world.syncProps(s.props, this.things);
    this.world.syncArt(s.floorOps, s.airOps);
    this.world.syncShadows(s.fighters, s.props);
    this.marks.drawPickups(s.pickups ?? []);
    this.marks.draw(s.fighters, this.time * 60);
    this.fx.syncProjectiles(s.projectiles);
    this.fx.syncGround(s.ground, this.time);
    this.fx.look.setDefense(s.fighters);
    this.fx.look.reduced = this.fx.reducedEffects;
    this.fx.look.raceMotes(s.fighters, s.tick);
    this.fx.stages.reduced = this.fx.reducedEffects;
    this.fx.stages.sync(s.runs ?? [], this.hitStopDt(dt));
    this.fx.update(dt);
    this.boss.reduced = this.fx.reducedEffects;
    this.boss.set(s.bossFx);

    // Camera: follows its target softly, clamped so the floor's edge stays near the screen's edge.
    if (target || s.cameraFocus) {
      const at = s.cameraFocus ?? target!;
      const tx = toScreenX(at.x), ty = toScreenY(at.y) - 20;
      const k = 1 - Math.pow(0.001, dt);
      this.camX += (tx - this.camX) * k;
      this.camY += (ty - this.camY) * k;
    } else {
      this.camX = 0; this.camY = 0;
    }
    const halfW = w / 2 / this.zoom, halfH = h / 2 / this.zoom;
    const mw = s.area.halfWidth + 60, mh = s.area.halfHeight * 0.8 + 60;
    if (mw > halfW) this.camX = Math.max(-mw + halfW, Math.min(mw - halfW, this.camX)); else this.camX = 0;
    if (mh > halfH) this.camY = Math.max(-mh + halfH, Math.min(mh - halfH, this.camY)); else this.camY = 0;
    this.world.cullGround(this.camX, this.camY, halfW, halfH);
    this.world.syncDungeon(s.dungeon, this.things, s.fighters, this.camX, this.camY, halfW, halfH);
    const [sx, sy] = this.shakeOn ? this.fx.shakeOffset() : [0, 0];
    this.worldRoot.scale.set(this.zoom);
    // A rung 4 or 5 blow dims the screen for a moment (the impact ladder).
    this.dimG.clear();
    if (this.shakeOn && this.fx.dim > 0.01) this.dimG.rect(0, 0, w, h).fill({ color: 0x000000, alpha: Math.min(0.5, this.fx.dim * 0.45) });
    // The sky moment of a big Super: the element's wash from the top, thinning to the floor, and a pale band (skill_staging.gd draw_sky_wash).
    const sky = this.fx.stages.sky;
    if (sky.a > 0.01) {
      this.dimG.poly([0, 0, w, 0, w, h]).fill({ color: sky.c[0], alpha: sky.a }).poly([0, 0, w, h, 0, h]).fill({ color: sky.c[0], alpha: sky.a * 0.35 });
      this.dimG.moveTo(0, h * 0.18).lineTo(w, h * 0.18).stroke({ color: sky.c[1], width: 3, alpha: sky.a * 0.5 });
    }
    this.worldRoot.position.set(w / 2 - this.camX * this.zoom + sx, h / 2 - this.camY * this.zoom + sy);
    const bf = s.bossFx?.focus;
    this.boss.update(dt, { w, h, zoom: this.zoom, fx: bf ? w / 2 + (bf.x - this.camX) * this.zoom : w / 2, fy: bf ? h / 2 + (bf.y * Y_SCALE - this.camY) * this.zoom : h / 2 });

    // Light: fighters with a light, props with a light.
    const lights: { x: number; y: number; radius: number; color: number; intensity: number }[] = [];
    for (const f of s.fighters) if (f.light) lights.push({ x: toScreenX(f.x), y: toScreenY(f.y) - 30, ...f.light });
    for (const p of s.props) if (p.light) lights.push({ x: toScreenX(p.x), y: toScreenY(p.y) - 20, ...p.light });
    this.world.drawLight(lights, w, h, this.camX - sx / this.zoom, this.camY - sy / this.zoom, this.zoom);

    // Bodies of the other fighters on the screen (px): a HUD panel under one fades (the Godot HUD's twin at lower alpha).
    const bodies = s.fighters.filter((f) => f.id !== s.cameraTarget && f.faction !== "npc" && f.hp > 0 && !f.flags.ko && !f.marks?.tomb && !f.marks?.dormant).map((f) => {
      const k = this.zoom * (f.size || 1), cx = w / 2 + (toScreenX(f.x) - this.camX) * this.zoom, cy = h / 2 + (toScreenY(f.y) - this.camY) * this.zoom;
      return { x: cx - 30 * k, y: cy - 110 * k, w: 60 * k, h: 120 * k };
    });
    this.hud.autoMask = (s.hud as { autoMask?: number } | undefined)?.autoMask ?? combatOptions.mask;
    this.hud.update(this.hintsOn || !s.hud?.hint || s.hud.hintIsStatus ? s.hud : ({ ...s.hud, hint: "" } as typeof s.hud), w, h, this.uiScale * (this.bigText ? 1.25 : 1), bodies);
    this.stats = { fighters: this.chars.size, sprites: this.countSprites(this.things) };
  }

  private hitStopDt(dt: number): number { return this.fx.hitStop > 0 ? 0 : dt; }

  private countSprites(c: Container): number {
    let n = 0;
    for (const ch of c.children) n += ch instanceof Container && ch.children.length ? this.countSprites(ch) + 1 : 1;
    return n;
  }

  /** Time the game should freeze for a hit (hit stop); the demo and runners may use it to hold their sim step. */
  get hitStop(): number {
    return this.fx.hitStop;
  }
}
