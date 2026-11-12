---
name: todo-on-close
description: Run this before a Kingdom Fighters thread closes (before resolving it, or in the last reply of finished work). It writes everything the thread left unbuilt to the central to-do list (docs/todo.md) with what each entry is waiting for, ticks what the thread built, and re-checks the whole list for entries that are ready now. Use it whenever you finish, hand off, drop or resolve a thread, or notice you are leaving something for later, even if the user didn't mention the to-do list.
---

# To do on close

The project keeps one **central to-do list**, [docs/todo.md](../../../docs/todo.md): everything designed or wanted but not built, and **what each entry is waiting for**. Ricardo reads it, and the coordinator turns it into new threads (the `todo-ready` skill). It is only worth anything if every thread leaves it truer than it found it. Run `skill-scout` first (its close questions: new skill? stale skills?), then `docs-sync` (decision, design doc, CLAUDE.md, terminology), `pre-merge-check` on the PR, and finish with `thread-handoff` for the PR body and last reply. Run these steps (1 to 5 for the to-do list, 6 for the skills list, 7 for the dependency map) **before you resolve the thread**, as part of the thread's last PR (or a small docs PR of its own if it has none).

Read the top of `docs/todo.md` first: the entry format and the four statuses (`ready`, `blocked`, `ask`, `on request`) are defined there.

## 1. Collect what the thread leaves unbuilt
- Things the design docs now say "not built yet" because of this thread.
- Things you cut, skipped, simplified or stubbed (a placeholder, a "coming soon", a number to tweak after play).
- Follow-ups you named in replies, and anything Ricardo mentioned for later.
- Not here: ideas nobody decided on (they go to "Later" in [docs/decisions.md](../../../docs/decisions.md)); open design questions (they go in decisions.md too, **and** in a to-do entry as `ask` if building depends on the answer).
- Balance or tuning passes are entries too, always `on request`: they are done only when Ricardo asks.

## 2. Read the whole list, fresh
`git fetch origin main` and read `docs/todo.md` from `origin/main`, so you edit the newest copy (other threads write to it). Rebase your branch on it if it moved.

## 3. Update it
- **Tick or delete** every entry this thread built (say in the PR where). Delete an entry that turns out to be built already (grep the code or the design doc "built" notes; the list can go stale).
- **Add** one entry per unbuilt thing, under the system it belongs to (add a section if none fits), in the format from the top of the file: title, what is missing, `(added <date>, <thread topic>; design: <link>)`, then **Status**, **Size** and **Waiting for**:
  - `ready`: nothing is missing, it could be built now. Waiting for: `nothing`.
  - `blocked`: it needs another entry or an unbuilt system. Waiting for: **that entry's exact title** (add the entry if it is not listed).
  - `ask`: the design lacks a decision only Ricardo can make. Write the question under **Ask**, one or two sentences, with your recommended answer, so the coordinator can put it to him as a decision.
  - `on request`: balance and tuning.
  - Be honest: a new mechanic, a new frame-data design or anything the design docs don't decide is `ask`, not `ready` ([content/workflow.md](../../../docs/content/workflow.md) step 2).
- Don't duplicate: if an entry exists, edit it (new dates or details) instead of adding another.

## 4. Re-check the whole list
This is the part that makes the list useful, so do it even when your thread added nothing:
- For every `blocked` entry, ask whether what it waits for is now built (by your thread, or by anything merged since: `git log origin/main`, the design docs' "built" notes, the code). If yes, change it to `ready` (or `ask`, if a decision is still missing) and set **Waiting for** to match. If it is waiting on something that changed its name, fix the name.
- For every `ask` entry, check whether the answer is in the decisions log (grep `docs/decisions/*.md`) or in your thread (Ricardo may have answered it). If so, turn it into `ready` and record the decision as the docs rule says.
- For every `ready` entry, check that nothing this thread changed made it harder, bigger or already done.
- Keep entries sorted as they were: by system, in the order things should be built.

## 5. Ship it and say what is ready
- Commit the list with the thread's work (or a docs-only commit), open the PR and merge it as the project instructions say.
- In the thread's last reply add **one line** for Ricardo: what you added to the to-do list, and what is **newly ready** because of this thread ("To do list: 3 added, 1 ticked; now ready: Gem art"). If nothing became ready, say nothing about it.
- If this thread built or changed a system, its entry in `docs/status.md` is updated by `docs-sync`.
- **Cheap close** ([token budget](../../../docs/content/token-budget.md)): a thread with a large context writes a list of at most 10 lines (decisions, status entry, to-do entries added or ticked, skills touched) and hands this skill, `docs-sync` and the `skill-scout` close to **one Haiku subagent**; grep `docs/todo.md` by heading, never read it whole.

## 6. Keep the skills list page current
Ricardo keeps a page that lists every custom skill in `.claude/skills/` (name, what it does, when it is used): the Artifact https://claude.ai/artifact/NYpJB31iYHtriiyNtQkWVU, generated from the SKILL.md files by `tools/gen_skills_page.py` into `docs/content/skills-list.html`. If this thread **created, renamed, deleted or edited** any `.claude/skills/*/SKILL.md` (a changed name or description matters most, but run it for any edit):
- Run `python3 tools/gen_skills_page.py` and commit the regenerated `docs/content/skills-list.html` with the PR. A new skill that is not a weapon family needs a line in `GROUPS` in the script first (the script puts it under "Other" and says so if you forget).
- Do **not** republish the Artifact from the thread: reading the live page back costs about 22k tokens. `deploy-new-development` republishes it once per release.
- Skip this step if no skill file changed.

## 7. Keep the dependency map current
[docs/dependency-map.md](../../../docs/dependency-map.md) says, for every system, what else must change when it changes. If this thread **added a system, a data folder, a generator, a test, a save field or a new link between two systems** (or found that a listed link was wrong), add or fix the lines in the map in the same PR: the system's section, the quick-lookup table, and the generator table if a tool changed. Skip this step only if the thread changed no system and found no missing link. The release review (`deploy-new-development`, step 5) catches what threads miss.
