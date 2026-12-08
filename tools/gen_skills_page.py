#!/usr/bin/env python3
"""Write the page that lists the project's custom Claude skills.

Reads every .claude/skills/*/SKILL.md (name and description from the front matter)
and writes docs/content/skills-list.html, which is published as an Artifact.
Run it after creating or editing a skill, then republish: see the todo-on-close skill.

    python3 tools/gen_skills_page.py
"""
import html
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SKILLS = ROOT / ".claude" / "skills"
OUT = ROOT / "docs" / "content" / "skills-list.html"

# Skills that are not weapon families, by group, in display order.
GROUPS = [
    ("Skills (Specials, Supers, Ultimates)", "How a new Skill is designed, charted and built.",
     ["create-skill", "create-special", "create-super", "create-skill-tree"]),
    ("Menus and controls", "How a menu is built so a gamepad can use it.",
     ["controller-menus"]),
    ("Art, UI and icons", "How sprites, animation, menus and icons are made in the game's own pipeline.",
     ["create-sprite", "create-animation", "impact-pass", "create-ui", "create-mobile-controls", "create-icon"]),
    ("Art revamp", "The look's rules, fixed before and after shots, automatic checks, trying a new look, rolling it out and reviewing the whole game (started 2026-11-05).",
     ["art-bible", "look-book", "art-audit", "style-frames", "restyle-pass", "art-review", "depth-pass", "hit-look-audit", "create-npc", "monster-art"]),
    ("Sound and music", "The sound's rules (dark, dangerous, heavy), its numbers and listening files, making a sound, trying a new direction, rolling it out and reviewing it all (started 2026-11-07).",
     ["sound-bible", "sound-audit", "create-sound", "sound-frames", "resound-pass", "sound-review"]),
    ("Armor and dungeons", "Wearable gear and procedurally generated maps.",
     ["create-armor", "create-gear-cut", "create-dungeon"]),
    ("Kingdom and castle", "How something the Kingdom builds or buys is added: buildings, the estate, the Great Tree.",
     ["create-castle-building", "create-trade", "create-quest"]),
    ("Project workflow", "Run by the coordinator or by every thread, not tied to one piece of content. add-anything is the checklist for whatever a thread adds.",
     ["add-anything", "todo-on-close", "todo-ready", "next-steps", "deploy-new-development", "tutorial-update",
      "pre-merge-check", "ui-shots", "data-sync", "docs-sync", "balance-pass", "gameplay-review", "thread-handoff", "skill-scout", "fable-orchestrator", "mac-testing", "performance-pass", "project-hal"]),
]
WEAPON_RE = re.compile(r"^Create a new (?P<weapon>[^()]+?) for Kingdom Fighters \((?P<arch>[^,;]+), (?P<stats>[^;]+); (?P<types>[^;]+); (?P<hands>[^)]+)\)")
WHEN_RE = re.compile(r"(?:(?<=[.)])\s+|^)(Use (?:this|it|whenever|when)\b.*)$", re.S)


def front_matter(path):
    text = path.read_text(encoding="utf-8")
    m = re.match(r"---\n(.*?)\n---\n", text, re.S)
    if not m:
        sys.exit(f"{path}: no front matter")
    fields = {}
    for line in m.group(1).splitlines():
        k, _, v = line.partition(":")
        fields[k.strip()] = v.strip()
    if "name" not in fields or "description" not in fields:
        sys.exit(f"{path}: front matter needs name and description")
    return fields


def split_description(desc):
    m = WHEN_RE.search(desc)
    if not m:
        return desc, ""
    when = re.sub(r"^Use (?:(?:this|it) )?(?:whenever|when) ", "", m.group(1).strip())
    return desc[:m.start()].strip(), when[:1].upper() + when[1:]


def esc(s):
    return html.escape(s, quote=True)


def row(name, what, when, chips=()):
    chip_html = "".join(f'<span class="chip">{esc(c)}</span>' for c in chips)
    when_html = f'<p class="when"><b>Use when</b> {esc(when)}</p>' if when else ""
    hay = esc(" ".join([name, what, when, *chips]).lower())
    return f'''<li class="skill" data-hay="{hay}">
  <div class="head"><code>{esc(name)}</code>{chip_html}</div>
  <p class="what">{esc(what)}</p>
  {when_html}
</li>'''


