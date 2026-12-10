// Service worker: the game works offline once it has been played. Art, audio, atlas packs and the data bundle are cache-first (they never
// change under the same name: the packer and bundler write new names / the version below changes); pages and scripts are network-first with the cache as fallback.
const VERSION = "kf-next-__BUILD__";
const STATIC = /\/(assets|art|audio|packs|bundle|icons|fonts|pwa)\//;

self.addEventListener("install", () => self.skipWaiting());
self.addEventListener("activate", (e) => {
  e.waitUntil((async () => {
    for (const k of await caches.keys()) if (k !== VERSION) await caches.delete(k);
    await self.clients.claim();
  })());
});
self.addEventListener("fetch", (e) => {
  const req = e.request;
  if (req.method !== "GET" || new URL(req.url).origin !== location.origin) return;
  const cacheFirst = STATIC.test(req.url);
  e.respondWith((async () => {
    const cache = await caches.open(VERSION);
    if (cacheFirst) {
      const hit = await cache.match(req);
      if (hit) return hit;
    }
    try {
      const res = await fetch(req);
      // A full disk or quota (a phone) must not turn into an unhandled rejection of the worker; the file is served from the network all the same.
      if (res.ok) cache.put(req, res.clone()).catch(() => {});
      return res;
    } catch (err) {
      // Offline: the page as it was cached. A page's address carries only a mode or a way back (?from=kingdom, ?mode=duel), never another page, so a
      // visit under an address not seen before (a door's ?from=kingdom, a lesson's link) is answered with the page cached under the same name.
      const hit = (await cache.match(req)) ?? (req.mode === "navigate" ? await cache.match(req, { ignoreSearch: true }) : undefined);
      if (hit) return hit;
      throw err;
    }
  })());
});
