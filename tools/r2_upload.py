#!/usr/bin/env python3
"""Uploads a folder to the R2 bucket kf-web under <prefix>/ with wrangler, 6 at a time.
Usage: r2_upload.py <dir> <prefix> [--gzip-wasm]
Files go up as they are; Cloudflare compresses the wasm and text at the edge (a stored gzip got double-encoded)."""
import mimetypes, os, shutil, subprocess, sys, tempfile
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
    for attempt in range(3):
        r = subprocess.run(cmd, capture_output=True, text=True)
        if r.returncode == 0:
            return key
    sys.exit(f"upload failed: {key}\n{r.stdout[-400:]}{r.stderr[-400:]}")

def main():
    src, prefix = sys.argv[1], sys.argv[2].strip("/")
    tmp = tempfile.mkdtemp()
    jobs = []
    for root, _, files in os.walk(src):
        for f in files:
            p = os.path.join(root, f)
            rel = os.path.relpath(p, src).replace(os.sep, "/")
            jobs.append((f"{prefix}/{rel}", p, ctype(p), None))
    jobs.sort(key=lambda j: -os.path.getsize(j[1]))
    with ThreadPoolExecutor(6) as ex:
        for n, k in enumerate(ex.map(put, jobs), 1):
            if n % 20 == 0 or n == len(jobs):
                print(f"{n}/{len(jobs)} uploaded", flush=True)
    shutil.rmtree(tmp)

main()
