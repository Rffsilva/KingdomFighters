// Service worker: the game works offline once it has been played. Art, audio, atlas packs and the data bundle are cache-first (they never
// change under the same name: the packer and bundler write new names / the version below changes); pages and scripts are network-first with the cache as fallback.
const VERSION = "kf-next-1";
const STATIC = /\/(art|audio|packs|bundle|icons)\//;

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
      if (res.ok) cache.put(req, res.clone());
      return res;
    } catch (err) {
      const hit = await cache.match(req);
      if (hit) return hit;
      throw err;
    }
  })());
});
