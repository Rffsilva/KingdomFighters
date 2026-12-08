// Boot: the sim's data (one gzip bundle, see tools/bundle_data.mjs) installed into the TypeScript sim, and the service worker.
import { installData } from "../gd/data";
import { CLASSES } from "../sim/_registry";
import { GAME_CLASSES } from "../game/_registry";
import { installGameExternals } from "../game/externals";
import { installViewData } from "./view_data";

/** How long the data bundle may take before the page says so and offers a new try (a dead connection never answers). */
export const BOOT_TIMEOUT_MS = 90000;

export async function bootData(url = "bundle/bundle.json.gz", timeoutMs = BOOT_TIMEOUT_MS): Promise<void> {
  const ctl = typeof AbortController !== "undefined" ? new AbortController() : null;
  const timer = setTimeout(() => ctl?.abort(), timeoutMs);
  let text: string;
  try {
    const r = await fetch(url, ctl ? { signal: ctl.signal } : undefined);
    if (!r.ok) throw new Error("no data bundle: run `npm run data && node tools/bundle_data.mjs` in next/");
    if (typeof DecompressionStream === "undefined") throw new Error("This browser is too old to open the game data. Update it and try again.");
    const stream = r.body!.pipeThrough(new DecompressionStream("gzip"));
    text = await new Response(stream).text();
  } catch (e) {
    if (ctl?.signal.aborted) throw new Error("The game data took too long to load.");
    throw e;
  } finally { clearTimeout(timer); }
  const bundle: { res: Record<string, any>; text: Record<string, string> } = JSON.parse(text);
  installData("", { ...CLASSES, ...GAME_CLASSES }, (rel) => bundle.res[rel]);
  installGameExternals((p) => bundle.text[p] ?? null);
  installViewData(bundle.res, bundle.text);
}

/** Offline play: registers public/sw.js in a production build (a dev server must not cache). */
export function registerServiceWorker(): void {
  if (!("serviceWorker" in navigator) || !(import.meta as any).env?.PROD) return;
  navigator.serviceWorker.register("sw.js").catch(() => { /* offline play is a bonus */ });
}
