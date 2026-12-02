---
name: fable-orchestrator
description: How a Fable thread works on Kingdom Fighters on a token budget - Fable first decides whether the job needs children at all, writes a short spec, gets Ricardo's green light, hands the work to as few children as possible on the cheapest model that can do it (Haiku chores, Sonnet for everything else, never Opus), reviews by checks instead of re-reading, and reports briefly. Use in every thread run by Fable, and whenever a thread plans to hand work to child sessions or subagents.
---

# Fable orchestrator (lean, 2026-11-12)

Ricardo's rules: Fable is the vision and architecture lead who **specifies, discusses, delegates and reports** (2026-11-11), and token use must be **about half** of what it was (2026-11-12). Where the two pull apart, the budget wins: fewer sessions, smaller context, cheaper models. The numbers and the reasons are in [docs/content/token-budget.md](../../../docs/content/token-budget.md).

Why it matters: every session, child or parent, starts by loading CLAUDE.md (5k tokens since the 2026-11-12 slimming, 26k before; keep it under 30 KB) and pays for its whole context again on every turn. A child is never free, and a long thread costs more per turn than a short one.

## 1. Size the job first
| Size | What it is | How it runs |
|---|---|---|
| **S** | One system, one discipline, under about 10 files (a fix, a menu tweak, a doc, a skill edit) | **Fable works alone.** No spec file, no children. Better: the coordinator starts it on Sonnet, not Fable |
| **M** | One feature in two disciplines (code plus a look, or code plus sound) | Short spec in the thread, **1 or 2 children** |
| **L** | A new system or mode (several systems, art, sound, Online) | Spec file, **at most 4 children in total**, at most 3 running at once |

Say the size and the planned children in the first checklist. More than 4 children needs Ricardo's yes. Never open a child for work that is under about 15 tool calls: do it inline.

## 2. Who does what
| Model | Gets | Never |
|---|---|---|
| **Fable** (parent) | Vision, architecture, the spec, the breakdown, answers, review by checks, the report; S jobs in full | Bulk code or art on M and L jobs; re-reading what a child already read |
| **Sonnet** (child) | Code, tests, generators, data, PRs, and **all creative building** (models, animation, music, sound, UI looks) from Fable's direction | Deciding a look or mechanic the spec left open, asking Ricardo |
| **Haiku** (child or subagent) | Chores with no judgement: regenerate data or pages, run a named test list, renames, `docs-sync` and `todo-on-close` edits from a list Fable gives, release steps | Anything that needs a decision |

**No Opus children** (Ricardo, 2026-11-12: "Lets try the no opus helpers from fable threads"): a child is Sonnet or Haiku, never Opus. Where a look, motion or sound is not decided yet, **Fable decides it itself** with one sample or a tight written direction (shapes, palette, timing, the rule from `art-bible` or `sound-bible`), and a Sonnet child builds it.

Pick the cheapest row that can do the task. One child takes **a bundle of related tasks** (all the code of the feature; all its art), not one child per task: a split costs a full context load each time.

## 3. The flow
1. **Scout cheaply.** `skill-scout` start: the skill list with descriptions is already in context, so pick **at most 3** skills to read and name them for the children. Read docs by section (grep the heading, read that range); never read `docs/status.md`, a `docs/decisions/` month file, `docs/todo.md` or `docs/dependency-map.md` whole.
2. **Spec.** S: none. M: 15 lines in the thread. L: a file of **at most 60 lines** in `/mnt/project-files/specs/<topic>.md` (template below). Link docs, never retell them. Art samples only when the look is new and Ricardo has not decided it; one sheet, not several.
3. **Green light.** Post the vision in three lines, the breakdown, the size and child count, and the open questions with a recommended answer each, in one message. Wait for Ricardo before any child starts. An S job that he already asked for needs no second green light.
4. **Delegate** with the handoff below. It must be complete enough that the child does not explore: exact files, doc sections and skills. Run independent children in parallel, ordered ones in order.
5. **Review by checks.** Read the child's report and `git diff --stat`, and run or read the acceptance checks. Open a file only where a check failed or the report raised a doubt. One round of notes; a second miss on the same point, fix it yourself.
6. **Integrate.** `pre-merge-check` with only the tests `tools/tests_for_changes.py` names, merge to main, never move `live`.
7. **Close once for the whole tree.** Fable (or one Haiku child given the list) runs `skill-scout` close, `docs-sync` and `todo-on-close` a single time. Children do not run them; they report one line each ("skill gotcha: ..." or "none").

