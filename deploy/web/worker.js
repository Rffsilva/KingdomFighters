// Serves the web build from the R2 bucket `kf-web` on play.kingdomfighters.dev.
// Objects are stored as <build id>/<path>; the object `active` holds the build id
// being served, so a deploy is "upload, then switch `active`" and a rollback is
// switching it back. R2 has no 25 MB file limit (the game's .pck is 235 MB).
let cached = { id: "", at: 0 };

async function activeBuild(env) {
  if (Date.now() - cached.at < 10000 && cached.id) return cached.id;
  const o = await env.BUCKET.get("active");
  if (!o) return "";
  cached = { id: (await o.text()).trim(), at: Date.now() };
  return cached.id;
}

export default {
  async fetch(req, env) {
    if (req.method !== "GET" && req.method !== "HEAD") return new Response("Method not allowed", { status: 405 });
    const url = new URL(req.url);
    let path = decodeURIComponent(url.pathname);
    if (path.endsWith("/")) path += "index.html";
    if (path.includes("..")) return new Response("Bad path", { status: 400 });
    const build = await activeBuild(env);
    if (!build) return new Response("No build deployed", { status: 503 });
    const key = build + path;
    const obj = await env.BUCKET.get(key, { range: req.headers, onlyIf: req.headers });
    if (obj === null) return new Response("Not found", { status: 404 });
    const headers = new Headers();
    obj.writeHttpMetadata?.(headers);
    headers.set("etag", obj.httpEtag);
    headers.set("accept-ranges", "bytes");
    // Pack files carry a content hash in their name: cache them forever. Everything else revalidates (a 304 is free).
    headers.set("cache-control", path.startsWith("/packs/") ? "public, max-age=31536000, immutable" : "no-cache");
    if (!("body" in obj)) return new Response(null, { status: 304, headers });
    let status = 200;
    if (obj.range && req.headers.has("range")) {
      status = 206;
      const r = obj.range;
      const start = r.offset ?? (r.suffix !== undefined ? obj.size - r.suffix : 0);
      const end = r.length !== undefined ? start + r.length - 1 : obj.size - 1;
      headers.set("content-range", `bytes ${start}-${end}/${obj.size}`);
    }
    return new Response(req.method === "HEAD" ? null : obj.body, { status, headers });
  },
};
