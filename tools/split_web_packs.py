#!/usr/bin/env python3
"""Splits the web export's index.pck into a small core pck and content packs (docs/tech.md, "Content packs").

Run after `godot --headless --path . --export-release "Web" build/web/index.html`:

    python3 tools/split_web_packs.py [--web build/web] [--config data/packs/packs.json]
                                     [--max-pack-mb 15] [--max-core-mb 20] [--table out.md]

Every file of the export belongs to one source path (art/x.png for art/x.png.import and the .ctex it names, a
scene's .remap and its exported .scn, a plain file for itself). A source whose res:// path starts with one of a
pack's prefixes (data/packs/packs.json: res:// directories ending in /, or single files; the deepest wins) goes to that pack, everything else stays in the
core. The core's index.pck gets one more file, data/packs/manifest.json (id, file, bytes, prefixes, after), which
`ContentPacks` reads at start: the manifest and the packs always come from the same build. Packs are named
`packs/<id>-<hash>.pck` (the hash of the content, so a pack kept on the device is never stale). Deterministic:
the same export and config give the same bytes. Exit 1 on a broken config, 2 when a pack or the core is too big.
"""
import argparse
import hashlib
import io
import json
import multiprocessing
import os
import re
import struct
import sys
import time
import zlib

ALIGN = 16
HEADER_RESERVED = 16
FLAG_REL_FILEBASE = 2
MANIFEST_PATH = "data/packs/manifest.json"


class Entry:
    def __init__(self, path, size, md5, flags, data):
        self.path = path
        self.size = size
        self.md5 = md5
        self.flags = flags
        self.data = data


def read_pck(blob):
    """-> (header fields, [Entry]) of a Godot 4 pck (format 2 to 4, no encryption)."""
    if blob[:4] != b"GDPC":
        raise SystemExit("not a pck")
    fmt, major, minor, patch, flags = struct.unpack("<5I", blob[4:24])
    if fmt < 2 or fmt > 4:
        raise SystemExit("pck format %d not supported" % fmt)
    file_base, dir_offset = struct.unpack("<QQ", blob[24:40])
    if flags & 1:
        raise SystemExit("an encrypted directory is not supported")
    if not flags & FLAG_REL_FILEBASE:
        file_base = 0
    p = dir_offset
    (count,) = struct.unpack("<I", blob[p:p + 4])
    p += 4
    entries = []
    for _ in range(count):
        (length,) = struct.unpack("<I", blob[p:p + 4])
        p += 4
        path = blob[p:p + length].rstrip(b"\0").decode("utf-8")
        p += length
        off, size = struct.unpack("<QQ", blob[p:p + 16])
        p += 16
        md5 = blob[p:p + 16]
        p += 16
        (eflags,) = struct.unpack("<I", blob[p:p + 4])
        p += 4
        if eflags & 1:
            raise SystemExit("encrypted file %s not supported" % path)
        if path.startswith("res://"):
            path = path[6:]
        entries.append(Entry(path, size, md5, eflags, blob[file_base + off:file_base + off + size]))
    return (fmt, major, minor, patch), entries


def write_pck(version, entries):
    """The bytes of a pck holding `entries` (sorted by path, 16 byte aligned)."""
    entries = sorted(entries, key=lambda e: e.path)
    header_size = 4 + 5 * 4 + 16 + HEADER_RESERVED * 4
    file_base = (header_size + ALIGN - 1) // ALIGN * ALIGN
    body = bytearray()
    offsets = []
    for e in entries:
        pad = (-(file_base + len(body))) % ALIGN
        body += b"\0" * pad
        offsets.append(len(body))
        body += e.data
    dir_offset = file_base + len(body)
    d = bytearray(struct.pack("<I", len(entries)))
    for e, off in zip(entries, offsets):
        raw = e.path.encode("utf-8")
        padded = raw + b"\0" * ((-len(raw)) % 4)
        d += struct.pack("<I", len(padded)) + padded
        d += struct.pack("<QQ", off, len(e.data)) + hashlib.md5(e.data).digest() + struct.pack("<I", 0)
    head = b"GDPC" + struct.pack("<5I", version[0], version[1], version[2], version[3], FLAG_REL_FILEBASE)
    head += struct.pack("<QQ", file_base, dir_offset) + b"\0" * (HEADER_RESERVED * 4)
    head += b"\0" * (file_base - len(head))
    return bytes(head) + bytes(body) + bytes(d)


