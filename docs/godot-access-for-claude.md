# Give Claude standing access to Godot (computer use)

Paste this file into your local Claude (the Claude desktop app on this Mac) and ask it to follow it.

## Problem

The remote sessions that test Kingdom Fighters ask for computer-use access to the app
`Godot` (bundle id `org.godotengine.godot`). Every request comes back `user_denied`, and
`list_granted_applications` shows no apps. The grant is never reaching those sessions, so
the visual checks (Settings, the Training Room, screenshots) cannot run.

## What to change

1. Open the Claude desktop app's settings on this Mac and find the computer-use section
   (also called "Computer use" or "Allowed apps").
2. Add **Godot** (`org.godotengine.godot`) to the allowed applications, and choose the
   longest-lasting option the app offers (for example "always allow", not "this session").
3. Keep the control mode on **background** (the `app_*` tools), so you can keep working in
   other apps. Full-screen control is not needed.
4. Make sure macOS itself allows the Claude app: System Settings > Privacy & Security >
   **Screen Recording** and **Accessibility** must both have Claude switched on. Quit and
   reopen Claude after changing them.
5. Start a **new** session after the change. An already-running session may not see a
   grant added later.
6. Check it: ask the new session to call `request_access` for Godot and then
   `list_granted_applications`. Godot should appear in `allowedApps`.

Do not grant anything beyond Godot. Terminals and browsers stay at their restricted
tiers, which is fine.

## What the sessions will do with it

On the PR's merged build (main), run `godot --path .`, open Settings > Attack timing
(5 checkboxes: Mine, Allies, Bosses, Soldiers, Fighters), tick Soldiers and Bosses, go to
the Training Room dummy (Goblin race, Soldier then Boss unit, Full AI), screenshot the
orange attack timing overlay including a projectile or bomb move, and confirm no red
telegraph zones remain.

Note: I (the remote session) could not verify the exact names of these settings, so
follow the labels you actually see in the app if they differ.
