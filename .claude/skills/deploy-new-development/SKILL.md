---
name: deploy-new-development
description: Deploys everything merged on main to the live game server by moving the live branch up to main, then checks the "Deploy game server" run. Use whenever Ricardo asks to deploy, release or push new development to live, or to update the game server.
---

# Deploy new development to live

The game server on Fly.io (`kingdom-fighters-server`) deploys only from the **`live` branch**; merges to `main` run no workflow at all, to save Actions minutes (decided 2026-10-27; `live` moving is the gate: both deploys build, and test unless the local run was green) (`.github/workflows/deploy-server.yml`, [docs/design/server.md](../../../docs/design/server.md#hosting-on-flyio-2026-10-25)). Each deploy restarts the server and drops whoever is online, which is why it waits for Ricardo. This skill is his go-ahead: when he asks for it, do all the steps without asking again. "Master" means `main` in this repo. The web game (`deploy-web.yml`) deploys from `live` too, so moving `live` publishes both (the tests run locally first, GitHub only as the fallback); moving `live` runs "Release web build", which dispatches "Deploy web build" on main for that commit (Pages only accepts deployments from main); check that dispatched run (event `workflow_dispatch`; it runs the tests only when there was no local test tag) as well as the server one.

Use the GitHub tools (`mcp__github__*`); there is no `gh`. Git push works from the sandbox.

## 0. Gate rules learned the hard way (2026-11-04)
- **Order**: (1) run the **server tests locally first** (`test_game_server`, `test_accounts`, `test_kingdom_server`, `test_vault*`, `test_online_*`, `test_*_server`, `test_rollback`): the first push on 2026-11-04 failed them after `live` moved (a duplicate `names` key in `CharacterStats.rows`), (2) the full suite on the Windows desktop `C:\Development` (Ricardo's rule: test there before moving `live`) or the Mac, (3) tag `local-tests/<sha>`, (4) move `live`.
- `python3 tools/check_unused_tests.py` first: a dead test function is a test that never ran.
- **What counts as green**: the dispatched **`deploy-web.yml`** run and **`deploy-server.yml`** run, not `release-web.yml` (it only dispatches; on 2026-11-04 it was "green" while the real Pages deploy sat behind a hung test gate).
- **Windows has no `gh`**: a Remote Control thread there cannot open or merge PRs; a cloud thread does that. Device tools only accept a message Ricardo wrote **in that thread**, so a release runs in the thread where he said "release".
- A Mac/Windows session that goes offline mid-release: say so and wait; do not move `live` without the green run.
- In the final message add a **hand-check list** of only what was never seen in the running game (collect the "Hand-checks left" lines of the merged PRs; see `thread-handoff`), each one line.

## 1. See what is new
- `git fetch origin main live`
- `git log --oneline origin/live..origin/main` lists what the release carries. If it is empty, tell Ricardo `live` is already up to date and stop.
- Count the commits and read the merged PR titles for a plain-words summary. Note whether anything touched the Online protocol (`scripts/net/`, `scripts/server/`, `scripts/game/online_*.gd`), because the web game already has it and the server was behind.

## 1b. Update the tutorial and guide
- Run the `tutorial-update` skill against the commit list from step 1 and merge its PR to main first, so the release carries a tutorial that matches the game. If nothing player-facing changed, say "no tutorial changes" in the final message.

## 2. Run the full test suite locally (preferred), else leave it to GitHub
Ricardo's rule (2026-10-30): run every test on his laptop before moving `live`, and do not run them again in GitHub. GitHub's gate is only the fallback.

- Check the laptop with `list_devices` / `get_device_info`: Remote Control device env_01NEvEM9Bv5MeV2U96d1oF6s, folder `/Users/ricardo/Documents/Workspace/Kingdom Fighters`. Use `start_remote_control` for a session there (or `device_bash` if it can run Godot) and make sure the checkout is at exactly `origin/main` (`git fetch origin && git checkout --detach origin/main`, clean tree) and `godot --version` works (4.7.x). Run `godot --headless --path . --import` first.
- Run every test: `for t in tests/test_*.gd; do echo "== $t"; tools/run_test.sh $t || echo "FAILED: $t"; done 2>&1 | tee test.log` (`tools/run_test.sh` fails a test on a non-zero exit or a `SCRIPT ERROR` / `Parse Error` in its output, since Godot exits 0 after a script error). Also read the output: the run is green only if there is no `FAILED`, `SCRIPT ERROR`, `Parse Error`, `ERROR:` or a non-zero exit in `test.log` (grep for them; check each test printed its pass line). Run each test with a clean user data folder if some flake on shared `user://` files, and rerun a flaky one alone before calling it red.
- **Green:** tag the exact commit so the workflows skip their test gate: `git tag local-tests/$(git rev-parse origin/main) origin/main && git push origin local-tests/<sha>` (from the sandbox, same commit). Only ever tag a commit whose full local run was green.
- **Red:** do not tag and do not move `live`; tell Ricardo which tests failed (fix in code if it is small).
- **Laptop unreachable or no Godot:** say so in the final message, do not tag, and carry on: GitHub then runs the tests itself (step 4).

How the tag is used: `release-web.yml` checks for `local-tests/<sha>` on the pushed commit and dispatches "Deploy web build" with `skip_tests=true`; `deploy-server.yml` skips its "Test the server code" step. Without the tag both run their tests as before (web: 4 shards; a red test blocks the deploy).

## 3. Move `live` up to `main`
- `git push origin origin/main:refs/heads/live`. That is a fast forward; **never force it**. If it is rejected because `live` holds commits `main` does not, stop and tell Ricardo.
- If `live` does not exist yet, the same command creates it.

## 4. Watch the deploy
- `actions_list` on `deploy-server.yml` with branch `live` finds the new run. Wait for it by ending the turn and checking again when woken or after a few minutes (`send_later`), do not poll in a loop. With the local tag the tests are skipped there; otherwise red tests mean the deploy did not happen: tell Ricardo which test failed. The last step, "Deploy to Fly.io", is the one that restarts the server.
- Success: tell Ricardo the server is updated, with the number of commits and a few lines of what is in it, and that anyone online was disconnected once and signs back in by themselves when they reopen the Online page.
- Failure: say which step failed and fix it if it is in the code; a failed deploy leaves the old server running.

## 4b. Steam beta build (only once the App ID is set)
- If `python3 tools/steam/make_vdf.py --print-app-id` prints a number above 0 (Ricardo wrote the App ID and depots into `data/steam/steam_config.tres`), dispatch `release-steam.yml` for the sha `live` now points at: `actions_run_trigger` with inputs `sha`, `branch=beta`, `dry_run=false`. Never any other branch: the public branch is Ricardo's click in Steamworks. Check the run like the others and tell Ricardo the beta build is up. With the App ID at 0, say "Steam not set up yet" in one line and go on. See the `steam-release` skill.

## 5. Review the dependency map
After `live` has moved (and the deploy is running or done), keep [docs/dependency-map.md](../../../docs/dependency-map.md) true. It lists, for every system, what else must change when it changes. Do this in a small docs PR to `main` (merge it yourself; it is not part of the release and does not move `live` again):
- Read the commit list from step 1 (`git log --oneline <old live>..<new live>`) and the merged PR titles. For each PR that **added or removed** a system, folder of data, generator, test, save field, setting, screen, NPC or Online message, or that **created a new link** between two systems (a thing that now reads another thing), add or fix the lines in the map: its section, the quick-lookup table, the generator table (section 18) and the change-type checklists.
- Spot-check three entries at random against the repo (the file still exists, the test still exists, the generator still writes that output) and fix any that drifted.
- Update the "Last reviewed against" line at the top of the map with the release commit (`live` short hash) and the date.
- If nothing in the release touched the map, still update that line and say "no map changes" in the PR. Do not skip the step.

## 5b. Republish the skills list page
If `git diff --stat origin/live..origin/main -- .claude/skills` shows any change, republish https://claude.ai/artifact/NYpJB31iYHtriiyNtQkWVU: `Artifact` `action: "read"` on the URL (a publish without it is refused; do not read the saved file further), then publish `docs/content/skills-list.html` with that `url`. Threads no longer do this themselves (token budget, 2026-11-12).

## 6. Tell Ricardo
One short message (say if the dependency map needed changes): what went live (counts and plain-words highlights), the run's link, and anything he must do (for example "the Online pages changed, refresh the game page"). Nothing else to record unless the release exposed a problem, in which case add it to `docs/todo.md` as the `todo-on-close` skill says.
