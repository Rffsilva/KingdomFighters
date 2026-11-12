# Claude token budget

Written 2026-11-12 for Ricardo: "Current Claude token consumption is quite high. Can you manage my Claude orchestrator skill so we consume around half the tokens?" The sizes below were measured in the repository; the savings are **estimates**, because a thread cannot read the account's real usage. Check them against the usage page after a few days.

## Where the tokens go
1. **Every session pays an entry fee.** CLAUDE.md was 105 KB (about 26k tokens), 79 KB of it the Project Status history (18 KB since 2026-11-12). It is loaded by every thread and every child, and it rides along on every turn after that. A Fable thread with five children pays it six times before any work starts.
2. **Context is paid again on every turn.** A thread at 200k tokens pays for those 200k on each tool call. Long threads, pasted logs, whole-file reads and screenshots make every later turn dearer.
3. **The model.** Fable costs the most per token, then Opus, Sonnet, Haiku. A chore done on Fable or Opus costs several times what Haiku would.
4. **Big reads.** `docs/decisions.md` is 337 KB (about 85k tokens), `docs/todo.md` 96 KB, `docs/dependency-map.md` 90 KB. The skills that say "read the dependency map" or "update the decisions log" invite a whole-file read. `sound-bible`, `art-bible`, `create-animation` and `create-boss` are 22 to 32 KB each.
5. **Images.** Each screenshot a thread looks at costs about 1.5k tokens and stays in context. Look-book rounds, before and after sheets and art review catalogs add up fast.

## Done in this change
- **`fable-orchestrator` rewritten around a budget**: a size gate (small jobs get no children and no spec file), at most 4 children on a large job, tasks bundled per child, Haiku for chores, Opus only while a look is undecided, specs of 60 lines, handoffs that name the exact files so children do not explore, reports of 120 words, review by checks instead of re-reading, one contact sheet per task, targeted tests only, and the close steps run once for the whole tree instead of once per child.
- **`skill-scout`** start check reads at most 3 skills, chosen from the list already in context, and children no longer run it.

Expected: about half on orchestrated work, mostly from fewer children and cheaper models.

## Applied on 2026-11-12 (Ricardo: "Perfect do them all")
All eleven suggestions below are now in the repository or are standing rules:
- CLAUDE.md is 18 KB (was 105 KB): the status history is `docs/status.md`, the command list `docs/commands.md`; both are grepped, never read whole.
- The coordinator starts small jobs on Sonnet; Fable leads only large jobs.
- The decisions log is `docs/decisions/<year>-<month>.md`, appended with `cat >>` without a read.
- `sound-bible`, `art-bible`, `create-animation` and `create-boss` are a core (7 to 15 KB) plus reference files read by section.
- The close steps can go to one Haiku subagent (`todo-on-close`), screenshots are 3 at most (`ui-shots`, `look-book`), tests log to a file (`pre-merge-check`), the skills page artifact is republished only at a release (`deploy-new-development`), and project memory was trimmed.
- **No Opus children (Ricardo, later the same day: "Lets try the no opus helpers from fable threads")**: usage was still too high, and he wants threads to keep running in parallel, so Fable's children are Sonnet or Haiku only; Fable settles an undecided look itself with one sample.
Rows 8 and 10 are habits for threads and for Ricardo.

## The suggestions as written, biggest saving first
| # | Change | Saves | Cost | Needs |
|---|---|---|---|---|
| 1 | **Slim CLAUDE.md to about 15 KB**: keep Commands, Code Layout, the doc table, Core Rules and Conventions; move Project Status to `docs/status.md`, read by section when a thread needs it | About 20k tokens per session and per turn of every thread and child. The largest single win | Threads no longer know every system's history by heart; they grep `docs/status.md` | Your yes (it changes how every thread starts) |
| 2 | **Fable only for large jobs.** Today every non-routine thread starts on Fable. Start S jobs (fixes, tweaks, one-system features) on Sonnet, M jobs on Opus or Sonnet, and keep Fable for new systems and reviews | Large: most threads are S or M | Slightly less polish on small work | Your yes (it changes your rule of 2026-11-11) |
| 3 | **Split `docs/decisions.md` by month** (`docs/decisions/2026-11.md`) and append new entries with a shell `cat >>`, never by reading the file | Up to 85k tokens each time a thread opens it | One mechanical PR | Nothing, ready |
| 4 | **Split the four biggest skills** into a 3 KB core and reference files read on demand (`sound-bible`, `art-bible`, `create-animation`, `create-boss`) | 5k to 8k tokens per use | One PR per skill | Nothing, ready |
| 5 | **Close steps as one Haiku job.** `skill-scout` close, `docs-sync`, `todo-on-close` and the skills page are bookkeeping; the thread writes a 10 line list of what changed and a Haiku subagent applies it | The close runs at Haiku price outside the thread's big context | A little less judgement in doc wording | Nothing, ready |
| 6 | **Screenshots on request.** `ui-shots`, `look-book` and review sheets only when the change is visible, one sheet at 1280 px, and `art-audit` numbers first. Full look books and catalogs only in a review you asked for | 10k to 50k per art thread | You see fewer pictures unless you ask | Nothing, ready |
| 7 | **Tests stay targeted.** `pre-merge-check` already does this; the rule to add is "log to a file, read the tail" and "full suite only at release" | A few k per PR, more when a test fails loudly | None | Nothing, ready |
| 8 | **Shorter threads.** Past about 150 tool calls, write a `thread-handoff` and continue in a fresh thread; start a new thread per topic instead of adding to an old one | Late turns of long threads are the dearest | A handoff note | Habit |
| 9 | **Trim project memory.** The index is loaded by every thread; released versions, merged PR numbers and finished passes can go | 2k to 3k per session | None | Nothing, ready |
| 10 | **Batch your feedback.** One message with five notes costs one turn; five messages cost five turns of full context | Small but steady | None | Habit |
| 11 | **Republish the skills page at release only.** Today any thread that edits a skill must read the live page back (85 KB, about 22k tokens, measured in this thread) before it may publish. Keep regenerating `docs/content/skills-list.html` in the PR, and let `deploy-new-development` republish the artifact | About 22k tokens per thread that touches a skill | The page lags until the next release | Nothing, ready |

## How to ask for less
- Say the size: "small fix, no children" or "do it alone" keeps a thread on one session.
- Say "no screenshots" when you will look in the game yourself.
- Say "skip the review sheet" when you already know the pick.
- Ask for reviews (art, sound, gameplay) on their own, not as part of a build thread: they are the most image and read heavy work there is.