def main():
    skills = {}
    for p in sorted(SKILLS.glob("*/SKILL.md")):
        f = front_matter(p)
        if f["name"] != p.parent.name:
            sys.exit(f"{p}: name '{f['name']}' differs from folder '{p.parent.name}'")
        skills[f["name"]] = f["description"]

    listed = {n for _, _, names in GROUPS for n in names}
    weapons = {}
    other = []
    for name, desc in skills.items():
        if name in listed:
            continue
        m = WEAPON_RE.match(desc)
        if m:
            weapons[name] = m
        else:
            other.append(name)
    missing = [n for n in listed if n not in skills]
    if missing:
        sys.exit("GROUPS lists skills that do not exist: " + ", ".join(missing))

    sections = []
    # Weapons, ordered by archetype then name
    items = []
    for name, m in sorted(weapons.items(), key=lambda kv: (kv[1]["arch"], kv[0])):
        what, when = split_description(skills[name])
        what = what.replace(f" ({m['arch']}, {m['stats']}; {m['types']}; {m['hands']})", "")
        chips = [m["arch"], m["stats"], m["types"], m["hands"]]
        items.append(row(name, what, when, chips))
    sections.append(("Weapon families", "One skill per weapon family. Each adds a weapon with its base damage, scaling, weight, shared move set, art, Training Room entry, tests and docs. They share docs/content/weapon-classes.md.", len(items), items))

    for title, blurb, names in GROUPS:
        items = []
        for name in names:
            what, when = split_description(skills[name])
            items.append(row(name, what, when))
        sections.append((title, blurb, len(items), items))

    if other:
        items = []
        for name in sorted(other):
            what, when = split_description(skills[name])
            items.append(row(name, what, when))
        sections.append(("Other", "Skills not yet placed in a group: add them to GROUPS in tools/gen_skills_page.py.", len(items), items))

    body = []
    for title, blurb, n, items in sections:
        sid = re.sub(r"[^a-z]+", "-", title.lower()).strip("-")
        body.append(f'''<section id="{sid}">
  <h2>{esc(title)} <span class="count">{n}</span></h2>
  <p class="blurb">{esc(blurb)}</p>
  <ul class="list">
{chr(10).join(items)}
  </ul>
</section>''')
    nav = "".join(f'<a href="#{re.sub(r"[^a-z]+", "-", t.lower()).strip("-")}">{esc(t)}</a>' for t, _, _, _ in sections)

    page = TEMPLATE.replace("{{TOTAL}}", str(len(skills))).replace("{{NAV}}", nav).replace("{{BODY}}", "\n".join(body))
    OUT.write_text(page, encoding="utf-8")
    print(f"wrote {OUT.relative_to(ROOT)}: {len(skills)} skills")


