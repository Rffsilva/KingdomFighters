---
name: next-steps
description: For the Kingdom Fighters coordinator (or any thread asked). Surveys the whole project (what is built, what is designed but unbuilt, what is blocked, where the game is hard to play or unfinished) and suggests the 3 to 5 best new things to work on, ranked, ending with a question on which to start. Use when Ricardo asks what we should work on next, for ideas, what is missing, what the game needs, or "what now" without naming a to-do entry. Unlike todo-ready it looks beyond docs/todo.md for ideas the list doesn't hold.
---

# Next steps: what should we work on?

`todo-ready` answers "which to-do entries can be built now". This skill answers the bigger question, "**what is the best next thing for the game?**", and the answer may be an entry on the list, a combination of several, or something nobody has written down yet. Read-only until Ricardo picks: you survey, think, suggest and ask. You don't start work, edit docs or run balance sims in this skill.

If the repo isn't checked out, read files from `main` with the GitHub tools (`get_file_contents`, repo `rffsilva/kingdomfighters`).

## 1. Survey (read, don't guess)
Read these, newest first, and keep short notes of what each says:
- **`docs/status.md` (grep the system, never read it whole): the one-paragraph-per-system list of what exists, with dates and "not built" notes.
- **[docs/todo.md](../../../docs/todo.md)**: the designed-but-unbuilt list. Count entries by status, and for each `blocked` entry what it waits for (the entries named most often in *Waiting for* are the bottlenecks).
- **[docs/decisions.md](../../../docs/decisions.md)**: Open Questions, "Later", and the last ~10 entries of the newest `docs/decisions/<month>.md` (`tail -10`) (what Ricardo cared about most recently, and the **Proposed** items still waiting for play time or his OK).
- **The design docs** in `docs/design/` for the systems you are weighing, above all [overview.md](../../../docs/design/overview.md) (the game loop: castle, mission, end chest, return) and the system docs the candidates touch.
- **Recent work**: `git log --oneline -30` on `main`, or the merged PRs via the GitHub tools; `list_threads` (done, working, blocked) so you don't suggest what is being built right now.
- **Project memory** (`MEMORY.md` and the per-topic files): Ricardo's standing rules and past feedback (terminology, "balance only when asked", the ARPG-with-hordes direction, ...).
- When something looks half-built, **check the code** (`scripts/`, `data/`, `tests/`) before saying so. The docs lag behind the code in both directions.

## 2. Look through five lenses
Don't just rank the to-do list. Ask each question and note what turns up:
1. **Does the core loop close?** The loop is castle, mission, end chest, back to the castle with loot and levels ([overview.md](../../../docs/design/overview.md)). Which link is missing or can't be played end to end (as of 2026-10-25: gates, the end chest's screen and XP are not in the dungeon, so a run earns nothing)? A system that is built but unreachable by a player counts as a gap, not as done.
2. **What can a player not do, or not find?** Walk the main menu as a new player: Battle, Online, Kingdom, Settings, Info. Dead ends, "coming soon" doors, screens with no sound, features with no tutorial lesson or glossary entry, controls that don't work on one of the three input methods (gamepad, keyboard, touch).
3. **What is unblocking?** Entries or systems that several `blocked` entries wait for; a decision from Ricardo that would free a whole group. Cheap questions with a big payoff are suggestions too ("answer these 2 questions and 5 entries open up").
4. **What is rough?** Polish and health, not new features: art and sound gaps, HUD readability in a crowd fight, web or mobile problems, the Online mode, a missing test for a rule, docs that disagree with the code, stale entries in the list. Only name something you saw evidence of.
5. **What is a new idea?** Things the design and the list don't hold but the game would gain from, grounded in the pillars (Souls-like combat with frame data, an ARPG about killing hordes, a family of fighters, roguelike runs, co-op). Mark these **new** so Ricardo knows they are your proposal, not a decision. Anything you suggest that needs a design decision is `ask`, not `ready`.

**Balance and tuning are never a suggestion on their own** (Ricardo's rule: only when he asks; ask first if one seems necessary). If a gap needs a balance pass, say so in one clause and leave it out of the ranking. Don't suggest something the docs say Ricardo already decided against or parked in "Later" without new evidence.

## 3. Rank
Pick the **3 to 5** best candidates (fewer when fewer are real; never pad). Rank by, in this order:
1. **Playability**: does it make the game more playable end to end, or let Ricardo play-test something new?
2. **Unblocks**: how many entries or systems it opens up.
3. **Readiness**: buildable now without a design decision beats one that needs an answer first.
4. **Size**: smaller wins ties; split an L into a first M slice that is playable by itself, and suggest the slice.

Keep the candidates **different in kind** when you can (one gameplay, one polish, one a question to answer), so Ricardo is choosing between directions and not between three slices of the same thing.

## 4. Tell Ricardo, in the chat
Lead with the answer. Plain, short sentences; no fragments or arrow chains. Format:

- One line first: the state of the game in a sentence ("The dungeon runs solo but earns nothing yet, so the loop doesn't close").
- A numbered list of 3 to 5 suggestions, best first. Each one is **three lines at most**:
  - **Title** (size S / M / L, `ready`, `ask` or `new`): what it is, in a phrase.
  - **Why now**: the evidence (an entry, a doc, a gap you saw), not an opinion alone.
  - **Unblocks**: what it opens up, or "nothing, but ..." when it is only polish. Name the to-do entries it ticks or unblocks by their exact titles.
- One line on what you left out on purpose (balance, parked ideas, anything being built right now).
- **End with a question**: "Which should we start?" and your recommendation (usually #1, and say why in a clause). Offer "or give me your own idea" only if none fits.

If an item needs a decision, put the question in the item or ask it after Ricardo picks it (a decision card, `request_decision`, 2 to 4 options with your recommendation first, as `todo-ready` does). Don't paste long lists; link `docs/todo.md`. If the answer is more than about fifteen lines, write it as a Claude Doc (or a `.md` in the project files) and link it.

## 5. When he picks
- **A `ready` entry or a plain suggestion**: start a thread for it, as `todo-ready` step 4 says: the text of the entry (or your description), the design doc link, the size, "read the design doc first", "build only what is asked", and "run the `todo-on-close` skill before closing". Continuous development: the thread opens and merges its own PR.
- **A `new` idea**: ask the one or two questions that decide the design (a decision card), record the answer (design doc plus a dated line in `decisions.md`), add it to `docs/todo.md` as `ready`, then start it.
- **An `ask` item**: put its question to him; build only after he answers.
- **"None" or "later"**: leave it, don't suggest the same ones again in the same conversation, and ask what he is thinking of instead.
- If he picks several, start one thread per system and keep at most about four running; say what is queued.

Never start work on a suggestion without his pick. If he asked for a suggestion and also said "just start it", start your #1.
