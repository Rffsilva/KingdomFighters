---
name: todo-ready
description: For the Kingdom Fighters coordinator. Reads the central to-do list (docs/todo.md), tells Ricardo which entries are ready to build, starts threads for the ones he picks, and asks him questions about entries it doesn't think can be built yet. Use whenever Ricardo asks what can be done now, what is ready, what is next, to start the to dos, or asks about the to-do list or what an item is waiting for, and also after a thread closes and unblocks something.
---

# To do: what is ready, start it, ask about the rest

[docs/todo.md](../../../docs/todo.md) is the project's central list of what is designed or wanted but not built. Every entry has a **Status** (`ready`, `blocked`, `ask`, `on request`), a **Size** (S, M, L) and what it is **Waiting for**; the format is defined at the top of the file. Threads keep it current with the `todo-on-close` skill. Your job, at any point Ricardo asks, is to turn it into a short decision for him and then into threads. If he asks for ideas beyond the list (what the game needs, what to work on next), use the `next-steps` skill instead.

If the repo isn't checked out, read the file from `main` with the GitHub tools (`get_file_contents`, repo `rffsilva/kingdomfighters`, path `docs/todo.md`).

## 1. Refresh before you report
The list can lag behind the code. Before you tell Ricardo anything:
- List the recent threads (`list_threads`, state done) and the merged PRs since the list last changed (`git log` on `docs/todo.md`, or the GitHub tools), and see whether any entry is now built or any `blocked` entry's *Waiting for* is now built.
- Treat such an entry as ready (or built) in your report, and have the thread you start fix the list in its PR (the `todo-on-close` skill does this). Don't claim an entry is built without a PR or a check that shows it.

## 2. Sort the entries into three piles
- **Ready**: status `ready`, or `blocked` entries whose *Waiting for* is built. Skip `on request` entries unless Ricardo asked for that exact thing (a balance pass is done only when he asks; ask first if one seems necessary).
- **Waiting**: `blocked` entries still waiting, with what unblocks them. One line each; no question needed.
- **Questions**: `ask` entries, **and** any `ready` entry you don't think can be built as written (a new mechanic, new frame data, a rule the design docs don't decide, too large to be one thread). Don't hide behind a `ready` label: if you doubt it, ask. Use the entry's **Ask** line (question and recommended answer) when it has one.

## 3. Tell Ricardo, in the chat
Lead with the answer, short and plain:
- **Ready now**, a numbered list: title, size, one phrase on what it is. Then say which you'd start first and why (prefer entries that unblock others: count how many `blocked` entries name it in *Waiting for*), and which can run in parallel (they touch different systems).
- **Waiting**: one line, grouped by what they wait for ("4 entries wait for *Playing a dungeon*").
- **Questions**: ask the most useful one to three as decision cards (`request_decision`, 2 to 4 options, your recommendation first, built from the entry's *Ask*). More than three: list the rest in plain text and ask for them next. Never ask what the design docs already answer.
Don't paste the whole list; link `docs/todo.md`.

## 4. Start what he picks
- "Start them", "start 1 and 3" or "all of the ready ones" is his go-ahead for **ready** entries (continuous development: threads open and merge their own PRs). Don't start `ask`, `blocked` or `on request` entries without his answer or request.
- Start **one thread per entry**, but put entries that edit the same files or system in **one** thread (two gem entries: one thread), and keep at most about four threads running at once; say what's queued.
- Give each thread: the entry's text verbatim, its design doc link, the size, "read the design doc first", and these two reminders: build only what the entry says, and **tick the entry in `docs/todo.md` in the PR and run the `todo-on-close` skill before closing** (so what it leaves unbuilt, and what it unblocks, is recorded).
- Tell Ricardo which threads started, in a line each, with links.

## 5. When he answers a question
Record the decision (the thread you start does it, per the project docs rule: the relevant design doc plus a dated line in `docs/decisions/<year>-<month>.md`), turn the entry to `ready` with the answer in its text, and, if he wants it now, start it as in step 4. If he says "later" or "no", leave the entry (or delete it if he says drop it) and don't ask again in the same conversation.
