---
name: deploy-new-development
description: Deploys everything merged on main to the live game server by moving the live branch up to main, then checks the "Deploy game server" run. Use whenever Ricardo asks to deploy, release or push new development to live, or to update the game server.
---

# Deploy new development to live

The game server on Fly.io (`kingdom-fighters-server`) deploys only from the **`live` branch**; merges to `main` run no workflow at all, to save Actions minutes (decided 2026-10-27; `live` moving is the gate: both deploys build and test first) (`.github/workflows/deploy-server.yml`, [docs/design/server.md](../../../docs/design/server.md#hosting-on-flyio-2026-10-25)). Each deploy restarts the server and drops whoever is online, which is why it waits for Ricardo. This skill is his go-ahead: when he asks for it, do all the steps without asking again. "Master" means `main` in this repo. The web game (`deploy-web.yml`) deploys from `live` too, so moving `live` publishes both; moving `live` runs "Release web build", which dispatches "Deploy web build" on main for that commit (Pages only accepts deployments from main); check that dispatched run (event `workflow_dispatch`, it runs the full tests) as well as the server one.

Use the GitHub tools (`mcp__github__*`); there is no `gh`. Git push works from the sandbox.

## 1. See what is new
- `git fetch origin main live`
- `git log --oneline origin/live..origin/main` lists what the release carries. If it is empty, tell Ricardo `live` is already up to date and stop.
- Count the commits and read the merged PR titles for a plain-words summary. Note whether anything touched the Online protocol (`scripts/net/`, `scripts/server/`, `scripts/game/online_*.gd`), because the web game already has it and the server was behind.

## 2. Main has no CI
- Merges to `main` trigger no workflow (2026-10-27). The release itself is the gate: moving `live` builds and runs the tests for the server (`deploy-server.yml`) and for the web game (`deploy-web.yml`, all tests in 4 shards), and a red test blocks that deploy. Nothing to check before step 3.

## 3. Move `live` up to `main`
- `git push origin origin/main:refs/heads/live`. That is a fast forward; **never force it**. If it is rejected because `live` holds commits `main` does not, stop and tell Ricardo.
- If `live` does not exist yet, the same command creates it.

## 4. Watch the deploy
- `actions_list` on `deploy-server.yml` with branch `live` finds the new run. Wait for it by ending the turn and checking again when woken or after a few minutes (`send_later`), do not poll in a loop. Red tests mean the deploy did not happen: tell Ricardo which test failed. The last step, "Deploy to Fly.io", is the one that restarts the server.
- Success: tell Ricardo the server is updated, with the number of commits and a few lines of what is in it, and that anyone online was disconnected once and signs back in by themselves when they reopen the Online page.
- Failure: say which step failed and fix it if it is in the code; a failed deploy leaves the old server running.

## 5. Tell Ricardo
One short message: what went live (counts and plain-words highlights), the run's link, and anything he must do (for example "the Online pages changed, refresh the game page"). Nothing else to record unless the release exposed a problem, in which case add it to `docs/todo.md` as the `todo-on-close` skill says.
