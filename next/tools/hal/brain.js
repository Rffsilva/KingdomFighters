// Hal's brain: the part of the player that lives inside the game page (an init script, plain JavaScript, no imports).
// The game keeps its mode on the window (`__kingdom`, `__mode`), so Hal steps the real sim in a tight loop with the inputs a player would
// give: a direction, an attack, a press of Interact. Nothing here reaches around the game's rules: Hal only builds SimInputs and presses.
// Every function returns a small plain object the Node side can read. Facings: 0 E, 1 SE, 2 S, 3 SW, 4 W, 5 NW, 6 N, 7 NE (-1 none).
(() => {
  const DIRS = [[1, 0], [1, 1], [0, 1], [-1, 1], [-1, 0], [-1, -1], [0, -1], [1, -1]];
  const dirTo = (dx, dy) => ((Math.round(Math.atan2(dy, dx) / (Math.PI / 4)) % 8) + 8) % 8;
  const H = (window.__hal = { SI: null, ticks: 0, marks: {}, toasts: [] });
  const AUTO = 0x7fffffff; // every combat option on: Hal fights with the kit it was given
  // The SimInput class is not on the window: take it from the first input the page hands the mode.
  setInterval(() => {
    for (const k of ["__kingdom", "__mode"]) {
      const m = window[k];
      if (!m || m.__halHooked || typeof m.step !== "function") continue;
      m.__halHooked = true;
      const o = m.step.bind(m);
      m.step = function (inp) { if (inp && !H.SI) H.SI = inp.constructor; return o(inp); };
      // The lines the game shows for a while (a quest paid, a closed stop) are kept for Hal to read.
      if (Array.isArray(m.toasts)) { const push = m.toasts.push.bind(m.toasts); m.toasts.push = (...a) => { H.toasts.push(...a.map(String)); return push(...a); }; }
    }
  }, 30);
  const input = () => { const s = new H.SI(); s.auto_flags = AUTO; return s; };
  const alive = (f) => f.health_milli > 0;
  H.ready = () => !!H.SI;
  /** One press of Interact, the way the Kingdom page reads it (the page's last input), then one tick. */
  H.interact = (steps = 1) => {
    const m = window.__kingdom;
    for (let i = 0; i < 40 && m.freeze > 0; i++) m.step(new H.SI()); // just arrived: the game ignores presses for a moment
    for (let i = 0; i < steps; i++) {
      if (!m.lastInput) m.lastInput = { pressed: {}, held: {} };
      if (!m.lastInput.pressed) m.lastInput.pressed = {};
      m.lastInput.pressed.interact = i === 0;
      m.step(new H.SI());
    }
  };
  H.kind = () => { const m = window.__kingdom; return m?.scene?.runner ? "dungeon" : m?.scene?.layout ? "courtyard" : "none"; };
  H.spots = () => { const sc = window.__kingdom.scene; return sc.layout.spots().map((s) => String(s.get("id"))); };

  // ---- The courtyard: walk to a stop over a coarse grid that keeps clear of the walls ----
  H.walkTo = (id, n) => {
    const m = window.__kingdom, sc = m.scene;
    if (!sc || !sc.layout) return { err: "nocourtyard" };
    const C = 16, hw = sc.sim.config.arena_half_width, hh = sc.sim.config.arena_half_height, W = Math.ceil((2 * hw) / C), Hh = Math.ceil((2 * hh) / C);
    if (!sc.__grid) {
      const g = new Uint8Array(W * Hh);
      for (const r of sc.sim.config.walls) {
        const p = r.position, s = r.size, pad = 14;
        for (let y = Math.floor((p.y - pad + hh) / C); y <= Math.floor((p.y + s.y + pad + hh) / C); y++)
          for (let x = Math.floor((p.x - pad + hw) / C); x <= Math.floor((p.x + s.x + pad + hw) / C); x++) if (x >= 0 && y >= 0 && x < W && y < Hh) g[y * W + x] = 1;
      }
      sc.__grid = g; sc.__dists = {};
    }
    let area = null;
    for (const s of sc.layout.spots()) if (String(s.get("id")) === id) area = s.get("area");
    if (!area) return { err: "nospot" };
    const g = sc.__grid;
    const cell = (x, y) => [Math.max(0, Math.min(W - 1, Math.floor((x + hw) / C))), Math.max(0, Math.min(Hh - 1, Math.floor((y + hh) / C)))];
    if (!sc.__dists[id]) {
      // Flood from every free cell of the stop's area (its middle can be the NPC or a counter).
      const d = new Int32Array(W * Hh).fill(-1), q = [];
      const [x0, y0] = cell(area.position.x + 2, area.position.y + 2), [x1, y1] = cell(area.position.x + area.size.x - 3, area.position.y + area.size.y - 3);
      for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) if (!g[y * W + x]) { d[y * W + x] = 0; q.push(y * W + x); }
      if (!q.length) { const [cx, cy] = cell(area.position.x + area.size.x / 2, area.position.y + area.size.y - 8); d[cy * W + cx] = 0; q.push(cy * W + cx); }
      for (let h = 0; h < q.length; h++) {
        const c = q[h], cx = c % W, cy = (c / W) | 0;
        for (const [dx, dy] of DIRS) {
          const nx = cx + dx, ny = cy + dy;
          if (nx < 0 || ny < 0 || nx >= W || ny >= Hh || d[ny * W + nx] >= 0 || g[ny * W + nx]) continue;
          if (dx && dy && (g[cy * W + nx] || g[ny * W + cx])) continue;
          d[ny * W + nx] = d[c] + 1; q.push(ny * W + nx);
        }
      }
      sc.__dists[id] = d;
    }
    const d = sc.__dists[id], gx = area.position.x + area.size.x / 2, gy = area.position.y + area.size.y / 2;
    let stuck = 0, last = null, walked = 0;
    for (let i = 0; i < n; i++) {
      const f = sc.feet();
      if (sc.spot()?.id === id) break;
      const [cx, cy] = cell(f.x, f.y);
      let best = -1, bd = d[cy * W + cx] < 0 ? 1e9 : d[cy * W + cx];
      for (let k = 0; k < 8; k++) { const nx = cx + DIRS[k][0], ny = cy + DIRS[k][1]; if (nx < 0 || ny < 0 || nx >= W || ny >= Hh) continue; const v = d[ny * W + nx]; if (v >= 0 && v < bd) { bd = v; best = k; } }
      const s = new H.SI();
      s.move_dir = best >= 0 ? dirTo((cx + DIRS[best][0] + 0.5) * C - hw - f.x, (cy + DIRS[best][1] + 0.5) * C - hh - f.y) : dirTo(gx - f.x, gy - f.y);
      if (last && last.x === f.x && last.y === f.y) stuck++; else stuck = 0;
      if (stuck > 30) s.move_dir = (i >> 4) % 8;
      last = f;
      m.step(s); H.ticks++; walked++;
    }
    return { spot: sc.spot()?.id ?? null, feet: sc.feet(), walked, hint: sc.hint };
  };

  // ---- A dungeon floor: to the nearest monster over the floor tiles, fight, then to the chest ----
  H.fight = (n, style = "melee") => {
    const m = window.__kingdom, sc = m.scene;
    if (!sc || !sc.runner) return { err: "noscene" };
    const map = sc.map, V = map.start_tiles[0].constructor, W = map.size.x, Hh = map.size.y, half = map.half_size_px(), ts = map.tile_size;
    // The black box: the tick on which a living body first stands a whole tile inside the walls, with where it stood before.
    if (!sc.__box) {
      sc.__box = true;
      const sim = sc.sim, orig = sim.step.bind(sim);
      const deep = (f) => { const x = Math.floor((f.pos.x / 100 + half.x) / ts), y = Math.floor((f.pos.y / 100 + half.y) / ts); for (let dy = -1; dy <= 1; dy++) for (let dx = -1; dx <= 1; dx++) if (map.is_floor(new V(x + dx, y + dy))) return false; return true; };
      sim.step = (...args) => {
        const before = sc.__wallBox ? null : sim.fighters.map((f) => [f.pos.x, f.pos.y, f.status, String(f.action?.id ?? ""), f.push_frames, f.push_done, f.push_total?.x ?? 0, f.push_total?.y ?? 0, deep(f)]);
        const r = orig(...args);
        if (before) sim.fighters.forEach((f, k) => { if (!sc.__wallBox && before[k] && !before[k][8] && f.health_milli > 0 && deep(f)) sc.__wallBox = { fighter: k, tick: sim.tick, unit: String(f.stats.display_name ?? ""), radius: f.stats.radius(), before: before[k].slice(0, 8), after: [f.pos.x, f.pos.y, f.status, String(f.action?.id ?? "")] }; });
        return r;
      };
    }
    const flood = (target) => {
      const dist = new Int32Array(W * Hh).fill(-1), q = [target.y * W + target.x];
      dist[q[0]] = 0;
      for (let h = 0; h < q.length; h++) {
        const c = q[h], cx = c % W, cy = (c / W) | 0;
        for (const [dx, dy] of DIRS) {
          const nx = cx + dx, ny = cy + dy;
          if (nx < 0 || ny < 0 || nx >= W || ny >= Hh || dist[ny * W + nx] >= 0 || !map.is_floor(new V(nx, ny)) || sc.__bad?.has(ny * W + nx)) continue;
          if (dx && dy && (!map.is_floor(new V(cx + dx, cy)) || !map.is_floor(new V(cx, cy + dy)))) continue;
          dist[ny * W + nx] = dist[c] + 1; q.push(ny * W + nx);
        }
      }
      return dist;
    };
    // A room nobody has cleared yet (its monsters wake when the fighter walks one tile inside it): the next one along the main path
    // first, since the floor ends in the chest room. The tile is a floor tile inside the room's inner rectangle, nearest its middle.
    const roomTile = (i) => {
      const r = map.rooms[i].get("rect"), cx = r.position.x + r.size.x / 2, cy = r.position.y + r.size.y / 2;
      let best = null, bd = 1e9;
      for (let y = r.position.y + 1; y < r.position.y + r.size.y - 1; y++) for (let x = r.position.x + 1; x < r.position.x + r.size.x - 1; x++) {
        if (!map.is_floor(new V(x, y))) continue;
        const d = (x + 0.5 - cx) ** 2 + (y + 0.5 - cy) ** 2;
        if (d < bd) { bd = d; best = { x, y }; }
      }
      return best;
    };
    /** The floor tile a monster stands on, or the nearest one when it hugs a wall. */
    const floorAt = (x, y) => {
      if (map.is_floor(new V(x, y))) return { x, y };
      // A monster inside a wall (a knockback can put one there): the nearest floor tile, and the place is remembered for the report.
      for (let r = 1; r <= 5; r++) for (let dy = -r; dy <= r; dy++) for (let dx = -r; dx <= r; dx++) if (Math.max(Math.abs(dx), Math.abs(dy)) === r && map.is_floor(new V(x + dx, y + dy))) { if (r > 1) sc.__inWall = [x, y]; return { x: x + dx, y: y + dy }; }
      return { x, y };
    };
    const inside = (i, x, y) => { const r = map.rooms[i].get("rect"); return x > r.position.x && y > r.position.y && x < r.position.x + r.size.x - 1 && y < r.position.y + r.size.y - 1; };
    let hx = 0, hy = 0;
    const nextRoom = () => {
      const rooms = sc.runner.rooms, order = [...(map.main_path ?? []), ...rooms.map((_, i) => i)];
      sc.__noWay = sc.__noWay || new Set();
      for (const pass of ["entered", "cleared"]) for (const i of order) {
        if (rooms[i]?.get(pass) || sc.__noWay.has(pass + i)) continue;
        const t = roomTile(i);
        if (t) return { ...t, room: pass + i, index: i };
      }
      return null;
    };
    for (let i = 0; i < n; i++) {
      if (sc.outcome === "fell" || m.scene !== sc) break;
      const me = sc.sim.fighters[0], px = me.pos.x / 100, py = me.pos.y / 100, tx = Math.floor((px + half.x) / ts), ty = Math.floor((py + half.y) / ts);
      let target = null, near = 1e9, nearest = 1e9, foe = null;
      hx = tx; hy = ty;
      const foes = [];
      for (let k = 1; k < sc.sim.fighters.length; k++) { const f = sc.sim.fighters[k]; if (alive(f) && f.stats.team !== me.stats.team) foes.push(f); }
      for (const f of foes) { const d = Math.hypot(f.pos.x / 100 - px, f.pos.y / 100 - py); if (d < nearest) { nearest = d; foe = f; } }
      if (sc.runner.finished) { const t = sc.runner.chest_feature(0).get("tile"); target = { x: t.x, y: t.y }; }
      else {
        // Awake monsters first; the ones still asleep wake when their room is walked into, so the next room comes before them.
        for (const f of foes) { if (f.__halFar || f.dormant) continue; const fx = Math.floor((f.pos.x / 100 + half.x) / ts), fy = Math.floor((f.pos.y / 100 + half.y) / ts), d = (fx - tx) ** 2 + (fy - ty) ** 2; if (d < near) { near = d; target = { ...floorAt(fx, fy), f }; } }
        if (!target) target = nextRoom();
        // Standing in the room he was sent to, and it is not cleared: one of its monsters was given up on. Hal looks for them again.
        if (target?.room && inside(target.index, hx, hy) && foes.some((f) => f.__halFar)) { for (const f of foes) f.__halFar = false; target = null; continue; }
        if (!target) for (const f of foes) { if (f.__halFar) continue; const fx = Math.floor((f.pos.x / 100 + half.x) / ts), fy = Math.floor((f.pos.y / 100 + half.y) / ts), d = (fx - tx) ** 2 + (fy - ty) ** 2; if (d < near) { near = d; target = { ...floorAt(fx, fy), f }; } }
        if (!target && (foes.some((f) => f.__halFar) || sc.__noWay?.size)) { for (const f of foes) f.__halFar = false; sc.__noWay.clear(); } // everything was given up on: start over
      }
      const s = input();
      if (target) {
        if (!sc.__dist || sc.__tkey !== target.x + "," + target.y || i % 20 === 0) { sc.__dist = flood(target); sc.__tkey = target.x + "," + target.y; }
        const dist = sc.__dist;
        if (dist[ty * W + tx] < 0 && sc.__bad?.size) { sc.__bad.clear(); sc.__dist = null; } // a tile Hal avoided closed the only way: forget them
        else if (dist[ty * W + tx] < 0) { if (target.f) target.f.__halFar = true; else if (target.room) sc.__noWay.add(target.room); } // no way there for now: look elsewhere
        let best = -1, bd = dist[ty * W + tx] < 0 ? 1e9 : dist[ty * W + tx];
        for (let d = 0; d < 8; d++) { const nx = tx + DIRS[d][0], ny = ty + DIRS[d][1]; if (nx < 0 || ny < 0 || nx >= W || ny >= Hh) continue; const v = dist[ny * W + nx]; if (v >= 0 && v < bd) { bd = v; best = d; } }
        const stepTo = best >= 0 ? (ty + DIRS[best][1]) * W + tx + DIRS[best][0] : -1;
        if (best >= 0) best = dirTo((tx + DIRS[best][0] + 0.5) * ts - half.x - px, (ty + DIRS[best][1] + 0.5) * ts - half.y - py);
        if (sc.__lp && Math.abs(sc.__lp[0] - px) + Math.abs(sc.__lp[1] - py) < 0.3) sc.__stuck = (sc.__stuck || 0) + 1; else sc.__stuck = 0;
        sc.__lp = [px, py];
        // Caught on a wall's corner: back to the middle of the tile he stands on, and only then a random step.
        // Still caught after that: something stands on the next tile (a brazier, a prop). Hal walks around that tile from now on.
        if (sc.__stuck === 60 && stepTo >= 0 && nearest > 120) { (sc.__bad ??= new Set()).add(stepTo); sc.__dist = null; sc.__stuck = 0; }
        if (sc.__stuck > 10) {
          const mx = (tx + 0.5) * ts - half.x - px, my = (ty + 0.5) * ts - half.y - py;
          best = Math.hypot(mx, my) > 5 && sc.__stuck < 50 ? dirTo(mx, my) : (sc.sim.tick >> 5) % 8;
        }
        // No monster lost health for a while: Hal stands at a wall or out of reach. He closes in for a while, and gives up on that one after.
        if (i % 60 === 0 || sc.__hpAt === undefined) {
          const sum = foes.reduce((a, f) => a + f.health_milli, 0) + foes.length * 1e9;
          if (sum !== sc.__hpSum) { sc.__hpSum = sum; sc.__hpAt = sc.sim.tick; }
          const idle = sc.sim.tick - sc.__hpAt;
          sc.__push = idle > 240;
          if (idle > 1500 && target.f) { target.f.__halFar = true; sc.__hpAt = sc.sim.tick; }
          if (idle > 3000 && target.room) { sc.__noWay.add(target.room); sc.__hpAt = sc.sim.tick; }
        }
        const push = sc.__push && !sc.runner.finished;
        if (push) style = "melee";
        const reach = style === "ranged" ? 300 : push ? 30 : 110;
        s.move_dir = nearest < reach && !sc.runner.finished ? -1 : best;
        // A ranged fighter steps back from what comes too close (when the floor behind is free), a melee one stands and fights.
        if (style === "ranged" && foe && nearest < 150 && !sc.runner.finished) {
          const away = dirTo(px - foe.pos.x / 100, py - foe.pos.y / 100), ax = tx + DIRS[away][0], ay = ty + DIRS[away][1];
          if (map.is_floor(new V(ax, ay))) s.move_dir = away;
        }
        if (nearest < (style === "ranged" ? 460 : 260)) s.normal = sc.sim.tick % 2 === 0;
        if (sc.runner.finished && sc.runner.at_chest(0)) s.move_dir = -1;
      }
      m.step(s); H.ticks++;
      if (sc.runner.finished && sc.runner.at_chest(0)) break;
    }
    const f0 = sc.sim.fighters[0];
    return { tick: sc.sim.tick, hp: f0.health_milli, kills: sc.runner.kills, finished: !!sc.runner.finished, outcome: sc.outcome, atChest: !!(sc.runner.finished && sc.runner.at_chest(0)),
      level: m.character.level, foes: sc.sim.fighters.filter((f, k) => k > 0 && alive(f)).length, rooms: sc.runner.rooms.filter((r) => r.get("cleared")).length + "/" + sc.runner.rooms.length,
      pos: [Math.round(f0.pos.x / 100), Math.round(f0.pos.y / 100)], inWall: sc.__inWall ?? null, wallBox: sc.__wallBox ?? null };
  };

  // ---- Survivor: kite the nearest foe, let the auto combat fight; stops at a card pick or the end of the run ----
  H.survive = (n) => {
    const m = window.__mode;
    for (let i = 0; i < n; i++) {
      if (m.overlay.open || m.run.won || m.run.fell) break;
      const sim = m.sim, me = sim.fighters[0];
      let bd = 1e18, bf = null;
      for (let k = 1; k < sim.fighters.length; k++) { const f = sim.fighters[k]; if (!alive(f)) continue; const d = (f.pos.x - me.pos.x) ** 2 + (f.pos.y - me.pos.y) ** 2; if (d < bd) { bd = d; bf = f; } }
      const s = input();
      if (bf && bd < (160 * 100) ** 2) s.move_dir = dirTo(me.pos.x - bf.pos.x, me.pos.y - bf.pos.y); // too close: step away
      else if (bf && bd > (420 * 100) ** 2) s.move_dir = dirTo(bf.pos.x - me.pos.x, bf.pos.y - me.pos.y);
      m.step(s); H.ticks++;
    }
    const me = m.sim.fighters[0];
    return { tick: m.run.tick, cards: !!m.overlay.open, won: !!m.run.won, fell: !!m.run.fell, over: !!(m.run.won || m.run.fell), hp: me.health_milli, level: m.run.level ?? null, xp: Number(m.run.xp ?? 0), foes: m.sim.fighters.length - 1 };
  };

  // ---- A walker for any scene with wall rectangles (sim.config.walls): a coarse grid, a flood from the goal, downhill steps ----
  const walker = (sim, C = 32, pad = 16) => {
    const hw = sim.config.arena_half_width, hh = sim.config.arena_half_height, W = Math.ceil((2 * hw) / C), Hh = Math.ceil((2 * hh) / C), g = new Uint8Array(W * Hh);
    for (const r of sim.config.walls) {
      const p = r.position, sz = r.size;
      for (let y = Math.max(0, Math.floor((p.y - pad + hh) / C)); y <= Math.min(Hh - 1, Math.floor((p.y + sz.y + pad + hh) / C)); y++)
        for (let x = Math.max(0, Math.floor((p.x - pad + hw) / C)); x <= Math.min(W - 1, Math.floor((p.x + sz.x + pad + hw) / C)); x++) g[y * W + x] = 1;
    }
    const cell = (x, y) => [Math.max(0, Math.min(W - 1, Math.floor((x + hw) / C))), Math.max(0, Math.min(Hh - 1, Math.floor((y + hh) / C)))];
    const floods = new Map();
    const flood = (gx, gy) => {
      const key = Math.round(gx) + "," + Math.round(gy);
      if (floods.has(key)) return floods.get(key);
      const d = new Int32Array(W * Hh).fill(-1), q = [];
      let [cx0, cy0] = cell(gx, gy);
      // The goal itself may be inside a prop: start from the nearest free cell.
      for (let r = 0; r < 12 && g[cy0 * W + cx0]; r++) for (const [dx, dy] of DIRS) { const x = cx0 + dx * (r + 1), y = cy0 + dy * (r + 1); if (x >= 0 && y >= 0 && x < W && y < Hh && !g[y * W + x]) { cx0 = x; cy0 = y; break; } }
      d[cy0 * W + cx0] = 0; q.push(cy0 * W + cx0);
      for (let h = 0; h < q.length; h++) {
        const c = q[h], cx = c % W, cy = (c / W) | 0;
        for (const [dx, dy] of DIRS) {
          const nx = cx + dx, ny = cy + dy;
          if (nx < 0 || ny < 0 || nx >= W || ny >= Hh || d[ny * W + nx] >= 0 || g[ny * W + nx]) continue;
          if (dx && dy && (g[cy * W + nx] || g[ny * W + cx])) continue;
          d[ny * W + nx] = d[c] + 1; q.push(ny * W + nx);
        }
      }
      if (floods.size > 40) floods.clear();
      floods.set(key, d);
      return d;
    };
    /** The facing to walk from (px, py) toward the goal, or -1 when there is no way. */
    const toward = (px, py, gx, gy) => {
      const d = flood(gx, gy), [cx, cy] = cell(px, py);
      let best = -1, bd = d[cy * W + cx] < 0 ? 1e9 : d[cy * W + cx];
      for (let k = 0; k < 8; k++) { const nx = cx + DIRS[k][0], ny = cy + DIRS[k][1]; if (nx < 0 || ny < 0 || nx >= W || ny >= Hh) continue; const v = d[ny * W + nx]; if (v >= 0 && v < bd) { bd = v; best = k; } }
      if (best < 0) return d[cy * W + cx] === 0 ? dirTo(gx - px, gy - py) : -1;
      return dirTo((cx + DIRS[best][0] + 0.5) * C - hw - px, (cy + DIRS[best][1] + 0.5) * C - hh - py);
    };
    const reachable = (px, py, gx, gy) => { const d = flood(gx, gy), [cx, cy] = cell(px, py); return !!g[cy * W + cx] || d[cy * W + cx] >= 0; }; // brushing a wall is not "no way"
    return { toward, reachable };
  };

  // ---- The Open World: to the nearest camp not seen yet, fight what wakes, open chests, then home through the gate ----
  H.world = (n, home = false) => {
    const m = window.__mode, sim = m.sim, map = m.runner.map;
    if (!m.__walker || m.__walkerSim !== sim) { m.__walker = walker(sim); m.__walkerSim = sim; m.__visited = new Set(); m.__skipped = new Set(); m.__chests = 0; m.__campAt = sim.tick; }
    const nav = m.__walker;
    let left = false;
    for (let i = 0; i < n; i++) {
      const me = sim.fighters[m.me], px = me.pos.x / 100, py = me.pos.y / 100;
      let best = null, bd = 1e18;
      for (let k = 0; k < sim.fighters.length; k++) { const f = sim.fighters[k]; if (k === m.me || !alive(f) || f.dormant || f.stats.team === me.stats.team) continue; const d = (f.pos.x - me.pos.x) ** 2 + (f.pos.y - me.pos.y) ** 2; if (d < bd) { bd = d; best = f; } }
      const s = input(), near = best ? Math.sqrt(bd) / 100 : 1e9;
      const prompt = m.prompt();
      if (/open the chest/.test(prompt)) { m.pendingUse = true; m.__chests++; }
      if (near < 260) s.normal = sim.tick % 2 === 0;
      let goal = null;
      if (near < 90) { /* in reach: stand and fight */ }
      else if (near < 420 && !home) goal = { x: best.pos.x / 100, y: best.pos.y / 100 };
      else if (home) { goal = { x: map.gate.x, y: map.gate.y }; if (/return to the castle/.test(prompt)) { m.pendingUse = true; left = true; } }
      else {
        let td = 1e18, tk = -1;
        map.camps.forEach((c, k) => { if (m.__visited.has(k) || m.__skipped.has(k)) return; const ce = c.get("center"), d = Math.hypot(ce.x - px, ce.y - py); if (d < td) { td = d; tk = k; goal = { x: ce.x, y: ce.y }; } });
        if (tk !== m.__camp) { m.__camp = tk; m.__campAt = sim.tick; }
        if (tk >= 0 && td < 300) m.__visited.add(tk);
        // A camp Hal cannot get to (no way, or a minute and a half of walking): on to the next.
        else if (tk >= 0 && (!nav.reachable(px, py, goal.x, goal.y) || sim.tick - m.__campAt > 5400)) { m.__skipped.add(tk); goal = null; }
      }
      if (goal) {
        s.move_dir = nav.toward(px, py, goal.x, goal.y);
        if (m.__lp && Math.abs(m.__lp[0] - px) + Math.abs(m.__lp[1] - py) < 0.3) m.__stuck = (m.__stuck || 0) + 1; else m.__stuck = 0;
        m.__lp = [px, py];
        if (m.__stuck > 40) s.move_dir = (sim.tick >> 5) % 8;
      }
      m.step(s); H.ticks++;
      if (left) break;
    }
    const f = sim.fighters[m.me];
    return { tick: sim.tick, kills: Number(m.runner.kills ?? 0), xp: Number(m.runner.xp ?? 0), visited: m.__visited.size, skipped: m.__skipped.size, camps: map.camps.length, chests: m.__chests, hp: f.health_milli, left, prompt: m.prompt(),
      pos: [Math.round(f.pos.x / 100), Math.round(f.pos.y / 100)] };
  };

  // ---- Battles: a siege to its end, toward the nearest enemy ----
  H.battle = (n) => {
    const m = window.__mode;
    for (let i = 0; i < n && !m.run.is_over(); i++) {
      const me = m.sim.fighters[0];
      let best = null, bd = 1e18;
      for (const f of m.sim.fighters) { if (f === me || f.stats.team === me.stats.team || !alive(f) || f.dormant) continue; const d = Math.hypot(f.pos.x - me.pos.x, f.pos.y - me.pos.y); if (d < bd) { bd = d; best = f; } }
      const s = input();
      if (best && bd > 6000) s.move_dir = dirTo(best.pos.x - me.pos.x, best.pos.y - me.pos.y);
      m.step(s); H.ticks++;
    }
    return { over: !!m.run.is_over(), won: !!m.run.won, lost: !!m.run.lost, reason: String(m.run.lost_reason ?? ""), kills: Number(m.run.kills ?? 0), wave: Number(m.run.wave ?? 0), tick: m.sim.tick };
  };

  // ---- The Duel Pit and the Training Room: close in and fight ----
  H.duel = (n) => {
    const m = window.__mode, sim = m.sim ?? m.room.sim;
    for (let i = 0; i < n && (m.outcome === undefined || m.outcome === ""); i++) {
      const me = sim.fighters[0], foe = sim.fighters[1], dx = foe.pos.x - me.pos.x, dy = foe.pos.y - me.pos.y;
      const s = input();
      if (Math.hypot(dx, dy) > 3000) s.move_dir = dirTo(dx, dy);
      s.normal = i % 6 < 3;
      m.step(s); H.ticks++;
    }
    const me = sim.fighters[0], foe = sim.fighters[1];
    return { outcome: m.outcome ?? null, wins: m.wins ?? null, round: m.round ?? null, tick: sim.tick, hp: me.health_milli, foeHp: foe.health_milli };
  };

  // ---- Menus: what is on the screen, as text (the menu window over the game, or the page itself) ----
  H.menu = () => {
    const layer = document.querySelector(".kf-menu:not([hidden])");
    if (!layer) return null;
    const vis = (e) => !!(e.offsetWidth || e.offsetHeight);
    return {
      title: layer.querySelector("h1.title")?.textContent ?? "",
      crumbs: [...layer.querySelectorAll(".crumbs span")].map((e) => e.textContent),
      text: (layer.querySelector(".body")?.innerText ?? "").replace(/\s+/g, " ").slice(0, 400),
      buttons: [...layer.querySelectorAll(".body button, .body [data-f], .body [role=tab]")].filter(vis).map((e) => ({ t: (e.textContent || e.getAttribute("aria-label") || e.getAttribute("title") || "").replace(/\s+/g, " ").trim().slice(0, 40), off: !!e.disabled })),
    };
  };
  /** The open menu as an indented outline of its elements (for writing a new feature: what is there to click). */
  H.outline = (max = 80) => {
    const b = document.querySelector(".kf-menu:not([hidden]) .body");
    if (!b) return null;
    const walk = (e, d) => {
      let s = "";
      if (d > 6) return s;
      for (const c of e.children) {
        const cls = typeof c.className === "string" && c.className ? "." + c.className.trim().split(/\s+/).join(".") : "";
        const own = [...c.childNodes].filter((n) => n.nodeType === 3).map((n) => n.textContent.trim()).join(" ").slice(0, 40);
        s += "  ".repeat(d) + c.tagName.toLowerCase() + cls + (c.disabled ? "[off]" : "") + (c.dataset.f !== undefined ? "[f]" : "") + (own ? " '" + own + "'" : "") + "\n" + walk(c, d + 1);
      }
      return s;
    };
    return (document.querySelector(".kf-menu:not([hidden]) h1.title")?.textContent ?? "") + "\n" + walk(b, 0).split("\n").slice(0, max).join("\n");
  };
  /** Goes to a courtyard stop on foot and presses Interact there. */
  H.use = (id) => { let w = null; for (let i = 0; i < 40 && w?.spot !== id; i++) w = H.walkTo(id, 400); if (w?.spot === id) H.interact(3); return w; };
})();