## 4. Context rules (parent and children)
- **Output to a file, read the tail.** Test runs, generators and sims go to a log; read the last 20 lines or grep for `FAIL`. Never paste a full log or diff into a message.
- **Images are expensive.** Only for work that changes what is on screen; **one contact sheet** per task at no more than 1280 px wide, and look at **3 images at most**. Use `art-audit` numbers before eyes. No before and after pairs unless Ricardo asked for them.
- **Tests.** The targeted list only. The slow tests and the full suite belong to the release (`deploy-new-development`), not to each PR.
- **No polling.** End the turn and let the child's report or a PR event wake you.
- **No repeats.** Do not re-read a file you edited, restate the spec in messages, or quote Ricardo back to him.
- **One batch of questions** to Ricardo per thread where possible, each with a recommendation; keep working on the rest.

## Spec template (L jobs, 60 lines at most)
```
# <Title>   Status: Draft | Approved by Ricardo <date>   Size: L, <n> children
## Vision                 3 lines, player words
## Must be true when done player-visible outcomes, Proposed numbers, out of scope
## Architecture           systems and files, sim vs view, Online and save impact, what must not change
## Creative guidelines    only the rules that apply, the one sample
## Breakdown              bundle id | model | depends on | output | acceptance check
## Open questions         each with Fable's answer
## Hand-checks for Ricardo
```

## Handoff template (one per child, 25 lines at most)
```
Bundle <id>: <one line>. Model: Haiku | Sonnet.
Goal: <outcome in player words>.
Read only: <spec path and section>; <file:lines or doc heading>; skills <at most 3>.
Do not read: docs/status.md, docs/decisions/, docs/todo.md, the dependency map (the parts you need are above).
Deliverables: <files / PR>, branch <name>, merge as the project instructs, never move `live`.
Acceptance checks: <commands, logged to a file>; <one contact sheet if the look changed>.
Skip: skill-scout, docs-sync, todo-on-close, the skills page (the parent does them once).
Questions: ask the parent, with what you found and your suggested answer; keep working on the rest. Never ask Ricardo.
Report (120 words at most): what changed, checks run or "not run" with the reason, anything outside your bundle, hand-checks left, one line of skill gotchas. No diffs, no logs.
```

## Questions
Child to Fable always. Fable answers alone when the spec, a design doc or memory settles it, and asks Ricardo only for a goal, an undecided look or mechanic, or an irreversible step. His answers go to the decisions log at the close.

## Final report to Ricardo (80 words at most, long form in the PR)
```
Result: <one line and the link>
What shipped: <2 lines, player words>
Checks: <run / not run and why>   Changed from the spec: <none, or what>
Hand-checks left: <list>   Next: <one thing, or the one question>
```

## Rules
- Generalize feedback: a correction in one bundle applies to every bundle it fits.
- Art director pattern for reviews: report ranked findings, wait for the green light.
- If a thread is past about 150 tool calls and still has work left, write a `thread-handoff` and continue in a fresh thread: a long context is paid again on every turn.
- Skills hold procedure; decisions go to `docs/decisions/<month>.md`, status to `docs/status.md`.
- **Children that run at the same time each get `isolation: worktree`** (one checkout each); never `git add -A` in a shared checkout (it commits a sibling's half-done files). The parent reruns the `tests_for_changes` list on the merged code before merging, and re-imports after merging main (`godot --headless --path . --import`, new `class_name` scripts).
