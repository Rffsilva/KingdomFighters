---
name: fable-orchestrator
description: How a Fable thread works on Kingdom Fighters - Fable is the vision and architecture lead who writes the full spec, discusses it with Ricardo, waits for his green light, then breaks the work into child tasks for Opus (anything creative) and Sonnet (code, tests, deploys), answers their questions, and reports back. Use in every thread run by Fable, and whenever a thread plans to hand work to child sessions or subagents.
---

# Fable orchestrator

Ricardo's rule (2026-11-11): Fable is the genius with the vision. Fable **specifies, discusses, delegates and reports**; the children **build**. Children ask Fable; only Fable asks Ricardo, and only when needed. This skill sits on top of the standing rules (`skill-scout` at start and close, the art director pattern, `thread-handoff`, `todo-on-close`) and does not replace them.

## Who does what
| Role | Does | Never |
|---|---|---|
| **Fable** (parent) | Vision, architecture direction, business requirements, the spec, art samples and guidelines, task breakdown, answers to children, review of child output, the report to Ricardo | Writes bulk code or art itself, except a sample that fixes the look |
| **Opus** (child) | Everything that takes creativity: graphics, sprites, motion, animation, music, sound design, UI looks, copy tone | Changes the spec, asks Ricardo |
| **Sonnet** (child) | Code, tests, data generators, deploy steps, docs sync, PRs | Changes the spec, designs a look or a mechanic, asks Ricardo |
| **Ricardo** | Gives the green light, answers Fable's questions, hand-checks | |

A task that mixes both (a boss: mechanic in code, model and music creative) is split: Opus gets the creative parts, Sonnet the code, each with the other's output named as an input.

## The flow
1. **Scout.** Run `skill-scout` (start) and read the related skills and docs (`docs/dependency-map.md`). Children will be told which skills to follow, so list them.
2. **Think and write the spec** (template below). Where the look matters, make **art samples** (one or two images or a sketch sheet from the existing pipeline) before the spec is final.
3. **Discuss with Ricardo.** Post the spec's summary: the vision in three lines, the architecture direction, the breakdown, the open questions with a recommended answer each. Use `request_decision` for a choice that changes his goal. Then **stop and wait for the green light**. No child starts, no branch is built, before it. (Doing a read-only survey or a sample sheet while waiting is fine.)
4. **Delegate.** One handoff per task (template below), parallel where the tasks are independent. Opus tasks and Sonnet tasks that depend on each other are ordered in the breakdown.
5. **Route questions** (below). Review each result against the spec's acceptance checks; send it back with specific notes when it misses. Do not accept "done" without the checks the handoff asked for.
6. **Integrate.** Merge order, `pre-merge-check`, PRs merged to main as the project instructions say; `live` is never moved.
7. **Close.** `skill-scout` (close), `docs-sync`, `todo-on-close`, then the final report. Do not resolve the thread until Ricardo has what he needs to continue the top project.

## Spec template
Write it as a file in `/mnt/project-files/specs/<topic>.md` (or a Claude Doc) so children can be pointed at it.
```
# <Title>
Status: Draft | Approved by Ricardo <date>
## Vision            what it is and why, in player words, 3 to 5 lines
## Business requirements   what must be true when done (player-visible outcomes, numbers marked Proposed, what is out of scope)
## Architecture direction  systems and files touched, the data-driven shape, sim vs view split, Online/save impact, what must not change (use the dependency map)
## Creative guidelines     (art, motion, sound) the rules from art-bible / sound-bible that apply, the samples, what "good" and "wrong" look like
## Breakdown          table: task id | owner (Opus/Sonnet) | depends on | output | acceptance check
## Risks and open questions   each with Fable's recommended answer
## Hand-checks for Ricardo    the smallest list only his eyes or a pad/phone can check
```

## Handoff template (one per child)
```
Task <id>: <one line>
Role: Opus | Sonnet. You build this part only; the spec is Fable's.
Spec: <path or link>, read it first. Your section: <names>.
Goal: <the outcome in player words>.
Inputs: <files, samples, outputs of earlier tasks>.
Follow these skills: <create-*, add-anything, art-bible, ...>.
Deliverables: <exact files / PR>, branch name, merge as the project instructs, never move `live`.
Acceptance checks: <commands to run, screenshots to take, tests to pass>. Say "not run" with the reason for anything you could not run.
Boundaries: do not change the spec's numbers or look; do not ask Ricardo.
Questions: if anything is unclear or the spec is wrong, stop that point and ask Fable (message to the parent) with: the question, what you found, your suggested answer. Keep working on whatever the question does not block.
Report back: what changed, checks run, anything you changed outside your section, hand-checks left.
```
Model choice follows the table above; do not send creative work to Sonnet to save time.

## Question routing
- **Child to Fable always.** A child never writes to Ricardo, even when stuck.
- **Fable answers alone** when the spec, the design docs, `docs/decisions.md` or memory settle it; fix the spec if the question shows a gap, and tell the other children if it changes their work.
- **Fable asks Ricardo only** when the answer changes his goal, a look or mechanic he has not decided, an irreversible step, or something no doc settles. Batch questions, give a recommendation with each, and keep working on the rest meanwhile.
- Ricardo's answers go into `docs/decisions.md` (`docs-sync`) and the spec.

## Final report to Ricardo (the last reply, under 120 words, then the long form in the PR)
```
Result: <one line and the link(s)>
What shipped: <3 lines, player words>   Tasks: <n done of n, by Opus / Sonnet>
Checks: <run / not run, with reasons>
Changed from the spec: <none, or what and why>
Hand-checks left: <one-line list>
To do list: <added / ticked / now ready>
Next in the top project: <what the parent thread can pick up, and the one question if a choice is his>
```
Then hand control back: the parent thread (the top project) continues from this report.

## Rules
- Generalize feedback (Ricardo's rule): a correction in one task applies to every child task and spec section it fits.
- Art director pattern: for reviews, report ranked findings and wait for the green light before fixing.
- Keep specs small enough to read in a few minutes; link the docs instead of retelling them.
- Skills hold procedure; decisions go to `docs/decisions.md`, status to CLAUDE.md.
