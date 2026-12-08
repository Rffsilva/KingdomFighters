#!/usr/bin/env python3
"""Uploads a folder to the R2 bucket kf-web under <prefix>/ with wrangler, 6 at a time.
Usage: r2_upload.py <dir> <prefix> [--gzip-wasm]
Files go up as they are; Cloudflare compresses the wasm and text at the edge (a stored gzip got double-encoded)."""
import mimetypes, os, subprocess, sys, time
from concurrent.futures import ThreadPoolExecutor

BUCKET = "kf-web"
TYPES = {".wasm": "application/wasm", ".pck": "application/octet-stream", ".js": "text/javascript",
         ".mjs": "text/javascript", ".webmanifest": "application/manifest+json", ".webp": "image/webp",
         ".ogg": "audio/ogg", ".json": "application/json", ".wav": "audio/wav", ".svg": "image/svg+xml"}

def ctype(p):
    ext = os.path.splitext(p)[1].lower()
    return TYPES.get(ext) or mimetypes.guess_type(p)[0] or "application/octet-stream"

def put(args):
    key, path, ct, enc = args
    cmd = ["wrangler", "r2", "object", "put", f"{BUCKET}/{key}", "--remote", "--file", path, "--content-type", ct]
    if enc:
        cmd += ["--content-encoding", enc]
    for attempt in range(6):
        r = subprocess.run(cmd, capture_output=True, text=True)
        if r.returncode == 0:
            return key
        time.sleep(5 * (attempt + 1))  # a dropped connection or a Mac waking up
    sys.exit(f"upload failed: {key}\n{r.stdout[-400:]}{r.stderr[-400:]}")

def main():
    src, prefix = sys.argv[1], sys.argv[2].strip("/")
    jobs = []
    for root, _, files in os.walk(src):
        for f in files:
            p = os.path.join(root, f)
            rel = os.path.relpath(p, src).replace(os.sep, "/")
            jobs.append((f"{prefix}/{rel}", p, ctype(p), None))
    jobs.sort(key=lambda j: -os.path.getsize(j[1]))
    # Pages and the service worker go last, so a failed upload never leaves a new page pointing at missing files.
    entry = lambda j: j[0].endswith((".html", "/sw.js"))
    n = 0
    for batch in ([j for j in jobs if not entry(j)], [j for j in jobs if entry(j)]):
        with ThreadPoolExecutor(6) as ex:
            for _ in ex.map(put, batch):
                n += 1
                if n % 20 == 0 or n == len(jobs):
                    print(f"{n}/{len(jobs)} uploaded", flush=True)

main()
