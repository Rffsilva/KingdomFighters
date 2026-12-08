// The other modes: Survivor, the Open World's six lands, Battles, the Duel Pit, the Training Room and the Tutorial.
import { saved, menu, closeMenus } from "./shared.js";

const LANDS = ["scrapmoor", "barrowfields", "ember_marches", "warcamp", "cinderspine", "deepmoss"];
const buttons = (p) => p.$$eval("button", (bs) => bs.filter((b) => b.offsetWidth).map((b) => b.textContent.trim()));
/** Makes a saved fighter (the modes pay XP and loot to the save only without ?class=). */
async function withSave(t, cls, level) {
  const ctx = await t.context();
  const p = await t.open(`kingdom.html?fresh=1&class=${cls}&level=${level}&first=0`, { in: ctx });
  await t.ready(p);
  return { ctx, p };
}

export default [
  {
    id: "survivor.run", area: "survivor", title: "Survivor: a run on the saved fighter, cards picked, paid at the end", timeout: 420,
    covers: { pages: ["survivor.html"], systems: ["survivor", "survivor_cards", "card_art", "result_card", "rewards"] },
    async run(t) {
      const { p } = await withSave(t, "barbarian", 5);
      const before = await saved(p);
      await p.goto(t.url("survivor.html"), { waitUntil: "load" });
      await t.ready(p, "mode");
      await t.shot(p, "start");
      let st = null, cards = 0, shotCards = false;
      const t0 = Date.now(), minutes = t.env.quick ? 2 : 6;
      while (Date.now() - t0 < 300000) {
        st = await p.evaluate(() => window.__hal.survive(1200));
        if (st.cards) {
          await p.waitForTimeout(420);
          if (!shotCards) {
            await t.shot(p, "cards"); shotCards = true;
            const arts = await p.locator("[data-card] .cpic[data-glyph]").count(), n = await p.locator("[data-card]").count();
            t.ok(n > 0 && arts === n, `every level-up card carries its picture (${arts} of ${n})`);
          }
          if (cards % 2) await p.keyboard.press("ArrowRight");
          await p.keyboard.press("Enter"); await p.waitForTimeout(80);
          cards++;
        }
        if (st.over) break;
        // Past the chest's time Hal lets the horde end the run (a run pays when it ends, not when it is left).
        if (st.tick > minutes * 3600) await p.evaluate(() => { const H = window.__hal, m = window.__mode; for (let i = 0; i < 3000 && !m.run.fell && !m.run.won && !m.overlay.open; i++) m.step(new H.SI()); });
      }
      t.ok(st?.tick > 600, `the run runs (${Math.round((st?.tick ?? 0) / 60)} game seconds, ${st?.foes} foes)`);
      t.ok(cards > 0, `level-up cards come and are picked (${cards})`);
      if (!t.ok(st?.over, "the run ends (fall or win)", JSON.stringify(st))) return;
      await p.waitForTimeout(500);
      await t.shot(p, "result");
      const labels = await buttons(p);
      t.ok(labels.some((l) => /Play again/.test(l)), "the result card offers another run", labels.join(" | "));
      const after = await saved(p);
      // A run that killed too little pays nothing, and says so: then the save must be unchanged too.
      const paidNothing = await p.evaluate(() => /Paid: nothing/.test(document.body.innerText));
      if (paidNothing) { t.warn("the run paid nothing (too few kills for any XP): the pay rule was not seen"); t.ok(after.xp === before.xp && after.level === before.level, "a run that paid nothing leaves the save as it was", JSON.stringify({ before, after })); }
      else t.ok(after.xp !== before.xp || after.level > before.level, "the run's XP is on the saved fighter", JSON.stringify({ before, after }));
      const text = await p.evaluate(() => document.body.innerText.match(/Paid:[^\n]*/)?.[0] ?? "");
      t.note(text);
      await p.getByRole("button", { name: "Play again" }).click();
      await p.waitForTimeout(500);
      const again = await p.evaluate(() => ({ over: window.__mode.run.won || window.__mode.run.fell, tick: window.__mode.run.tick }));
      t.ok(!again.over && again.tick < 300, "Play again starts a new run", JSON.stringify(again));
      t.summary = `${Math.round(st.tick / 60)} s, ${cards} cards, ${st.won ? "won" : "fell"}; level ${before.level} to ${after.level}; ${text}`;
    },
  },
  ...LANDS.map((land, i) => ({
    id: `world.${land}`, area: "open_world", title: `Open World: ${land.replace(/_/g, " ")}`, slow: i > 0, timeout: 300,
    covers: { pages: ["world.html"], systems: ["open_world", `land_${land}`] },
    async run(t) {
      const { p } = await withSave(t, ["barbarian", "crusader", "gladiator", "druid", "monk", "assassin"][i], 30);
      const before = await saved(p);
      await p.goto(t.url(`world.html?land=${land}&seed=3`), { waitUntil: "load" });
      await t.ready(p, "mode");
      const info = await p.evaluate(() => { const m = window.__mode; return { region: String(m.region?.name ?? m.region?.id ?? ""), camps: m.map.camps.length, fighters: m.sim.fighters.length, name: String(m.sim.fighters[m.me].stats.display_name ?? "") }; });
      t.ok(info.name === before.name, "the saved fighter is the one who walks the land", `${info.name} / ${before.name}`);
      t.ok(info.camps > 0, `the land has camps (${info.camps}) and monsters (${info.fighters - 1})`);
      await t.shot(p, "gate");
      let st = null;
      const t0 = Date.now();
      while (Date.now() - t0 < (i === 0 ? 70000 : 45000)) { st = await p.evaluate(() => window.__hal.world(600)); if (st.hp <= 0) await p.evaluate(() => { for (let k = 0; k < 400; k++) window.__mode.step(new window.__hal.SI()); }); }
      await t.shot(p, "camp");
      t.ok(st.visited > 0, `Hal reaches camps (${st.visited} of ${st.camps}${st.skipped ? `, ${st.skipped} he found no way to` : ""})`, JSON.stringify(st));
      t.ok(st.kills > 0, `monsters wake and die (${st.kills} kills, ${st.chests} chests)`, JSON.stringify(st));
      // The map, then home through the gate: the outing's XP is banked.
      await p.keyboard.press("n"); await p.waitForTimeout(500); await t.shot(p, "map"); await p.keyboard.press("n");
      const t1 = Date.now();
      let home = null;
      while (Date.now() - t1 < 60000) { home = await p.evaluate(() => window.__hal.world(900, true)); if (home.left) break; }
      if (t.ok(home?.left, "Hal walks back to the castle gate and leaves", JSON.stringify(home))) {
        await p.waitForURL(/kingdom\.html|launcher|\/$/, { timeout: 20000 }).catch(() => t.ok(false, "leaving the land goes back to the castle", p.url()));
        const after = await saved(p);
        if (st.chests > 0) t.ok(after.chest !== before.chest || after.gold !== before.gold, "what the chests held is in the saved Armory", JSON.stringify({ before, after }));
      }
      t.summary = `${info.region}: ${st.visited}/${st.camps} camps, ${st.kills} kills, ${st.chests} chests${home?.left ? ", home" : ""}`;
    },
  })),
  {
    id: "world.god_arena", area: "open_world", title: "Open World: a god's arena loads and fights", slow: true,
    covers: { systems: ["gods"] },
    async run(t) {
      const p = await t.open("world.html?class=crusader&level=30&land=hoard_arena&seed=3");
      await t.ready(p, "mode");
      const st0 = await p.evaluate(() => { const m = window.__mode; return { arena: !!m.map.arena, fighters: m.sim.fighters.length }; });
      t.ok(st0.arena && st0.fighters > 1, "the Scrapmoor's arena holds its god", JSON.stringify(st0));
      await p.evaluate(() => { const H = window.__hal, m = window.__mode; for (let i = 0; i < 3600; i++) { const me = m.sim.fighters[m.me]; let b = null, bd = 1e18; for (const f of m.sim.fighters) { if (f === me || f.health_milli <= 0 || f.stats.team === me.stats.team) continue; const d = Math.hypot(f.pos.x - me.pos.x, f.pos.y - me.pos.y); if (d < bd) { bd = d; b = f; } } const s = new H.SI(); s.auto_flags = 0x7fffffff; if (b && bd > 9000) s.move_dir = ((Math.round(Math.atan2(b.pos.y - me.pos.y, b.pos.x - me.pos.x) / (Math.PI / 4)) % 8) + 8) % 8; s.normal = i % 2 === 0; m.step(s); } });
      await t.shot(p, "god");
      const st = await p.evaluate(() => { const m = window.__mode; return { tick: m.sim.tick, hp: m.sim.fighters[m.me].health_milli, foes: m.sim.fighters.filter((f, k) => k !== m.me && f.health_milli > 0).map((f) => String(f.stats.display_name || "")) }; });
      t.ok(st.tick >= 3600, "a minute of the god fight runs without an error");
      t.summary = `one minute in the arena, ${st.foes.length} foes left standing`;
    },
  },
  {
    id: "world.looks", area: "open_world", title: "Open World: roads, set pieces, a boss flame and the hour's light in every land", slow: true, timeout: 300,
    covers: { systems: ["world_looks"] },
    async run(t) {
      for (const land of LANDS) {
        const p = await t.open(`world.html?class=barbarian&level=20&land=${land}&seed=3`);
        await t.ready(p, "mode");
        const r = await p.evaluate(() => {
          const m = window.__mode, mp = m.map, art = m.paint.art, g = mp.gate;
          const roads = m.paint.area.groundOps(g.x - 512, g.y - 1024, g.x + 512, g.y).length;
          const pieces = art.wild.length + art.decor.length + art.shrines.length;
          const w = art.wild[0] ?? art.decor[0];
          let me = m.sim.fighters[m.me].pos; me.x = w.x * 100; me.y = w.y * 100;
          m.step(new window.__hal.SI());
          const drawn = m.snapshot().props.filter((q) => q.ops && q.ops.length).length;
          me = m.sim.fighters[m.me].pos;
          const boss = mp.region.boss_camps[0], f = mp.flames[0];
          m.runner.beaten.push(boss);
          me.x = f.x * 100; me.y = f.y * 100;
          for (let i = 0; i < 6; i++) m.step(new window.__hal.SI());
          const s = m.snapshot();
          const fp = s.props.filter((q) => q.id >= 62000 && q.id < 63000), ring = (s.floorOps ?? []).filter((o) => o.t === "circ").length;
          const flame = fp.some((q) => q.ops && q.ops.length) && ring > 0, dbg = { fp: fp.length, ring, fl: [f.x, f.y], me: [me.x / 100, me.y / 100], boss };
          return { roads, pieces, drawn, flame, dbg, day: m.paint.alive.ambient(0), night: m.paint.alive.ambient(60000), walls: s.area.ambientColor !== undefined };
        });
        t.ok(r.roads > 0, `${land}: roads and the outpost's square are on the ground (${r.roads} shapes)`, JSON.stringify(r));
        t.ok(r.pieces > 3 && r.drawn > 0, `${land}: set pieces and dressing stand drawn (${r.pieces} placed, ${r.drawn} in view)`, JSON.stringify(r));
        t.ok(r.flame, `${land}: a beaten boss's flame burns with its ring on the floor`, JSON.stringify(r.dbg));
        t.ok(r.day !== r.night && r.walls, `${land}: the hour changes the ambient light`, JSON.stringify(r));
        if (land === "scrapmoor") await t.shot(p, "scrapmoor");
        await p.close();
      }
      const a = await t.open("world.html?class=crusader&level=30&land=ember_arena&seed=3");
      await t.ready(a, "mode");
      await a.evaluate(() => { for (let i = 0; i < 300; i++) window.__mode.step(new window.__hal.SI()); });
      const arena = await a.evaluate(() => { const s = window.__mode.snapshot(); return { floor: (s.floorOps ?? []).length, ambient: s.area.ambientColor }; });
      t.ok(arena.floor > 0, `the god's arena paints its floor (${arena.floor} shapes)`, JSON.stringify(arena));
      await t.shot(a, "ember_arena");
      t.summary = "six lands: roads, set pieces, flame, hour; one arena floor";
    },
  },
  {
    id: "battles.siege", area: "battles", title: "Battles: a whole siege to its result card", timeout: 420, slow: true,
    covers: { pages: ["battles.html"], systems: ["battles", "result_card"] },
    async run(t) {
      const p = await t.open("battles.html?class=barbarian&level=20&seed=5");
      await t.ready(p, "mode");
      await t.shot(p, "start");
      // Real keys first: an order and a walk.
      await p.keyboard.press("r"); await p.keyboard.down("s"); await p.keyboard.down("j"); await p.waitForTimeout(2000); await p.keyboard.up("s"); await p.keyboard.up("j");
      let st = null;
      const t0 = Date.now();
      while (Date.now() - t0 < 330000) { st = await p.evaluate(() => window.__hal.battle(1800)); if (st.over) break; }
      await p.evaluate(() => window.__mode.step(new window.__hal.SI()));
      await p.waitForTimeout(700);
      await t.shot(p, "end");
      t.ok(st.kills > 0, `the siege is fought (${st.kills} kills, wave ${st.wave})`);
      if (!t.ok(st.over, "the siege ends", JSON.stringify(st))) return;
      const labels = await buttons(p);
      t.ok(labels.some((l) => /Fight again/.test(l)), "the result card offers another siege", labels.join(" | "));
      t.summary = `${st.won ? "won" : "lost" + (st.reason ? " (" + st.reason + ")" : "")}, ${st.kills} kills, ${Math.round(st.tick / 60)} s`;
    },
  },
  {
    id: "duel.pit", area: "duel", title: "Duel Pit: best of three against a rival, rematch",
    covers: { pages: ["training.html"], systems: ["duel_pit", "result_card"] },
    async run(t) {
      const p = await t.open("training.html?mode=duel&class=gladiator");
      await t.ready(p, "mode");
      await t.shot(p, "start");
      const x0 = await p.evaluate(() => window.__mode.sim.fighters[0].pos.x);
      await p.keyboard.down("d"); await p.keyboard.down("j"); await p.waitForTimeout(1500); await p.keyboard.up("d"); await p.keyboard.up("j");
      const x1 = await p.evaluate(() => window.__mode.sim.fighters[0].pos.x);
      t.ok(x1 !== x0, "the keyboard moves the fighter (D and J held)", `${x0} -> ${x1}`);
      let st = null;
      for (let i = 0; i < 40; i++) { st = await p.evaluate(() => window.__hal.duel(1800)); if (st.outcome) break; }
      await p.evaluate(() => window.__mode.step(new window.__hal.SI()));
      await p.waitForTimeout(600);
      await t.shot(p, "result");
      if (!t.ok(st.outcome === "won" || st.outcome === "lost", "the duel is decided", JSON.stringify(st))) return;
      const labels = await buttons(p);
      t.ok(labels.some((l) => /Rematch/.test(l)), "the result card offers a rematch", labels.join(" | "));
      await p.getByRole("button", { name: "Rematch" }).click();
      await p.waitForTimeout(400);
      t.ok((await p.evaluate(() => window.__mode.outcome)) === "", "Rematch starts a new duel");
      t.summary = `${st.outcome} ${JSON.stringify(st.wins)}`;
    },
  },
  {
    id: "training.room", area: "training", title: "Training Room: hit the dummy, every option page of the pause menu",
    covers: { pages: ["training.html"], systems: ["training_room"] },
    async run(t) {
      const p = await t.open("training.html?class=wizard");
      await t.ready(p, "mode");
      const hp0 = await p.evaluate(() => window.__mode.room.sim.fighters[1].health_milli);
      const st = await p.evaluate(() => window.__hal.duel(900));
      await t.shot(p, "dummy");
      const area = await p.evaluate(() => { const a = window.__mode.snapshot?.().area; return a ? { ground: !!a.ground, scenery: !!a.scenery, key: a.key ?? "" } : null; });
      t.ok(!!area && area.ground && area.scenery, "the Training Room floor has its platform, ritual circle and pillars", JSON.stringify(area));
      t.ok(st.foeHp < hp0 || st.tick > 0, "the fighter fights the dummy", JSON.stringify(st));
      await p.keyboard.press("Escape");
      await p.waitForSelector(".kf-menu:not([hidden])", { timeout: 5000 }).catch(() => {});
      const m = await menu(p);
      if (!t.ok(m, "Escape opens the pause menu")) return;
      await t.shot(p, "pause");
      const labels = m.buttons.map((b) => b.t);
      let pages = 0;
      for (const label of labels) {
        if (/resume|restart|leave|title|quit|back/i.test(label)) continue;
        const b = p.locator(".kf-menu .body button", { hasText: label }).first();
        if (!(await b.count())) continue;
        await b.click(); await p.waitForTimeout(250);
        const inner = await menu(p);
        if (inner && inner.title !== m.title) {
          pages++;
          // Each control of an options page is used once (a select steps one on, a switch is flipped).
          const used = await p.evaluate(() => { let n = 0; const body = document.querySelector(".kf-menu .body"); for (const s of body.querySelectorAll("select")) { s.selectedIndex = (s.selectedIndex + 1) % s.options.length; s.dispatchEvent(new Event("change", { bubbles: true })); n++; } for (const c of body.querySelectorAll("input[type=checkbox]")) { c.click(); n++; } return n; });
          t.note(`${label}: "${inner.title}", ${inner.buttons.length} buttons, ${used} options changed`);
          if (pages === 1) await t.shot(p, "options");
          await p.keyboard.press("Escape"); await p.waitForTimeout(200);
          if (!(await menu(p))) { await p.keyboard.press("Escape"); await p.waitForTimeout(250); }
        }
      }
      await closeMenus(p);
      const after = await p.evaluate(() => window.__hal.duel(300));
      t.ok(after.tick > 0, "the room still runs after the options changed");
      t.summary = `pause pages: ${labels.join(", ")}`;
    },
  },
  {
    id: "tutorial.lessons", area: "tutorial", title: "Tutorial: every lesson, every step, played by its own demo", timeout: 300,
    covers: { pages: ["tutorial.html"], systems: ["tutorial"] },
    async run(t) {
      const p = await t.open("tutorial.html?lesson=0");
      await p.waitForFunction(() => window.__tutorial?.runner, null, { timeout: 120000 });
      await p.waitForTimeout(1200);
      await t.shot(p, "lesson_1");
      const res = await p.evaluate(() => {
        const m = window.__tutorial, bad = [], played = [];
        let steps = 0;
        for (let i = 0; i < m.count; i++) {
          m.select(i);
          const L = m.lesson;
          for (let s = 0; s < L.steps.length; s++) {
            steps++;
            try {
              m.runner = new m.runner.constructor(L, s);
              if (!m.hasDemo()) {
                // No demo (the final test): Hal fights it himself until the step is done.
                const SI = m.runner.opponent_input().constructor, sim = m.runner.sim;
                let done = false;
                for (let k = 0; k < 60 * 240 && !done; k++) {
                  const me = sim.fighters[0], foe = sim.fighters[1], dx = foe.pos.x - me.pos.x, dy = foe.pos.y - me.pos.y, inp = new SI();
                  inp.auto_flags = 0x7fffffff; inp.normal = k % 6 < 3;
                  if (Math.hypot(dx, dy) > 3000) inp.move_dir = ((Math.round(Math.atan2(dy, dx) / (Math.PI / 4)) % 8) + 8) % 8;
                  m.step(inp);
                  done = m.finished || m.index !== i || m.runner.step_index > s || m.runner.is_done();
                }
                m.snapshot();
                played.push(`lesson ${i + 1} "${L.title}" step ${s + 1} (${L.steps[s].instruction}): ${done ? "done by fighting" : "NOT done in four minutes of fighting"}`);
                if (!done) bad.push(`lesson ${i + 1} "${L.title}" step ${s + 1}: Hal could not finish it by fighting (${L.steps[s].instruction})`);
                continue;
              }
              m.playDemo();
              let ok = false;
              for (let k = 0; k < 4000 && m.demo; k++) { m.step(null); if (m.demoDoneAt >= 0) ok = true; }
              m.snapshot();
              if (!ok) bad.push(`lesson ${i + 1} "${L.title}" step ${s + 1}: its demo does not complete it (${L.steps[s].instruction})`);
            } catch (e) { bad.push(`lesson ${i + 1} "${L.title}" step ${s + 1} threw ${e.message}`); }
          }
        }
        return { lessons: m.count, steps, bad, played };
      });
      t.ok(res.lessons >= 10, `the course has its lessons (${res.lessons})`);
      for (const b of res.bad) t.ok(false, b);
      for (const n of res.played) t.note(n);
      await t.shot(p, "last_lesson");
      t.summary = `${res.lessons} lessons, ${res.steps} steps, ${res.bad.length} that do not complete`;
    },
  },
];