_RES = re.compile(r'"res://([^"]+)"')


def owned_files(entry):
    """The export files an .import or .remap entry points to (its imported or exported result)."""
    text = entry.data.decode("utf-8", "replace")
    found = []
    for line in text.splitlines():
        if line.startswith("path") or line.startswith("dest_files"):
            found += _RES.findall(line)
    return found


CTEX_HEADER = 56  # "GST2" header (52 bytes) + the payload length; the payload is one WebP when the format field is 2


def ctex_webp(data):
    """The lossless WebP payload of a .ctex (bytes) or None when the file is another kind (PNG, lossy, mipmaps, VRAM)."""
    if len(data) < CTEX_HEADER + 16 or data[:4] != b"GST2":
        return None
    fmt, _w, _h, mipmaps = struct.unpack("<IHHI", data[36:48])
    (size,) = struct.unpack("<I", data[52:56])
    if fmt != 2 or mipmaps != 0 or CTEX_HEADER + size != len(data):
        return None
    payload = data[CTEX_HEADER:]
    if payload[:4] != b"RIFF" or payload[8:16] != b"WEBPVP8L":
        return None
    return payload


def _recompress(job):
    """(data, method) -> new ctex bytes, or the same data when no smaller. Bit-exact: both payloads are decoded
    (RGBA, hidden colour under alpha 0 included) and any difference raises."""
    data, method = job
    from PIL import Image
    payload = ctex_webp(data)
    out = io.BytesIO()
    old = Image.open(io.BytesIO(payload))
    old.load()
    old.convert("RGBA").save(out, "WEBP", lossless=True, quality=100, method=method, exact=True)
    new = out.getvalue()
    if len(new) >= len(payload):
        return data
    a = Image.open(io.BytesIO(payload)).convert("RGBA")
    b = Image.open(io.BytesIO(new)).convert("RGBA")
    if a.size != b.size or a.tobytes() != b.tobytes():
        raise ValueError("re-encoded WebP differs from the original")
    return data[:52] + struct.pack("<I", len(new)) + new


def recompress_textures(entries, method=5, workers=0):
    """Re-encodes every lossless-WebP .ctex at a stronger effort (same pixels, checked), once per distinct content.
    -> bytes saved."""
    todo = {}
    for e in entries:
        if e.path.endswith(".ctex") and e.data not in todo and ctex_webp(e.data) is not None:
            todo[e.data] = None
    datas = list(todo)
    workers = workers or os.cpu_count() or 1
    if workers > 1 and len(datas) > 8:
        with multiprocessing.Pool(workers) as pool:
            results = pool.map(_recompress, [(d, method) for d in datas], chunksize=16)
    else:
        results = [_recompress((d, method)) for d in datas]
    done = dict(zip(datas, results))
    saved = 0
    for e in entries:
        if e.data in done and e.path.endswith(".ctex"):
            new = done[e.data]
            saved += len(e.data) - len(new)
            e.data, e.size = new, len(new)
            e.md5 = hashlib.md5(new).digest()
    return saved


def dedupe_textures(groups):
    """Stores identical .ctex once per group (a pack or the core): the others are dropped and the .import / .remap
    entries that named them name the kept file. -> bytes saved. Fails when an entry names a file of another group."""
    saved = 0
    for files in groups.values():
        kept = {}
        rename = {}
        for e in sorted(files, key=lambda e: e.path):
            if e.path.endswith(".ctex"):
                if e.data in kept:
                    rename[e.path] = kept[e.data]
                else:
                    kept[e.data] = e.path
        if not rename:
            continue
        for e in files:
            if e.path.endswith((".import", ".remap")):
                text = e.data.decode("utf-8")
                new = text
                for dup, keep in rename.items():
                    new = new.replace("res://" + dup + '"', "res://" + keep + '"')
                if new != text:
                    e.data = new.encode("utf-8")
                    e.size = len(e.data)
                    e.md5 = hashlib.md5(e.data).digest()
        saved += sum(e.size for e in files if e.path in rename)
        files[:] = [e for e in files if e.path not in rename]
    return saved


