// A small static server for a built web export (build/web), shared by tools/web_measure.mjs and
// tools/web_check.mjs (docs/commands.md, "web_measure"). It behaves like GitHub Pages where it matters:
// text types (html, js, wasm, json) are sent gzip-encoded, the .pck raw, `Cache-Control: max-age=600` and an ETag
// (a conditional request gets a 304). On top: counts the bytes it sent, can limit the speed (`mbit`, one budget
// shared by all downloads), refuse the next requests that match a pattern (a pack the server "refuses once") and
// be stopped and started again on the same port (offline).
//
//   import { serve } from "./web_serve.mjs";
//   const s = await serve("build/web", { mbit: 20 });   // s.url, s.stats, s.refuse(re, n), s.stop(), s.start()

import http from "node:http";
import fs from "node:fs";
import path from "node:path";
import zlib from "node:zlib";

const TYPES = {
	".html": "text/html; charset=utf-8", ".js": "text/javascript", ".wasm": "application/wasm",
	".json": "application/json", ".webmanifest": "application/manifest+json", ".png": "image/png",
	".pck": "application/octet-stream", ".txt": "text/plain", ".svg": "image/svg+xml", ".ico": "image/x-icon",
};
const GZIP = new Set([".html", ".js", ".wasm", ".json", ".webmanifest", ".txt", ".svg"]);

export async function serve(dir, opts = {}) {
	const root = path.resolve(dir);
	const state = {
		mbit: opts.mbit || 0, port: opts.port || 0,
		stats: { bytes: 0, requests: 0, files: {} }, refusals: [], gz: new Map(), budget: 0,
	};
	const sockets = new Set();
	let server = null;

	// One download budget shared by every response: refilled 50 times a second.
	const pumps = [];
	setInterval(() => {
		if (!state.mbit) return;
		state.budget = Math.min(state.budget + (state.mbit * 125000) / 50, state.mbit * 125000);
		while (state.budget > 0 && pumps.length) {
			const p = pumps[0];
			const n = Math.min(p.buf.length - p.at, state.budget, 65536);
			p.res.write(p.buf.subarray(p.at, p.at + n));
			p.at += n;
			state.budget -= n;
			if (p.at >= p.buf.length) { p.res.end(); pumps.shift(); }
		}
	}, 20).unref();

	function handler(req, res) {
		const url = new URL(req.url, "http://x");
		let rel = decodeURIComponent(url.pathname);
		if (rel.endsWith("/")) rel += "index.html";
		const file = path.join(root, rel);
		const hit = state.refusals.find((r) => r.n > 0 && r.re.test(rel));
		if (hit) {
			hit.n--;
			hit.seen++;
			res.writeHead(503, { "content-type": "text/plain" });
			res.end("refused");
			return;
		}
		if (!file.startsWith(root) || !fs.existsSync(file) || fs.statSync(file).isDirectory()) {
			res.writeHead(404, { "content-type": "text/plain" });
			res.end("not found");
			return;
		}
		const st = fs.statSync(file);
		const ext = path.extname(file);
		const etag = `"${st.size.toString(16)}-${Math.floor(st.mtimeMs).toString(16)}"`;
		const headers = {
			"content-type": TYPES[ext] || "application/octet-stream",
			"cache-control": "max-age=600", etag, "accept-ranges": "none",
		};
		if (req.headers["if-none-match"] === etag) {
			res.writeHead(304, headers);
			res.end();
			return;
		}
		let body = fs.readFileSync(file);
		if (GZIP.has(ext) && /gzip/.test(req.headers["accept-encoding"] || "")) {
			if (!state.gz.has(file + etag)) state.gz.set(file + etag, zlib.gzipSync(body, { level: 6 }));
			body = state.gz.get(file + etag);
			headers["content-encoding"] = "gzip";
		}
		headers["content-length"] = body.length;
		state.stats.bytes += body.length;
		state.stats.requests++;
		state.stats.files[rel] = (state.stats.files[rel] || 0) + body.length;
		res.writeHead(200, headers);
		if (req.method === "HEAD") { res.end(); return; }
		if (state.mbit) pumps.push({ res, buf: body, at: 0 });
		else res.end(body);
	}

	function start() {
		return new Promise((ok) => {
			server = http.createServer(handler);
			server.on("connection", (s) => { sockets.add(s); s.on("close", () => sockets.delete(s)); });
			server.listen(state.port, "127.0.0.1", () => { state.port = server.address().port; ok(); });
		});
	}
	await start();
	return {
		get url() { return `http://127.0.0.1:${state.port}/`; },
		stats: state.stats,
		resetStats() { state.stats.bytes = 0; state.stats.requests = 0; state.stats.files = {}; },
		setMbit(m) { state.mbit = m; },
		/** The next `n` requests whose path matches `re` get a 503. Returns the record (`seen` counts). */
		refuse(re, n = 1) { const r = { re, n, seen: 0 }; state.refusals.push(r); return r; },
		start,
		stop() { return new Promise((ok) => { for (const s of sockets) s.destroy(); pumps.length = 0; server.close(() => ok()); }); },
	};
}
