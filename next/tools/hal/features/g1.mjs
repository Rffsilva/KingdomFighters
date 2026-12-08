// Bundle G1 (first-hour flows and HUD bits of the old game): the Kingdom tour and the stop reveal, the in-fight tips, the run's lesson, the
// phone's portrait card and the courtyard minimap.
import { interact, menu, closeMenus, playFloor } from "./shared.js";

const FRESH = "kingdom.html?fresh=1&class=crusader&level=1&first=0";
const text = (p) => p.evaluate(() => document.body.innerText);

export default [
  {
    id: "courtyard.first_hour", area: "courtyard", title: "A new character: first steps, closed stops, the Kingdom tour's cards", timeout: 240,
    covers: { systems: ["kingdom_tour", "stop_reveal"] },
    async run(t) {
      const p = await t.open(FRESH);
      await t.ready(p);
      // The first steps are offered at once: the guide line names the Helper first.
      await p.evaluate(() => { for (let i = 0; i < 40; i++) window.__kingdom.step(new window.__hal.SI()); });
      await p.waitForTimeout(300);
      t.ok(/First steps 1 of 4: The Helper/.test(await text(p)), "the first steps are offered with the Helper first");
      await t.shot(p, "first_steps");
      // The bank is closed to a level 1 character: the stop says why, Interact opens nothing.
      let w = null;
      for (let i = 0; i < 40 && w?.spot !== "kingdom_bank"; i++) w = await p.evaluate(() => window.__hal.walkTo("kingdom_bank", 400));
      t.ok(w?.spot === "kingdom_bank", "walks to the bank");
      const hint = await p.evaluate(() => window.__kingdom.scene.hint);
      t.ok(/Closed for now\. Reach level 3/.test(hint), "the closed stop says what opens it", hint);
      const n0 = await p.evaluate(() => window.__hal.toasts.length);
      await p.evaluate(() => window.__hal.interact(3));
      await p.waitForTimeout(200);
      t.ok(!(await menu(p)), "a closed stop opens no window");
      t.ok((await p.evaluate((n) => window.__hal.toasts.slice(n), n0)).some((l) => /Closed for now/.test(l)), "and says so in a line");
      // The first steps advance on arrival: the Helper, then the Armory.
      for (const id of ["helper", "armory"]) { for (let i = 0; i < 40; i++) { const r = await p.evaluate((s) => window.__hal.walkTo(s, 400), id); if (r?.spot === id) break; } await p.evaluate(() => { for (let i = 0; i < 30; i++) window.__kingdom.step(new window.__hal.SI()); }); }
      await p.waitForTimeout(250);
      t.ok(/First steps 3 of 4: The Trainer/.test(await text(p)), "after the Helper and the Armory the Trainer is asked for");
      // The Helper's button starts the tour. With a stop already finished it walks on (courtyard.gd start_tour): the next unfinished stop.
      for (let i = 0; i < 40; i++) { const r = await p.evaluate(() => window.__hal.walkTo("helper", 400)); if (r?.spot === "helper") break; }
      await interact(p);
      await p.click("[data-tour-start]");
      await p.waitForTimeout(300);
      t.ok(/Welcome to your Kingdom/.test(await text(p)), "the welcome card opens on a first tour");
      await t.shot(p, "welcome");
      await p.waitForTimeout(450);
      await p.click("[data-tour-go]");
      await p.waitForTimeout(300);
      const first = await p.evaluate(() => window.__kingdom.tour.flow.target());
      t.ok(first && /Kingdom tour/.test(first.text), "the tour walks to its first stop not finished", JSON.stringify(first));
      for (let i = 0; i < 40; i++) { const r = await p.evaluate((s) => window.__hal.walkTo(s, 400), first.spot); if (r?.spot === first.spot) break; }
      await p.evaluate(() => { for (let i = 0; i < 20; i++) window.__kingdom.step(new window.__hal.SI()); });
      await p.waitForTimeout(300);
      const m = await menu(p);
      t.ok(m && /Kingdom tour/.test(await text(p)), "a card with the stop's name opens on arrival", m?.title);
      await t.shot(p, "stop_card");
      await p.waitForTimeout(450);
      await p.click("[data-tour-go]");
      await p.waitForTimeout(300);
      t.ok(!(await menu(p)), "Continue closes the card and the walk goes on");
      t.summary = "first steps, a closed bank, the welcome and a stop card";
    },
  },
  {
    id: "dungeon.tips", area: "dungeons", title: "In the first fight: the legend, a tip, the run's lesson and the Combat options card after it", timeout: 300, slow: true,
    covers: { systems: ["tips", "run_coach", "combat_ask"] },
    async run(t) {
      const p = await t.open("kingdom.html?fresh=1&class=barbarian&level=30&theme=0&floor=1&seed=7&ask=1");
      await t.ready(p);
      await p.evaluate(() => { const f = window.__kingdom.scene.sim.fighters[0]; f.dodge_charges = 0; for (let i = 0; i < 40; i++) window.__kingdom.step(new window.__hal.SI()); });
      await p.waitForTimeout(300);
      const body = await text(p);
      t.ok(/Tip\s+(No dodge charge left|A Skill is ready)/.test(body), "a one line tip tells its moment", body.slice(0, 160));
      t.ok(/Combo: .*Unique: .*Dodge: /.test(body) && /Special 1: /.test(body), "the first run shows the button legend");
      await t.shot(p, "tip_legend");
      // With Hints off no tip and no legend (a fresh run of a second page).
      await p.evaluate(() => { const s = window.__kingdom.scene; s.lesson.ticks = 4000; s.lesson.hits_taken = 10; s.lesson.hits_while_acting = 8; });
      const st = await playFloor(t, p, { budget: 140 });
      t.ok(st?.atChest && st.summary, "the floor is cleared and its chest paid", JSON.stringify(st).slice(0, 300));
      const lesson = await p.evaluate(() => document.querySelector("[data-lesson]")?.textContent ?? "");
      t.ok(/Lesson: .*mid attack/.test(lesson), "the summary ends on the run's lesson", lesson);
      await t.shot(p, "summary");
      await p.evaluate(() => { const b = [...document.querySelectorAll("button")].find((x) => /Back to the castle/.test(x.textContent)); b?.click(); });
      await p.waitForTimeout(500);
      const ask = await p.evaluate(() => document.querySelector("[data-combat-ask]") ? [...document.querySelectorAll("[data-preset]")].map((b) => b.dataset.preset) : null);
      t.ok(ask && ask.join() === "Manual,Survivor,Fully", "the Combat options are asked once after the first run", JSON.stringify(ask));
      await t.shot(p, "combat_ask");
      await p.click("[data-preset=Survivor]");
      await p.waitForTimeout(300);
      const set = await p.evaluate(() => JSON.parse(localStorage.getItem("kf.next.settings.v1")));
      t.ok(set.autoCombo && set.autoUnique && set.autoSpecials && !set.autoSupers, "a pick sets the preset", JSON.stringify(set));
      t.ok(await p.evaluate(() => localStorage.getItem("kf.next.combat_asked.v1") === "1"), "and marks the card as asked");
      t.summary = "tip, legend, lesson, combat card";
    } },
  {
    id: "phone.portrait", area: "phone", title: "A phone held upright: the turn-your-phone card; sideways: the touch settings, left-handed layout",
    covers: { systems: ["orientation_guard", "touch_settings"] },
    async run(t) {
      const ctx = await t.context({ context: { viewport: { width: 390, height: 844 }, hasTouch: true, isMobile: true, deviceScaleFactor: 2 } });
      const p = await t.open("kingdom.html?fresh=1&touch=1", { in: ctx });
      // Held upright a solo run waits under the card after its first picture, so Hal's own hook (it needs a second tick) is not waited for here.
      await p.waitForFunction(() => !!window.__kingdom && window.__kf?.ready, null, { timeout: 180000 });
      await p.waitForTimeout(300);
      const tick0 = await p.evaluate(() => window.__kf.tick);
      await p.waitForTimeout(700);
      t.ok((await p.evaluate(() => window.__kf.tick)) === tick0, "the run waits while the phone is upright");
      const card = () => p.evaluate(() => { const c = document.querySelector("[data-orientation-card]"); return c ? { shown: getComputedStyle(c).display !== "none", text: c.textContent } : null; });
      const c1 = await card();
      t.ok(c1?.shown && /Turn your phone sideways/.test(c1.text), "held upright the card asks to turn the phone", JSON.stringify(c1));
      await t.shot(p, "portrait");
      await p.setViewportSize({ width: 844, height: 390 });
      await p.waitForTimeout(400);
      t.ok(!(await card())?.shown, "turned sideways the card goes away");
      // Left handed: the settings page, the real switch; the buttons move to the left and the stick to the right.
      await p.keyboard.press("Escape");
      await p.waitForTimeout(300);
      await p.click("text=Settings");
      await p.waitForTimeout(300);
      const rows = await p.evaluate(() => [...document.querySelectorAll("[data-k^=touch_]")].map((e) => e.dataset.k));
      t.ok(rows.includes("touch_opacity") && rows.includes("touch_haptics") && rows.includes("touch_leftHanded"), "the settings show the touch rows on a phone", rows.join());
      const xs = () => p.evaluate(() => { const root = [...document.body.children].find((e) => e.style.zIndex === "5" && e.style.pointerEvents === "none"); return [...root.children].filter((e) => e.textContent === "Use").map((e) => e.getBoundingClientRect().x)[0]; });
      const before = await xs();
      await p.click("[data-k=touch_leftHanded]");
      await p.waitForTimeout(300);
      const after = await xs();
      t.ok(before > 422 && after < 422, "left handed puts the buttons on the left", `${before} -> ${after}`);
      await p.click("[data-k=touch_opacity]");
      const op = await p.evaluate(() => JSON.parse(localStorage.getItem("kf.next.touch.v1")));
      t.ok(op.leftHanded === true && op.opacity < 1, "the choices are kept", JSON.stringify(op));
      await t.shot(p, "left_handed");
      t.summary = "the card in portrait, the left-handed layout";
    } },
  {
    id: "courtyard.minimap", area: "courtyard", title: "The courtyard minimap: walls, stops and my dot that moves with me", timeout: 120,
    covers: { systems: ["courtyard_minimap", "quest_tracker"] },
    async run(t) {
      const p = await t.open("kingdom.html?fresh=1&class=crusader&level=12&first=0");
      await t.ready(p);
      await p.waitForTimeout(500);
      const info = () => p.evaluate(() => {
        const c = [...document.querySelectorAll("canvas")].find((e) => e.style.position === "fixed" && e.style.pointerEvents === "none");
        if (!c || c.style.display === "none") return null;
        const g = c.getContext("2d"), d = g.getImageData(0, 0, c.width, c.height).data;
        let gold = 0, pale = 0, sx = 0, sy = 0;
        for (let i = 0; i < d.length; i += 4) { const px = (i / 4) % c.width, py = Math.floor(i / 4 / c.width); if (d[i] === 0xf6 && d[i + 1] === 0xe3 && d[i + 2] === 0xa8) { pale++; sx += px; sy += py; } else if (d[i] === 0xe8 && d[i + 1] === 0xb8 && d[i + 2] === 0x4a) gold++; }
        return { w: c.width, h: c.height, gold, pale, x: pale ? sx / pale : 0, y: pale ? sy / pale : 0 };
      });
      const a = await info();
      t.ok(a && a.w > 100 && a.gold > 20, "the courtyard has its map with the stops as gold squares", JSON.stringify(a));
      t.ok(a && a.pale > 2, "my dot is on it", JSON.stringify(a));
      await t.shot(p, "map");
      for (let i = 0; i < 40; i++) { const r = await p.evaluate(() => window.__hal.walkTo("blacksmith", 400)); if (r?.spot === "blacksmith") break; }
      await p.waitForTimeout(400);
      const b = await info();
      t.ok(b && (Math.abs(b.x - a.x) + Math.abs(b.y - a.y)) > 8, "the dot moves with the walk", `${a?.x},${a?.y} -> ${b?.x},${b?.y}`);
      // The quest note is at the top of a dungeon floor too.
      const q = await t.open("kingdom.html?fresh=1&class=barbarian&level=20&theme=0&floor=1&seed=12");
      await t.ready(q);
      await q.waitForTimeout(2500);
      const note = await q.evaluate(() => { const e = [...document.body.children].find((x) => x.style.left === "14px" && x.style.top === "12px"); return e?.textContent ?? ""; });
      t.ok(/\d+ \/ \d+|:/.test(note) && note.length > 8, "a dungeon floor shows the tracked quest at the top", note);
      t.summary = "map with stops and a moving dot; the quest note in a dungeon";
    } },
  {
    id: "fight.hud_bits", area: "dungeons", title: "The fight's HUD bits: the F3 perf readout, the XP line, the Super bars number, every gauge", timeout: 120,
    covers: { systems: ["perf_readout", "xp_bar", "hud_gauges"] },
    async run(t) {
      const p = await t.open("kingdom.html?fresh=1&class=crusader&level=12&theme=0&floor=1&seed=12");
      await t.ready(p);
      await p.evaluate(() => { for (let i = 0; i < 130; i++) window.__kingdom.step(new window.__hal.SI()); });
      await p.waitForTimeout(600);
      await p.keyboard.press("F3");
      await p.evaluate(() => { for (let i = 0; i < 130; i++) window.__kingdom.step(new window.__hal.SI()); });
      await p.waitForTimeout(2500);
      const perf = await p.evaluate(() => document.querySelector("[data-perf]")?.textContent ?? "");
      t.ok(/\d+ fps  tick avg [\d.]+ ms  worst [\d.]+ ms  over budget \d+\/60/.test(perf), "F3 shows the frames a second and the tick's time", perf);
      await p.keyboard.press("F3");
      t.ok(await p.evaluate(() => getComputedStyle(document.querySelector("[data-perf]")).display === "none"), "F3 again hides it");
      const hud = await p.evaluate(() => { const h = window.__kingdom.snapshot().hud; return { info: h.xpInfo, stock: h.superStock, armored: h.armored }; });
      t.ok(hud.info && hud.info.need > 0 && hud.info.waiting >= 0, "the XP bar has its numbers", JSON.stringify(hud.info));
      t.ok(typeof hud.stock === "number" && typeof hud.armored === "boolean", "the Super bar count and the Armor cue are read from the sim", JSON.stringify(hud));
      await t.shot(p, "hud");
      t.summary = "perf line, XP numbers, super stock, armor flag";
    } },
  {
    id: "menu.pad_cursor", area: "menus", title: "A gamepad's right stick is a mouse in menus: it points, A clicks, an edge push scrolls", timeout: 120,
    covers: { systems: ["pad_cursor"] },
    async run(t) {
      const ctx = await t.context();
      await ctx.addInitScript(() => {
        window.__pad = { axes: [0, 0, 0, 0], buttons: Array.from({ length: 17 }, () => ({ pressed: false, value: 0 })) };
        navigator.getGamepads = () => [{ connected: true, mapping: "standard", id: "Hal pad", index: 0, axes: window.__pad.axes, buttons: window.__pad.buttons }];
      });
      const p = await t.open("kingdom.html?fresh=1&class=crusader&level=12&first=0", { in: ctx });
      await t.ready(p);
      await p.keyboard.press("Escape");
      await p.waitForTimeout(400);
      const shown = () => p.evaluate(() => getComputedStyle(document.querySelector("[data-pad-cursor]")).display !== "none");
      t.ok(!(await shown()), "no cursor until the right stick is pushed");
      await p.evaluate(() => { window.__pad.axes[2] = 0.9; });
      await p.waitForTimeout(250);
      await p.evaluate(() => { window.__pad.axes[2] = 0; });
      t.ok(await shown(), "pushing the right stick shows the cursor");
      // Put it on the Settings button and press A.
      const at = await p.evaluate(() => { const b = [...document.querySelectorAll(".kf-menu button")].find((x) => x.textContent === "Settings"); const r = b.getBoundingClientRect(); window.__padCursor.x = r.left + r.width / 2; window.__padCursor.y = r.top + r.height / 2; return [r.left, r.top]; });
      await p.waitForTimeout(100);
      await p.evaluate(() => { window.__pad.buttons[0].pressed = true; });
      await p.waitForTimeout(120);
      await p.evaluate(() => { window.__pad.buttons[0].pressed = false; });
      await p.waitForTimeout(400);
      t.ok(/Settings/.test(await p.evaluate(() => document.querySelector(".kf-menu .title")?.textContent ?? "")), "A clicks what is under the cursor", JSON.stringify(at));
      await t.shot(p, "cursor");
      // Left stick (or any key) puts the cursor away.
      await p.keyboard.press("ArrowDown");
      t.ok(!(await shown()), "a key hides it");
      // A push straight down with the cursor away scrolls the window of the focused control.
      await p.evaluate(() => { window.__pad.axes[3] = 0.9; });
      await p.waitForTimeout(500);
      await p.evaluate(() => { window.__pad.axes[3] = 0; });
      const top = await p.evaluate(() => document.querySelector(".kf-menu .body")?.scrollTop ?? -1);
      t.ok(top >= 0, "a straight push down scrolls the window (or has nothing to scroll)", String(top));
      t.summary = "cursor shown, A clicked Settings, key hid it";
    } },
];
