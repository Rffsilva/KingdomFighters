---
name: performance-pass
description: Finds and cuts what makes Kingdom Fighters slow or hot (CPU per frame, draw calls, frames drawn for nothing) with the `perf` step of tools/play_script.gd, a before and after table, and the rules draw code follows so the load stays down. Use when Ricardo says the game heats a machine, drains a battery, stutters or runs slowly, before and after any change to a painter's per-frame drawing, and when a new scene or a new kind of prop is added.
---

# Performance pass

Ricardo, 2026-11-13: "the game is heating my Mac". The cause was not one bug: the view draws everything again on every frame, in GDScript, so each careless line is paid 60 times a second (120 on a fast screen before the cap). Design and numbers: [docs/tech.md, Performance](../../../docs/tech.md#performance).

## 1. Measure first (never guess)
- Scripts in `tools/play/perf/` (one per scene: main menu, Training Room, courtyard (the great hall included since 2026-11-14), Open World, Survivor run, Crypt fight). Each ends in `perf <ticks> <label> raw` then `shot`.
- **Script cost** (no renderer, capped at 60 fps): `godot --headless --path . --script res://tools/play_script.gd -- tools/play/perf/courtyard.txt /tmp/out`. Read `cpu ... (N ms a frame)`: the CPU one frame takes. This is the number to cut.
- **Draw calls and the picture** (needs a display): `xvfb-run -a -s "-screen 0 1280x720x24" godot --audio-driver Dummy --path . --rendering-driver opengl3 --resolution 1280x720 --script res://tools/play_script.gd -- tools/play/perf/courtyard.txt /tmp/out`. Read `draw calls`; the fps there is software rendering, not a GPU: compare it only with itself.
- **As the player gets it** (cap and resting on): drop the word `raw` from the `perf` line. `(0 of 300 frames drawn)` means the screen rested.
- On Ricardo's Mac (see `mac-testing`): the same command without xvfb; `cpu` there is the real share of a core.
- Before and after: run the same scripts on `main` in a second worktree (`git worktree add /tmp/kf_before origin/main`, copy `.godot/`, `tools/play_script.gd` and `tools/play/perf/` into it). Put both in the PR as a table.
- The container's CPU is two to three times slower than a Mac and has no GPU: report ratios, not promises.
- **The `cpu` number is coarse** in a headless run (it moved in steps of about 3 ms and did not show a 1.5 ms cut, 2026-11-14): for anything under a few ms use section timers (below) round `ArenaView._draw` and the thing you cut, three runs each, and report the median.
- **Repeatable shots** need more than `--fixed-fps 60`: put `seed(12345)` at the top of `play_script.gd`'s `_initialize` (not committed) and give each run a fresh `XDG_DATA_HOME` (the saved character and the world's seed change otherwise), and first compare a before with a second before. Two builds also differ where the view picks a look from an object id (`get_instance_id() % 2` in `CharacterPainter._twist_target`, the sparks' spread): the order objects are made in changes the ids, so hold those still in both trees while comparing.
- **Figures frame by frame**: copy the clips in `tools/play/look/` with a `shot <name>` after every `wait`, `tap` and `hold`, run them in both trees and compare all the PNGs (193 frames in about 10 minutes a tree). The look book's animation strips did not finish in the cloud (docs/todo.md).

## 2. Find the line
There is no profiler outside the editor. Wrap suspects with `var t := Time.get_ticks_usec()` ... add to a static dictionary, print per frame at the end of the `perf` step, and remove it all before the commit. Start wide (`ArenaView._draw`: floor, each prop by index, each fighter, effects, HUD; the scene's `_physics_process` and overlay), then go into the biggest.

## 3. The rules draw code follows
- **Nothing off screen is drawn.** A painter's primitive culls itself (`CourtyardPainter._in_view` in `_block` and `_beam`, `WorldPainter._vis`, `ArenaView._far_off_screen`), on the live view only: the ground's texture and menu pictures use another canvas and draw everything.
- **What never changes is worked out once.** Per cell, per stem, per id, kept in a dictionary on the painter (`WorldPainter._cell_looks`, `_clutter_kept`, `_kinds_kept`, `_terrace_cells`; `CharacterPainter._stem_layers`). Per frame only the position is computed and the draw call made.
- **No path built or looked up per frame**: a `"%s/%s" % [...]` and a dictionary lookup by a 50 character path cost more than the draw call they lead to. Keep the record the path leads to, by short keys or by object (`CharacterPainter._art_in`, `_gear_dir`, `_head_parts`), with its textures and places in it (`_art`).
- **One walk for two pictures of the same thing**: where a thing is drawn twice in different order on the canvas (a figure's rim under its body), walk it once, draw the first at once and keep the second's draws in a flat list to play after (`CharacterPainter._ops`, `_play_ops`); playing a kept draw costs a twentieth of working it out.
- **What is kept from something that can change is compared first** (`CharacterPainter._keep_tints`: a look's colors packed into one int).
- **No file or resource lookup per frame**: `ResourceLoader.exists`, `load`, string building for a path. Keep the answer (`CharacterPainter._texture`, `_rim_inked`).
- **One draw call for a many-layered shape**: `RenderingServer.canvas_item_add_triangle_array` with points built from unit shapes (`Depth.cast`), never a loop of `draw_colored_polygon` (each one is cut into triangles again on every call).
- **Nothing slow in an overlay's `_draw`**: a quest chain, a save, a search over every item is read on a timer or on the event that changes it (`Courtyard._quest_stop`).
- **A screen where nothing moves must rest**: `FramePace` turns on the engine's low processor mode, so a menu that calls `queue_redraw()` or sets a property every frame for no reason keeps the whole game drawing. Check with a `perf` line without `raw`.
- **The frame cap is `FramePace.MAX_FPS`** (the sim's tick rate) on screens faster than 70 Hz; never set `Engine.max_fps` elsewhere.
- **What a painter keeps must go when its scene goes** (memory, 2026-11-13, [tech.md](../../../docs/tech.md#memory)): a kept prop whose `draw` is a lambda holds its painter, and a helper handed `self` holds its owner; two counted objects that hold each other are never freed, so each visit to the scene stays in memory with its art (the browser tab died after some minutes). The scene calls `SceneRelease.drop(obj)` in `_exit_tree` for each view object it made, a helper holds its owner with `weakref`, and `tests/test_scene_release.gd` must stay green (add a new scene to its `SCENES`). Measure with `Performance.RENDER_TEXTURE_MEM_USED` across scene changes, or quit with `--verbose` and read what is still in use.
- View side only: none of this may change what the sim does or what the picture shows. Shots before and after must match (`shot` in the perf scripts, then compare the PNGs).

## 4. Close
Table in the PR and in `docs/tech.md` (Performance), `tests/test_frame_pace.gd` green, anything found and left goes to `docs/todo.md` under "Performance".
