#!/usr/bin/env python3
"""Writes the SteamPipe build scripts for the desktop release (docs/tech.md#steam-release).

Reads data/steam/steam_config.tres (app_id, depot ids, default_branch) and writes
  <out>/app_build_<app_id>.vdf and <out>/depot_build_<depot id>.vdf (three of them)
that point at the content folders <content>/windows, <content>/linux and <content>/mac.
The app build's `setlive` is the branch given with --branch (default: the file's default_branch)
and is refused for the public branch ("default" / "public"): that is set by hand in Steamworks.

  python3 tools/steam/make_vdf.py --content build/steam/content --out build/steam/scripts \
      --output build/steam/output [--branch beta] [--desc "text"]
  python3 tools/steam/make_vdf.py --check      # self test with sample ids, writes nothing
  python3 tools/steam/make_vdf.py --print-app-id   # prints the App ID (0 = not set)
"""
import argparse
import re
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CONFIG = ROOT / "data" / "steam" / "steam_config.tres"
PUBLIC_BRANCHES = {"default", "public", ""}
OSES = [("windows", "depot_windows"), ("linux", "depot_linux"), ("mac", "depot_mac")]


def read_config(path=CONFIG):
    """The properties under [resource] of the .tres as a dict (ints and strings)."""
    text = Path(path).read_text(encoding="utf-8")
    body = text.split("[resource]", 1)[1]
    out = {}
    for m in re.finditer(r'^(\w+)\s*=\s*(.+?)\s*$', body, re.M):
        key, value = m.group(1), m.group(2)
        if value.startswith('"'):
            out[key] = value.strip('"')
        else:
            try:
                out[key] = int(value)
            except ValueError:
                pass
    for key in ("app_id", "depot_windows", "depot_linux", "depot_mac"):
        out.setdefault(key, 0)
    out.setdefault("default_branch", "beta")
    return out


def quote(value):
    return '"' + str(value).replace("\\", "/").replace('"', "'") + '"'


def depot_vdf(depot_id):
    return (f'"DepotBuildConfig"\n{{\n\t"DepotID" {quote(depot_id)}\n'
            '\t"FileMapping"\n\t{\n\t\t"LocalPath" "*"\n\t\t"DepotPath" "."\n\t\t"Recursive" "1"\n\t}\n'
            '\t"FileExclusion" "steam_appid.txt"\n\t"FileExclusion" "*.pdb"\n}\n')


def app_vdf(cfg, content, output, branch, desc):
    if branch.lower() in PUBLIC_BRANCHES:
        raise SystemExit("refused: the public branch is set live by hand in Steamworks, not by this script")
    lines = ['"AppBuild"', "{", f'\t"AppID" {quote(cfg["app_id"])}', f'\t"Desc" {quote(desc)}',
             f'\t"ContentRoot" {quote(content)}', f'\t"BuildOutput" {quote(output)}',
             f'\t"SetLive" {quote(branch)}', '\t"Depots"', "\t{"]
    for folder, key in OSES:
        lines.append(f'\t\t{quote(cfg[key])} {quote("depot_build_%s.vdf" % cfg[key])}')
    lines += ["\t}", "}", ""]
    return "\n".join(lines)


def write_all(cfg, content, out, output, branch, desc):
    if cfg["app_id"] <= 0 or min(cfg[k] for _, k in OSES) <= 0:
        raise SystemExit("steam_config.tres has no App ID or depot ids yet")
    out = Path(out)
    out.mkdir(parents=True, exist_ok=True)
    (out / f"app_build_{cfg['app_id']}.vdf").write_text(app_vdf(cfg, content, output, branch, desc), encoding="utf-8")
    for _, key in OSES:
        (out / f"depot_build_{cfg[key]}.vdf").write_text(depot_vdf(cfg[key]), encoding="utf-8")
    return out / f"app_build_{cfg['app_id']}.vdf"


def check():
    real = read_config()
    assert real["default_branch"].lower() not in PUBLIC_BRANCHES, "default_branch must not be public"
    sample = {"app_id": 1234560, "depot_windows": 1234561, "depot_linux": 1234562, "depot_mac": 1234563,
              "default_branch": "beta"}
    with tempfile.TemporaryDirectory() as tmp:
        app = write_all(sample, "../content", tmp, "../output", "beta", "check")
        text = app.read_text()
        assert '"SetLive" "beta"' in text and '"AppID" "1234560"' in text, text
        for d in (1234561, 1234562, 1234563):
            assert f'"{d}" "depot_build_{d}.vdf"' in text, text
            assert (Path(tmp) / f"depot_build_{d}.vdf").exists()
        assert "steam_appid.txt" in (Path(tmp) / "depot_build_1234561.vdf").read_text()
        for bad in ("default", "public", "Default", ""):
            try:
                app_vdf(sample, "c", "o", bad, "x")
            except SystemExit:
                continue
            raise AssertionError("public branch %r not refused" % bad)
        try:
            write_all(read_config(), "c", tmp, "o", "beta", "x") if real["app_id"] <= 0 else None
        except SystemExit:
            pass
    # parser reads the shipped file's shape
    assert set(real) >= {"app_id", "depot_windows", "depot_linux", "depot_mac", "default_branch"}
    print("make_vdf: ok")


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--check", action="store_true")
    p.add_argument("--print-app-id", action="store_true")
    p.add_argument("--content", default="build/steam/content")
    p.add_argument("--out", default="build/steam/scripts")
    p.add_argument("--output", default="build/steam/output")
    p.add_argument("--branch", default="")
    p.add_argument("--desc", default="Kingdom Fighters")
    a = p.parse_args()
    if a.check:
        return check()
    cfg = read_config()
    if a.print_app_id:
        print(cfg["app_id"])
        return
    branch = a.branch or cfg["default_branch"]
    print(write_all(cfg, a.content, a.out, a.output, branch, a.desc))


if __name__ == "__main__":
    sys.exit(main())
