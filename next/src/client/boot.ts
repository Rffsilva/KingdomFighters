// Boot: the sim's data (one gzip bundle, see tools/bundle_data.mjs) installed into the TypeScript sim, and the service worker.
import { installData } from "../gd/data";
import { CLASSES } from "../sim/_registry";
import { GAME_CLASSES } from "../game/_registry";
import { installGameExternals } from "../game/externals";
import { installViewData } from "./view_data";

export async function bootData(url = "bundle/bundle.json.gz"): Promise<void> {
  const r = await fetch(url);
  if (!r.ok) throw new Error("no data bundle: run `npm run data && node tools/bundle_data.mjs` in next/");
  const stream = r.body!.pipeThrough(new DecompressionStream("gzip"));
  const bundle: { res: Record<string, any>; text: Record<string, string> } = JSON.parse(await new Response(stream).text());
  installData("", { ...CLASSES, ...GAME_CLASSES }, (rel) => bundle.res[rel]);
  installGameExternals((p) => bundle.text[p] ?? null);
  installViewData(bundle.res, bundle.text);
}

/** Offline play: registers public/sw.js in a production build (a dev server must not cache). */
export function registerServiceWorker(): void {
  if (!("serviceWorker" in navigator) || !(import.meta as any).env?.PROD) return;
  navigator.serviceWorker.register("sw.js").catch(() => { /* offline play is a bonus */ });
}
