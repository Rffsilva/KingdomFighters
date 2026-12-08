import { defineConfig, type Plugin } from "vite";
import { createReadStream, existsSync, statSync } from "node:fs";
import { extname, join, normalize } from "node:path";

// In dev and preview the client reads the repo's real art, audio and (later) packs: /art/<name>.png is ../art/<name>.png, /audio/ is ../audio/.
// A production build gets its files from the Phase 1 atlas packer instead (packs/manifest.json), so nothing here is bundled.
const MIME: Record<string, string> = { ".svg": "image/svg+xml", ".png": "image/png", ".ogg": "audio/ogg", ".bank": "application/octet-stream", ".json": "application/json", ".webp": "image/webp", ".gz": "application/gzip" };
function repoAssets(): Plugin {
  // /packs/ is the atlas packer's output (`npm run atlas`): manifest.json at build/packs/, the sheets under build/packs/packs/.
  const roots: Record<string, string[]> = { "/art/": ["../art/"], "/audio/": ["../audio/"], "/packs/": ["build/packs/packs/", "build/packs/"], "/bundle/": ["build/data/"] };
  const serve = (req: any, res: any, next: any) => {
    const url = decodeURIComponent((req.url ?? "").split("?")[0]);
    for (const [prefix, dirs] of Object.entries(roots)) {
      if (!url.startsWith(prefix)) continue;
      for (const dir of dirs) {
        const file = normalize(join(process.cwd(), dir, url.slice(prefix.length)));
        if (!file.startsWith(normalize(join(process.cwd(), dir))) || !existsSync(file) || !statSync(file).isFile()) continue;
        res.setHeader("Content-Type", MIME[extname(file)] ?? "application/octet-stream");
        createReadStream(file).pipe(res);
        return;
      }
      res.statusCode = 404; res.end("not found"); return;
    }
    next();
  };
  return { name: "repo-assets", configureServer: (s) => void s.middlewares.use(serve), configurePreviewServer: (s) => void s.middlewares.use(serve) };
}

export default defineConfig({
  plugins: [repoAssets()],
  base: "./",
  build: { rollupOptions: { input: { main: "index.html", launcher: "launcher.html", client: "client.html", menus: "menus.html", play: "play.html", training: "training.html", kingdom: "kingdom.html", world: "world.html", survivor: "survivor.html", battles: "battles.html", hub: "hub.html", online: "online.html", tutorial: "tutorial.html" } } },
  server: { host: true },
});
