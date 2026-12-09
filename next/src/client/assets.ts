// Texture store with content packs loaded on demand.
//
// A texture is asked for by NAME (the path under art/ without the extension: "human/male/body_E"). `tex(name)` never waits: it
// returns the texture if it is loaded, else Texture.EMPTY and starts loading it, so a painter can call it every frame and the
// sprite pops in when its pack arrives (the Godot game does the same with ContentPacks).
//
// Two sources, tried in this order:
//   1. Atlas packs: `packs/manifest.json` = { "packs": { "<id>": { "sheets": ["packs/<id>-0.json", ...], "names": ["human/male/body_E", ...] } } }
//      where each sheet is a standard Pixi/TexturePacker spritesheet JSON whose frame names are the texture names. The packer in
//      tools/ (Phase 1) writes this; `names` lets the store know which pack holds a name without downloading it.
//   2. Loose files: `art/<name>.png` (dev server, and a fallback while a pack is missing).
// Names that are in neither are remembered as missing and stay EMPTY (a facing that is not drawn, like the back view's face).
import { Assets, Spritesheet, Texture } from "pixi.js";

export interface PackManifest {
  /** Pack ids to download in the background once the game is running, in order. */
  idle?: string[];
  packs: Record<string, { sheets: string[]; names: string[]; /** Load without being asked, after the first frame. */ prefetch?: boolean; /** Size of the pack's sheets in bytes (the loading bar's "12 MB"). */ bytes?: number }>;
}

export class AssetStore {
  private loaded = new Map<string, Texture>();
  private pending = new Map<string, Promise<void>>();
  private missing = new Set<string>();
  private nameToPack = new Map<string, string>();
  private packState = new Map<string, "loading" | "ready" | "failed">();
  private packWaiters = new Map<string, Promise<void>>();
  private packFailedAt = new Map<string, number>();
  /** A pack that failed to download is asked for again after this long (ms), not on every frame. */
  static readonly PACK_RETRY_MS = 4000;
  manifest: PackManifest | null = null;
  /** Called when something new arrives so a scene can redraw static layers. */
  onLoaded: (() => void) | null = null;
  base = "";

  constructor(base = "") {
    this.base = base;
  }

  async init(manifestUrl = "packs/manifest.json"): Promise<void> {
    if (new URLSearchParams(location.search).get("packs") === "0") return; // loose files only
    // A connection that drops while the manifest is asked for is tried again (twice): without the manifest the whole session would draw no art,
    // because every name would be looked for as a loose file that a built site does not have. A reply that is not the manifest (a dev server) is final.
    let r: Response | null = null;
    for (let attempt = 0; attempt < 3 && !r; attempt++) {
      try { r = await fetch(this.base + manifestUrl); } catch { if (attempt < 2) await new Promise((res) => setTimeout(res, 1500 * (attempt + 1))); }
    }
    if (!r || !r.ok) return;
    try {
      this.manifest = (await r.json()) as PackManifest;
      for (const [id, p] of Object.entries(this.manifest.packs)) for (const n of p.names) this.nameToPack.set(n, id);
    } catch {
      this.manifest = null; /* no packs in dev: loose files */
    }
  }

  /** Download a whole pack now. Resolves when its textures are usable. Safe to call many times. */
  ensurePack(id: string): Promise<void> {
    const have = this.packWaiters.get(id);
    if (have) return have;
    const pack = this.manifest?.packs[id];
    if (!pack) return Promise.resolve();
    const failedAt = this.packFailedAt.get(id);
    if (failedAt !== undefined && Date.now() - failedAt < AssetStore.PACK_RETRY_MS) return Promise.resolve();
    this.packState.set(id, "loading");
    const p = (async () => {
      try {
        for (const sheetUrl of pack.sheets) {
          const sheet = await Assets.load<Spritesheet>(this.base + sheetUrl);
          for (const [name, t] of Object.entries(sheet.textures)) this.loaded.set(name, t as Texture);
        }
        this.packState.set(id, "ready");
        this.packFailedAt.delete(id);
        this.onLoaded?.();
      } catch (e) {
        // A dropped connection must not cost the session its art: the next ask, after a short wait, downloads the pack again.
        this.packState.set(id, "failed");
        this.packFailedAt.set(id, Date.now());
        this.packWaiters.delete(id);
        console.warn("pack failed", id, e);
      }
    })();
    this.packWaiters.set(id, p);
    void p.then(() => { if (this.packState.get(id) === "failed") this.packWaiters.delete(id); });
    return p;
  }