def check_owned(groups):
    """Every file an .import or .remap names is in the same group (so the pack that has the entry has its file)."""
    for pid, files in groups.items():
        have = {e.path for e in files}
        for e in files:
            if e.path.endswith((".import", ".remap")):
                for dest in owned_files(e):
                    if dest.startswith(".godot/") and dest.endswith(".ctex") and dest not in have:
                        raise SystemExit("%s names %s, which is not in the same pack (%r)" % (e.path, dest, pid))


def load_config(path):
    with open(path) as f:
        cfg = json.load(f)
    packs = cfg.get("packs", {})
    rules = {}
    for pid, spec in packs.items():
        if not re.fullmatch(r"[a-z0-9_]+", pid):
            raise SystemExit("pack id %r: use a-z, 0-9 and _" % pid)
        for prefix in spec.get("prefixes", []):
            if not prefix.startswith("res://"):
                raise SystemExit("pack %s: prefix %r must start with res://" % (pid, prefix))
            if prefix in rules:
                raise SystemExit("%s is in packs %s and %s" % (prefix, rules[prefix], pid))
            rules[prefix] = pid
        for after in spec.get("after", []):
            if after not in packs:
                raise SystemExit("pack %s: after %r is not a pack" % (pid, after))
    return packs, rules, cfg.get("idle", [])


def pack_for(source, rules):
    """The pack of a source path: `rules` maps a res:// directory (trailing /) or file to a pack id; the file itself,
    then its directories from the deepest, decide (the same lookup as ContentPacks.pack_of)."""
    path = "res://" + source
    if path in rules:
        return rules[path]
    while "/" in path[6:]:
        path = path[:path.rindex("/")]
        if path + "/" in rules:
            return rules[path + "/"]
    return ""


