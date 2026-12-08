// The pack loading bar (browser-first rule): a thin gold bar and a line of text over the canvas while the packs a scene needs
// download. `loadWithBar` groups the wanted textures by pack, downloads each pack once, and reports sheets done / total.
import type { AssetStore } from "./assets";

export class LoadingBar {
  private root = document.createElement("div");
  private fill = document.createElement("div");
  private text = document.createElement("div");
  constructor(parent: HTMLElement = document.body) {
    this.root.style.cssText = "position:fixed;left:0;right:0;bottom:0;padding:10px 16px 14px;background:linear-gradient(transparent,#120f16f0);color:#ecdfc4;font:13px Cinzel,Georgia,serif;z-index:20;display:none;pointer-events:none";
    const track = document.createElement("div");
    track.style.cssText = "height:6px;border:1px solid #8c6a2c;border-radius:3px;background:#1a1418;margin-top:6px;overflow:hidden";
    this.fill.style.cssText = "height:100%;width:0;background:#e8b84a;transition:width .15s";
    track.append(this.fill);
    this.root.append(this.text, track);
    parent.append(this.root);
  }
  show(label: string, frac: number): void {
    this.root.style.display = "block";
    this.text.textContent = label;
    this.fill.style.width = `${Math.round(Math.max(0, Math.min(1, frac)) * 100)}%`;
  }
  hide(): void {
    this.root.style.display = "none";
  }
}

/** Downloads what `names` need, showing the bar only if it takes longer than a moment (a warm cache never flashes it). */
export async function loadWithBar(assets: AssetStore, names: Iterable<string>, bar: LoadingBar, label = "Loading"): Promise<void> {
  const list = [...names].filter((n) => !assets.has(n));
  if (!list.length) return;
  const packs = new Set<string>();
  for (const n of list) { const p = assets.packOf(n); if (p && !assets.packReady(p)) packs.add(p); }
  const total = packs.size + 1;
  let done = 0;
  let late = false;
  const timer = setTimeout(() => { late = true; bar.show(label, done / total); }, 250);
  // (a pack that arrives before the moment is up must not flash the bar)
  const tick = () => { done++; if (late) bar.show(label, done / total); };
  try {
    await Promise.all([...packs].map((p) => assets.ensurePack(p).then(tick)));
    await assets.preload(list); // loose files in dev, and anything the packs do not hold
  } finally {
    // A pack that fails to download must not leave the bar stuck on the screen (or flash it later).
    clearTimeout(timer);
    bar.hide();
  }
}