  /** Forget that a pack failed, so the next ask downloads it again at once (the loading bar's Retry). */
  retryPack(id: string): void { this.packFailedAt.delete(id); this.packWaiters.delete(id); this.packState.delete(id); }
  /** Whether the pack failed to download and has not been asked for again. */
  packFailed(id: string): boolean { return this.packState.get(id) === "failed"; }
  /** The bytes of `ids` not downloaded yet (0 where the manifest has no sizes). */
  bytesLeft(ids: Iterable<string>): number {
    let n = 0;
    for (const id of ids) if (!this.packReady(id)) n += this.manifest?.packs[id]?.bytes ?? 0;
    return n;
  }

  /** Which pack holds a texture name, if the manifest says. */
  packOf(name: string): string | undefined {
    return this.nameToPack.get(name);
  }

  packReady(id: string): boolean {
    return this.packState.get(id) === "ready";
  }

  /** Download packs in the background, one at a time, when the game is idle. */
  prefetch(ids: string[]): void {
    const run = async () => {
      for (const id of ids) {
        await this.ensurePack(id);
        await new Promise((r) => setTimeout(r, 50));
      }
    };
    const idle = (window as any).requestIdleCallback as undefined | ((cb: () => void) => void);
    (idle ?? ((cb: () => void) => setTimeout(cb, 500)))(run);
  }

  has(name: string): boolean {
    return this.loaded.has(name);
  }

  /** Registers a texture drawn in code (src/client/procedural.ts) under `name`, as if it came from a pack. */
  register(name: string, texture: Texture): void { this.loaded.set(name, texture); this.missing.delete(name); }

  /** True while `name` is on its way (asked for, not here yet, not known to be missing). */
  loading(name: string): boolean { return !this.loaded.has(name) && this.pending.has(name); }

  /** The texture now, or EMPTY while it loads (and for names that do not exist). */
  tex(name: string): Texture {
    const t = this.loaded.get(name);
    if (t) return t;
    if (!this.missing.has(name)) this.request(name);
    return Texture.EMPTY;
  }

  /** Await a set of names (a scene's first frame wants its floor and its fighters ready). */
  async preload(names: Iterable<string>): Promise<void> {
    const waits: Promise<void>[] = [];
    for (const n of names) if (!this.loaded.has(n) && !this.missing.has(n)) waits.push(this.request(n));
    await Promise.all(waits);
  }

  private request(name: string): Promise<void> {
    const open = this.pending.get(name);
    if (open) return open;
    const pack = this.nameToPack.get(name);
    // With the packs' manifest loaded, a name no pack holds does not exist (optional layers such as a part's _ink, or a plain hair
    // layer that only has dye layers): no request, no 404.
    if (this.manifest && !pack) { this.missing.add(name); return Promise.resolve(); }
    const job = (async () => {
      if (pack) {
        await this.ensurePack(pack);
        if (this.loaded.has(name)) return;
        if (this.packState.get(pack) === "failed") return; // not missing: it is only not here yet
      }
      try {
        const url = `${this.base}art/${name}.png`;
        const t = await Assets.load<Texture>({ alias: name, src: url });
        this.loaded.set(name, t);
        this.onLoaded?.();
      } catch {
        this.missing.add(name);
      } finally {
        this.pending.delete(name);
      }
    })();
    this.pending.set(name, job);
    return job;
  }

  stats() {
    return { loaded: this.loaded.size, pending: this.pending.size, missing: this.missing.size, packs: Object.fromEntries(this.packState) };
  }
}

const tileCache = new WeakMap<Texture, Texture>();
/** A texture a TilingSprite can repeat. Pixi repeats a texture's whole source, so a frame of an atlas pack (the built game) would
 *  show the whole sheet (armor and helms over a yard's floor); such a frame is copied once onto a canvas of its own. Loose files pass through. */
export function tileTexture(t: Texture): Texture {
  if (t === Texture.EMPTY || !t.source) return t;
  const f = t.frame, src: any = t.source;
  if (f.x === 0 && f.y === 0 && Math.abs(f.width - src.width) < 1 && Math.abs(f.height - src.height) < 1) return t;
  const hit = tileCache.get(t);
  if (hit) return hit;
  let out = t;
  try {
    const res = src.resolution || 1, w = Math.max(1, Math.round(t.orig.width)), h = Math.max(1, Math.round(t.orig.height));
    const c = document.createElement("canvas");
    c.width = w; c.height = h;
    const g = c.getContext("2d")!;
    g.imageSmoothingEnabled = false;
    g.drawImage(src.resource, f.x * res, f.y * res, f.width * res, f.height * res, t.trim ? t.trim.x : 0, t.trim ? t.trim.y : 0, f.width, f.height);
    out = Texture.from(c);
    out.source.scaleMode = src.scaleMode;
  } catch { out = t; }
  tileCache.set(t, out);
  return out;
}
