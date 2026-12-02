// Kingdom Fighters service worker (2026-12-02, docs/tech.md "Installable and offline"). It keeps the CORE of the
// web build, the files that are not content packs, so the game opens with no connection once it has been loaded
// once. tools/web/make_pwa.py writes this file into build/web with the build's id and the file list.
// - One cache per build (`kf-core-<build>`): the page, the engine, the wasm and the core pck of one build are
//   fetched and stored together, so a core is never mixed with another build's files. The new worker installs its
//   own cache first and then takes over (skipWaiting), the old caches go when it activates.
// - Content packs are not touched here: `packs/` and the `kf-pack/` keys live in ContentPacks' own Cache Storage
//   (`kf-packs-v1`), which this worker never deletes. A pack that is not stored fails offline with the plain
//   "No connection" message of the loading bar.
// - A request that asks for a fresh copy (cache: reload / no-store, the page's stale check, version.txt) goes to
//   the network.
const BUILD = "__BUILD__";
const CACHE = "kf-core-" + BUILD;
const PREFIX = "kf-core-";
const FILES = __FILES__;
const SCOPE = self.registration.scope;
const key = (f) => new URL(f, SCOPE).href;

self.addEventListener("install", (event) => {
	event.waitUntil((async () => {
		const cache = await caches.open(CACHE);
		// no-cache: revalidate with the server (a 304 when the browser already holds the file), never a stale copy.
		await Promise.all(FILES.map(async (f) => {
			const r = await fetch(new Request(key(f), { cache: "no-cache" }));
			if (!r.ok) throw new Error("kf sw: " + f + " " + r.status);
			await cache.put(key(f), r);
		}));
		await self.skipWaiting();
	})());
});

self.addEventListener("activate", (event) => {
	event.waitUntil((async () => {
		for (const name of await caches.keys()) {
			if (name.startsWith(PREFIX) && name !== CACHE) await caches.delete(name);
		}
		await self.clients.claim();
	})());
});

self.addEventListener("fetch", (event) => {
	const req = event.request;
	if (req.method !== "GET") return;
	const url = new URL(req.url);
	if (url.origin !== location.origin || !url.href.startsWith(SCOPE)) return;
	if (req.cache === "reload" || req.cache === "no-store") return;
	const name = url.href.slice(SCOPE.length).split("?")[0];
	const file = req.mode === "navigate" && (name === "" || name === "index.html") ? "index.html" : name;
	if (!FILES.includes(file)) return;
	event.respondWith((async () => {
		const hit = await (await caches.open(CACHE)).match(key(file));
		return hit || fetch(req);
	})());
});

self.addEventListener("message", (event) => {
	if (event.data === "kf-build" && event.source) event.source.postMessage({ build: BUILD });
});
