// The pack loading bar (browser-first rule): a thin gold bar and a line of text over the canvas while the packs a scene needs
// download. `loadWithBar` groups the wanted textures by pack, downloads each pack once, and reports sheets done / total.
import type { AssetStore } from "./assets";

/** "12 MB" for a byte count (the size of what is still coming; "" for none), as pack_loading_bar.gd `size_text`. */
export function sizeText(bytes: number): string {
  if (bytes <= 0) return "";
  return bytes < 10 * 1048576 ? `${(bytes / 1048576).toFixed(1)} MB` : `${Math.round(bytes / 1048576)} MB`;
}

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
  /** `size` is what is still coming ("12 MB", or "" when the manifest has no sizes). */
  show(label: string, frac: number, size = ""): void {
    this.root.style.display = "block";
    this.text.textContent = size ? `${label}  ${size}` : label;
    this.root.style.background = "linear-gradient(transparent,#120f16f0)";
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
  const timer = setTimeout(() => { late = true; bar.show(label, done / total, sizeText(assets.bytesLeft(packs))); }, 250);
  // (a pack that arrives before the moment is up must not flash the bar)
  const tick = () => { done++; if (late) bar.show(label, done / total, sizeText(assets.bytesLeft(packs))); };
  try {
    // A pack that did not come (no connection): one plain line and Retry, then it is asked for again, as often as the player presses Retry.
    for (let todo = [...packs]; todo.length; ) {
      await Promise.all(todo.map((p) => assets.ensurePack(p).then(tick)));
      todo = todo.filter((p) => assets.packFailed(p));
      if (!todo.length) break;
      bar.hide();
      await askRetry();
      for (const p of todo) assets.retryPack(p);
      done = Math.max(0, done - todo.length);
    }
    await assets.preload(list); // loose files in dev, and anything the packs do not hold
  } finally {
    // The bar must not stay on the screen (or flash later) whatever happened.
    clearTimeout(timer);
    bar.hide();
  }
}

/** The failure card (pack_loading_bar.gd `_show_error`): a dimmed screen, "No connection" and a Retry button. Resolves when Retry is pressed. */
export function askRetry(parent: HTMLElement = document.body): Promise<void> {
  return new Promise((resolve) => {
    const cover = document.createElement("div");
    cover.dataset.packRetry = "1";
    cover.style.cssText = "position:fixed;inset:0;z-index:30;background:#0a070cec;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:16px;color:#f6e3a8;font:600 22px Cinzel,Georgia,serif";
    const line = document.createElement("div"); line.textContent = "No connection";
    const btn = document.createElement("button");
    btn.textContent = "Retry";
    btn.style.cssText = "min-width:160px;min-height:44px;font:600 19px Cinzel,Georgia,serif;color:#ecdfc4;background:#2a2230;border:2px solid #e8b84a;border-radius:6px;cursor:pointer";
    btn.onclick = () => { cover.remove(); resolve(); };
    cover.append(line, btn);
    parent.append(cover);
    btn.focus();
  });
}