def split(entries, rules):
    """-> ({pack id or "": [Entry]}, {source path: bytes}): each export file with the pack of its source ("" is the core)."""
    by_path = {e.path: e for e in entries}
    owner_of = {}  # export file -> source path
    for e in entries:
        if e.path.endswith(".import") or e.path.endswith(".remap"):
            source = e.path.rsplit(".", 1)[0]
            for dest in owned_files(e):
                if dest in by_path:
                    owner_of.setdefault(dest, source)
    groups = {}
    sizes = {}
    for e in entries:
        source = owner_of.get(e.path)
        if source is None:
            source = e.path.rsplit(".", 1)[0] if e.path.endswith((".import", ".remap")) else e.path
        sizes[source] = sizes.get(source, 0) + e.size
        pid = pack_for(source, rules)
        groups.setdefault(pid, []).append(e)
    return groups, sizes


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--web", default="build/web")
    ap.add_argument("--config", default="data/packs/packs.json")
    ap.add_argument("--max-pack-mb", type=float, default=15.0)
    ap.add_argument("--max-core-mb", type=float, default=0.0,
            help="fail when the core download (index.pck + index.wasm, gzip-compressed as a web server sends them) "
                 "is bigger, in MB of 1,000,000 bytes (0: no check)")
    ap.add_argument("--no-squeeze", action="store_true", help="skip the lossless squeeze (WebP re-encode, identical textures stored once)")
    ap.add_argument("--webp-method", type=int, default=5, help="libwebp lossless effort 0 to 6 (6 is about 4 times slower than 5 for 1 percent)")
    ap.add_argument("--workers", type=int, default=0, help="processes for the WebP re-encode (0: all cores)")
    ap.add_argument("--sizes-json", default="", help="write the export size of every source path here (gen_content_packs.py)")
    ap.add_argument("--table", default="", help="write the sizes table (markdown) here")
    args = ap.parse_args()

    pck_path = os.path.join(args.web, "index.pck")
    packs, rules, idle = load_config(args.config)
    with open(pck_path, "rb") as f:
        version, entries = read_pck(f.read())
    old = [e for e in entries if e.path == MANIFEST_PATH]
    if old:
        # Already split (a new packs.json to try without exporting again): put the packs back first.
        entries = [e for e in entries if e.path != MANIFEST_PATH]
        for p in json.loads(old[0].data)["packs"]:
            with open(os.path.join(args.web, p["file"]), "rb") as f:
                entries += read_pck(f.read())[1]
    if not args.no_squeeze:
        t0 = time.time()
        saved_a = recompress_textures(entries, args.webp_method, args.workers)
        print("squeeze: WebP re-encode saved %.1f MiB in %.0f s" % (saved_a / 1048576, time.time() - t0))
    groups, sizes = split(entries, rules)
    if not args.no_squeeze:
        saved_b = dedupe_textures(groups)
        print("squeeze: identical textures stored once saved %.1f MiB" % (saved_b / 1048576))
    check_owned(groups)
    if args.sizes_json:
        with open(args.sizes_json, "w") as f:
            json.dump(sizes, f)

    out_dir = os.path.join(args.web, "packs")
    os.makedirs(out_dir, exist_ok=True)
    for name in os.listdir(out_dir):
        if name.endswith(".pck"):
            os.remove(os.path.join(out_dir, name))
    manifest = {"version": 1, "packs": [], "idle": []}
    rows = []
    too_big = []
    for pid in packs:  # the order of the config
        files = groups.get(pid, [])
        if not files:
            continue
        blob = write_pck(version, files)
        digest = hashlib.sha1(blob).hexdigest()[:10]
        name = "%s-%s.pck" % (pid, digest)
        with open(os.path.join(out_dir, name), "wb") as f:
            f.write(blob)
        spec = packs[pid]
        # The music a pack holds, by name: a place may name a track that has no file, and a track in a pack that has
        # not come yet must still be told from one that does not exist.
        oggs = sorted("res://" + e.path[:-len(".import")] for e in files if e.path.endswith(".ogg.import"))
        manifest["packs"].append({"id": pid, "file": "packs/" + name, "bytes": len(blob),
                "prefixes": spec.get("prefixes", []), "after": spec.get("after", []), "oggs": oggs})
        rows.append((pid, len(blob), len(files)))
        if len(blob) > args.max_pack_mb * 1048576:
            too_big.append(pid)
    manifest["idle"] = [pid for pid in idle if pid in {p["id"] for p in manifest["packs"]}]
    manifest_bytes = (json.dumps(manifest, indent=1, sort_keys=True) + "\n").encode()
    core_files = groups.get("", []) + [Entry(MANIFEST_PATH, len(manifest_bytes), b"", 0, manifest_bytes)]
    core = write_pck(version, core_files)
    with open(pck_path, "wb") as f:
        f.write(core)
    # The page's own list of file sizes (progress only).
    html_path = os.path.join(args.web, "index.html")
    if os.path.exists(html_path):
        with open(html_path, encoding="utf-8") as f:
            html = f.read()
        html = re.sub(r'("index\.pck":)\d+', lambda m: m.group(1) + str(len(core)), html)
        with open(html_path, "w", encoding="utf-8") as f:
            f.write(html)

    wasm = os.path.join(args.web, "index.wasm")
    wasm_bytes = os.path.getsize(wasm) if os.path.exists(wasm) else 0
    # What the browser downloads: the server gzips the wasm; the pck is mostly pictures and sound (little to gain).
    wire = len(zlib.compress(core, 6))
    if wasm_bytes:
        with open(wasm, "rb") as f:
            wire += len(zlib.compress(f.read(), 6))
    lines = ["| pack | MiB | files |", "|---|---:|---:|", "| core index.pck | %.1f | %d |" % (len(core) / 1048576, len(core_files)),
            "| index.wasm | %.1f | |" % (wasm_bytes / 1048576)]
    lines.append("| **core download, gzip (%.1f MB of 1,000,000 bytes)** | **%.1f** | |" % (wire / 1e6, wire / 1048576))
    for pid, size, count in sorted(rows, key=lambda r: -r[1]):
        lines.append("| %s | %.1f | %d |" % (pid, size / 1048576, count))
    lines.append("| %d packs, %.1f MB in all | %.1f | |" % (len(rows), sum(r[1] for r in rows) / 1048576,
            (len(core) + sum(r[1] for r in rows)) / 1048576))
    table = "\n".join(lines)
    print(table)
    if args.table:
        with open(args.table, "w") as f:
            f.write(table + "\n")
    unknown = [pid for pid in groups if pid and pid not in packs]
    if unknown:
        print("unknown packs", unknown, file=sys.stderr)
        return 1
    if too_big:
        print("packs over %.0f MB: %s" % (args.max_pack_mb, ", ".join(too_big)), file=sys.stderr)
        return 2
    if args.max_core_mb and wire > args.max_core_mb * 1e6:
        print("the core download is %.1f MB, over %.0f MB" % (wire / 1e6, args.max_core_mb), file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main())
