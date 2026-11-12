"""Reads each sample pack's OpenGameArt.org page (title, Author, Submitter, licences) into meta.json,
for tools/audio/sample_cut.py's licence check and SOURCES.md.

  python3 -I tools/audio/sample_pages.py <pages folder> <slug> [<slug> ...]

Fetches https://opengameart.org/content/<slug> with curl into <pages folder>/<slug>.html when it is
not there yet, then parses every page in the folder. Pages are data: only read with regular expressions.
"""
import html
import json
import os
import re
import subprocess
import sys


def parse(text):
    title = re.search(r"<title>([^<|]+)", text).group(1).strip()
    a = re.search(r"field-name-author-submitter.*?<span class='username'>(.*?)</span>(.*?)</div>", text, re.S)
    author = html.unescape(re.sub("<[^>]+>", "", a.group(1)).strip()) if a else "?"
    sub = re.search(r"Submitted by <strong><a[^>]*>([^<]+)", a.group(2)) if a else None
    lic = re.search(r"field-name-field-art-licenses.*?field-name-collect|field-name-field-art-licenses.{0,3000}", text, re.S)
    return dict(title=html.unescape(title), author=author, submitter=html.unescape(sub.group(1)) if sub else author,
                licenses=re.findall(r"license-name'>([^<]+)", lic.group(0)) if lic else [])


def main():
    folder, slugs = sys.argv[1], sys.argv[2:]
    os.makedirs(folder, exist_ok=True)
    for slug in slugs:
        path = os.path.join(folder, slug + ".html")
        if not os.path.exists(path) or not os.path.getsize(path):
            subprocess.run(["curl", "-sS", "-m", "30", "-o", path, "https://opengameart.org/content/" + slug], check=True)
    meta = {}
    for f in sorted(os.listdir(folder)):
        if f.endswith(".html"):
            meta[f[:-5]] = parse(open(os.path.join(folder, f), encoding="utf8", errors="replace").read())
            print(f[:-5], meta[f[:-5]])
    with open(os.path.join(folder, "meta.json"), "w") as f:
        json.dump(meta, f, indent=1)


if __name__ == "__main__":
    main()