TEMPLATE = '''<title>Kingdom Fighters Skills</title>
<meta name="claude:viewport-fit-sides" content="cover">
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Cinzel:wght@600&family=IBM+Plex+Sans:wght@400;500;600&family=IBM+Plex+Mono:wght@500&display=swap">
<style>
  /* Layout: one reading column, a filter box on top, grouped lists of skills with the skill name as the row's anchor. */
  :root {
    --bg: #f3f4f6;
    --surface: #ffffff;
    --fg: #1d2330;
    --muted: #596273;
    --line: #d9dde5;
    --accent: #8a5a12;
    --accent-bg: #f3e7cf;
    --chip-bg: #e8ebf1;
    --display: "Cinzel", Georgia, serif;
    --body: "IBM Plex Sans", system-ui, sans-serif;
    --mono: "IBM Plex Mono", ui-monospace, Menlo, monospace;
  }
  @media (prefers-color-scheme: dark) {
    :root:not([data-theme="light"]) {
      --bg: #12151c; --surface: #1a1f2a; --fg: #e4e7ee; --muted: #9aa3b5; --line: #2b3242;
      --accent: #e0b05c; --accent-bg: #3a2f1a; --chip-bg: #262d3c; color-scheme: dark;
    }
  }
  :root[data-theme="dark"] {
    --bg: #12151c; --surface: #1a1f2a; --fg: #e4e7ee; --muted: #9aa3b5; --line: #2b3242;
    --accent: #e0b05c; --accent-bg: #3a2f1a; --chip-bg: #262d3c; color-scheme: dark;
  }
  * { box-sizing: border-box; }
  body {
    background: var(--bg); color: var(--fg); font: 15px/1.55 var(--body);
    padding-block: 32px 64px;
    padding-left: max(16px, env(safe-area-inset-left, 0px));
    padding-right: max(16px, env(safe-area-inset-right, 0px));
  }
  main { max-width: 860px; margin: 0 auto; display: grid; gap: 28px; }
  header { display: grid; gap: 10px; }
  h1 { font: 600 clamp(26px, 5vw, 36px)/1.15 var(--display); letter-spacing: .02em; margin: 0; text-wrap: balance; }
  .lede { margin: 0; color: var(--muted); max-width: 65ch; }
  .lede code, .note code { font-family: var(--mono); font-size: .9em; }
  nav { display: flex; flex-wrap: wrap; gap: 6px 16px; font-size: 13px; }
  nav a { color: var(--accent); text-decoration: none; border-bottom: 1px solid transparent; }
  nav a:hover, nav a:focus-visible { border-bottom-color: currentColor; outline: none; }
  .filter { display: flex; gap: 12px; align-items: center; flex-wrap: wrap; }
  #q {
    flex: 1 1 260px; min-width: 0; font: inherit; color: var(--fg); background: var(--surface);
    border: 1px solid var(--line); border-radius: 6px; padding: 9px 12px;
  }
  #q:focus-visible { outline: 2px solid var(--accent); outline-offset: 1px; }
  #shown { color: var(--muted); font-size: 13px; font-variant-numeric: tabular-nums; }
  section { display: grid; gap: 8px; }
  h2 { font: 600 18px/1.3 var(--display); letter-spacing: .04em; margin: 0; display: flex; align-items: baseline; gap: 10px; }
  .count { font: 500 12px var(--mono); color: var(--muted); letter-spacing: 0; }
  .blurb { margin: 0 0 4px; color: var(--muted); max-width: 65ch; }
  .list { list-style: none; margin: 0; padding: 0; background: var(--surface); border: 1px solid var(--line); border-radius: 8px; }
  .skill { padding: 14px 16px; display: grid; gap: 4px; min-width: 0; }
  .skill + .skill { border-top: 1px solid var(--line); }
  .head { display: flex; flex-wrap: wrap; gap: 6px 8px; align-items: center; }
  code { font: 500 14px var(--mono); color: var(--accent); }
  .chip { font-size: 12px; color: var(--muted); background: var(--chip-bg); border-radius: 4px; padding: 1px 7px; }
  .skill p { margin: 0; overflow-wrap: anywhere; }
  .when { color: var(--muted); font-size: 14px; }
  .when b { color: var(--fg); font-weight: 600; font-size: 12px; letter-spacing: .06em; text-transform: uppercase; margin-right: 4px; }
  .note { color: var(--muted); font-size: 13px; border-top: 1px solid var(--line); padding-top: 16px; max-width: 65ch; }
  #none { color: var(--muted); }
</style>
<main>
  <header>
    <h1>Kingdom Fighters Skills</h1>
    <p class="lede">The {{TOTAL}} custom Claude skills in the repository's <code>.claude/skills/</code> folder: what each one does and when it is used. Read from the skill files themselves.</p>
    <nav>{{NAV}}</nav>
  </header>
  <div class="filter">
    <input id="q" type="search" placeholder="Filter by name, archetype, weapon or keyword" aria-label="Filter skills">
    <span id="shown" aria-live="polite"></span>
  </div>
  <div id="sections">
{{BODY}}
  </div>
  <p id="none" hidden>No skill matches that filter.</p>
  <p class="note">Generated by <code>tools/gen_skills_page.py</code> from the SKILL.md files. A thread that creates or edits a skill reruns it and republishes this page (step 6 of <code>todo-on-close</code>).</p>
</main>
<script>
  (function () {
    var q = document.getElementById("q"), shown = document.getElementById("shown"), none = document.getElementById("none");
    var rows = Array.prototype.slice.call(document.querySelectorAll(".skill"));
    var secs = Array.prototype.slice.call(document.querySelectorAll("section"));
    function apply() {
      var terms = q.value.toLowerCase().split(/\\s+/).filter(Boolean), n = 0;
      rows.forEach(function (r) {
        var ok = terms.every(function (t) { return r.getAttribute("data-hay").indexOf(t) >= 0; });
        r.hidden = !ok; if (ok) n++;
      });
      secs.forEach(function (s) { s.hidden = !s.querySelector(".skill:not([hidden])"); });
      shown.textContent = terms.length ? n + " of " + rows.length : rows.length + " skills";
      none.hidden = n > 0;
    }
    q.addEventListener("input", apply);
    apply();
  })();
</script>
'''

if __name__ == "__main__":
    main()
