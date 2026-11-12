---
name: thread-handoff
description: The standard last reply and PR body for a Kingdom Fighters thread: attribution, what changed in plain words, checks run and not run, hand-checks left for Ricardo, to-do entries. Use when you finish a thread, open a PR, or hand work back.
---

# Thread handoff

A Fable thread that delegates to Sonnet and Haiku children uses `fable-orchestrator` for the spec, the child handoffs and the final report; this skill's PR body still applies to each child's PR, and the parent's last reply follows the report format there.

Ricardo skims. Every thread ends the same way so he can read the first lines and know the state. (The PR attribution block from the session context is mandatory and stays the first two lines of every PR body.)

## PR body
1. Attribution block (two lines, from the session context).
2. **What changed**: three lines at most, in player words, then the systems touched.
3. **Checks**: the `pre-merge-check` line, the `ui-shots` line if UI changed, `Mac headless / Mac game run` lines from `mac-testing` if those ran. Say "not run" with the reason, never "tested" for something only read.
4. **Skills**: the `skill-scout` line (new or updated skills, or "no new skill, none stale").
5. **Docs**: design doc, decisions entry, `docs/status.md` entry, dependency map, generators rerun (`docs-sync`, `data-sync`).
6. **Hand-checks left** (optional): the smallest list of things only Ricardo's eyes or a real pad / phone can check, each one line. This feeds the release's hand-check list.
7. Footer lines from the session context.

## Last reply (under 80 words when he has been away)
Lead with the result and link. Then, only if true: the hand-checks left (as a list of one lines), the to-do line from `todo-on-close` ("To do list: 3 added, 1 ticked; now ready: ..."), and the one question if a choice is his. Do not retell the work.

## Before resolving
`skill-scout`, `docs-sync`, `todo-on-close`, then resolve only if nobody owes a next step. A merged PR on main is a finished thread; releasing is separate and never done by a feature thread.
