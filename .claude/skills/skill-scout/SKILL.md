---
name: skill-scout
description: Run at the start and at the close of every Kingdom Fighters thread. Judges whether the thread's subject is big enough to deserve a skill of its own, and which existing related skills the work will need (start) or has made out of date (close), then creates or updates them. Use it first thing in a new thread and again before todo-on-close, even if nobody mentioned skills.
---

# Skill scout

Ricardo's rule (2026-11-07): at the start of every thread, and again at its close, ask whether the work is big enough to be its own skill and which related skills need updating. Skills are how the next thread knows how things are done here, so a system built without one gets rebuilt from scratch next time.

## At the start (two minutes, before building)
0. In a Fable thread (`fable-orchestrator`), Fable scouts for the whole tree and lists the skills each child must follow in its handoff; children do not run this skill, they report one line of skill gotchas to Fable, who runs the close once.
1. Read the task. List the systems and generators it touches (use [docs/dependency-map.md](../../../docs/dependency-map.md)).
2. Find related skills from the skill list already in your context (names and descriptions; do not list or grep the folder again). Read **at most 3**, the ones the work cannot be done without, **and follow them**; read a big one (`art-bible`, `sound-bible`, `create-animation`, `create-boss`) by section, not whole ([token budget](../../../docs/content/token-budget.md)); they carry the checklists (`add-anything`, the `create-*` skills, `art-bible`, `controller-menus`, ...).
3. Note two things for the close, in your checklist: *a new skill candidate* (yes / no / maybe) and *skills likely to go stale*. Do not write skills yet; you do not know the shape of the work.

## At the close (before `docs-sync` and `todo-on-close`)
Ask these questions of what the thread actually did.

**Is it a new skill?** Yes when at least two are true:
- The work was a **repeatable procedure** (a kind of content, a generator plus data plus art plus tests that must move together) another thread will do again.
- You had to **discover steps** that no skill or doc listed (a tool order, a gotcha, a file that must change with another).
- The thread's **context was large**: many files, a new system, a new pipeline, or Ricardo explained rules at length.
- Ricardo said "always", "every time" or gave a standing rule for it.
No when it was a one-off fix, a balance pass (use `balance-pass`), or fully covered by an existing skill.

**Which skills are stale?** For each skill you read or that covers a touched system: do its commands, file paths, numbers, names (retired terms: see `docs-sync`) and checklists still match the code? Did you learn a gotcha it should warn about? Did the thread change a rule it states?

**Then act:**
- New skill: create `.claude/skills/<name>/SKILL.md` (front matter `name`, one-sentence `description` that says what it does **and when to use it**; body short: steps, files, commands, gotchas, link to the design doc). Add a line for it to `GROUPS` in `tools/gen_skills_page.py`, point `add-anything` or the related skills at it when it is a step of theirs, and mention it in the PR.
- Stale skill: edit it in the same PR. Small and exact beats long.
- Neither: say "skill-scout: no new skill, none stale" in the PR body.
Any skill file change triggers `todo-on-close` step 6 (regenerate the skills page file; the artifact is republished at the next release). Use the `propose_skills` tool only if your session has no repo to commit to.

## Rules
- Skills hold procedure, not decisions or status: decisions go to `docs/decisions.md`, status to `docs/status.md` (`docs-sync`).
- Do not make a skill for a system that is still being designed; note the candidate in `docs/todo.md` instead.
- Generalize (Ricardo's feedback rule): when one skill needed a fix, check its siblings for the same flaw.
