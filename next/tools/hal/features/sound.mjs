// Sound and music: what the page asked of the sound (window.__audioLog, see client/audio.ts noteAudio), read as the player's ears would hear it:
// menu sounds when a menu opens, moves, presses and closes; the Master and Ambience sliders; the place's bed; the boss's own track and its fall sting.
import { menu, closeMenus } from "./shared.js";

const log = (p) => p.evaluate(() => (window.__audioLog ?? []).map((e) => `${e.kind}:${e.name}`));
const count = (l, k) => l.filter((x) => x === k).length;
const clear = (p) => p.evaluate(() => { window.__audioLog = []; });

export default [
  {
    id: "sound.menus", area: "sound", title: "Menu sounds: open, move, press, tab, back, close and the sliders",
    covers: { pages: ["hub.html"], systems: ["menu_sounds", "settings"] },
    async run(t) {
      const p = await t.open("kingdom.html?fresh=1&class=crusader&level=12&first=0");
      await t.ready(p);
      await p.keyboard.press("KeyJ"); // a first press: the browser lets sound start
      await clear(p);
      const w = await p.evaluate(() => window.__hal.use("throne"));
      await p.waitForTimeout(500);
      t.ok(w?.spot === "throne" && (await menu(p)), "the Castle opens", JSON.stringify(w));
      let l = await log(p);
      t.ok(count(l, "sfx:ui_open") === 1, "opening a window sounds ui_open once", l.join(","));
      t.ok(count(l, "sfx:ui_select") === 0, "the press that opened it adds no ui_select (one sound a press)", l.join(","));
      await clear(p);
      await p.waitForTimeout(400);
      await p.keyboard.press("ArrowDown");
      await p.waitForTimeout(150);
      await p.keyboard.press("ArrowRight");
      await p.waitForTimeout(150);
      l = await log(p);
      t.ok(count(l, "sfx:ui_move") >= 1, "a step of the focus sounds ui_move", l.join(","));
      t.ok(count(l, "sfx:ui_move") <= 2, "two steps 150 ms apart make at most two (the rate limit holds)", l.join(","));
      await clear(p);
      await p.keyboard.press("KeyE");
      await p.waitForTimeout(150);
      l = await log(p);
      t.ok(count(l, "sfx:ui_tab") >= 1, "a tab switch sounds ui_tab", l.join(","));
      await clear(p);
      await p.keyboard.press("ArrowDown");
      await p.waitForTimeout(250);
      await clear(p);
      await p.keyboard.press("Enter");
      await p.waitForTimeout(250);
      l = await log(p);
      t.ok(count(l, "sfx:ui_select") + count(l, "sfx:ui_tab") + count(l, "sfx:ui_error") === 1, "a press sounds one sound (ui_select, ui_tab on a tab, or ui_error when refused)", l.join(","));
      await clear(p);
      for (let i = 0; i < 4 && (await menu(p)); i++) { await p.keyboard.press("Escape"); await p.waitForTimeout(300); }
      l = await log(p);
      t.ok(count(l, "sfx:ui_close") === 1, "backing out of the window ends with exactly one ui_close", l.join(","));
      t.ok(count(l, "sfx:ui_back") <= 1, "never a ui_back on top of the ui_close of the same press", l.join(","));
      t.summary = "open, move, tab, press, back, close";
    },
  },
  {
    id: "sound.settings", area: "sound", title: "Settings: Master, Music, Effects and Ambience sliders, and ui_slider",
    covers: { pages: ["hub.html"], systems: ["settings"] },
    async run(t) {
      const p = await t.open("hub.html?fresh=1#settings");
      await p.waitForSelector(".kf-menu:not([hidden]) .setrow");
      await p.keyboard.press("KeyJ");
      const names = await p.locator(".kf-menu .setrow .k").allTextContents();
      for (const n of ["Master", "Music", "Effects", "Ambience"]) t.ok(names.includes(n), `Settings has the ${n} slider`, names.join(","));
      const row = p.locator(".kf-menu .setrow", { hasText: "Ambience" });
      await row.focus();
      await clear(p);
      const before = await p.evaluate(() => JSON.parse(localStorage.getItem("kf.next.settings.v1") ?? "{}").ambience ?? 0.6);
      await p.keyboard.press("ArrowRight");
      await p.waitForTimeout(200);
      const after = await p.evaluate(() => JSON.parse(localStorage.getItem("kf.next.settings.v1") ?? "{}").ambience);
      const l = await log(p);
      t.ok(after > before, `the Ambience slider moves and is saved (${before} to ${after})`);
      t.ok(count(l, "sfx:ui_slider") >= 1, "a slider step sounds ui_slider", l.join(","));
      t.summary = "four sliders, one saved step";
    },
  },
  {
    id: "sound.title", area: "sound", title: "The title page plays the title track and its buttons have menu sounds",
    covers: { pages: ["launcher.html"], systems: ["title_music"] },
    async run(t) {
      const p = await t.open("launcher.html");
      await p.waitForSelector(".btn");
      await p.keyboard.press("ArrowDown");
      await p.waitForTimeout(200);
      const l = await log(p);
      t.ok(count(l, "music:title") >= 1, "the title track is asked for", l.join(","));
      await clear(p);
      await p.keyboard.press("ArrowDown");
      await p.waitForTimeout(200);
      await p.locator(".btn", { hasText: "Characters" }).click();
      await p.waitForTimeout(300);
      const l2 = await log(p);
      t.ok(count(l2, "sfx:ui_select") >= 1, "pressing a door sounds ui_select", l2.join(","));
      t.summary = "title track and door sounds";
    },
  },
  {
    id: "sound.places", area: "sound", title: "Places: the courtyard's bed and tune, the Crypt's bed, the boss's own track and its fall sting", slow: true,
    covers: { systems: ["ambience", "boss_music", "boss_sting"] },
    async run(t) {
      const c = await t.open("kingdom.html?fresh=1&class=crusader&level=12&first=0");
      await t.ready(c);
      await c.keyboard.press("KeyJ");
      await c.waitForTimeout(600);
      let l = await log(c);
      t.ok(l.includes("music:courtyard"), "the courtyard's tune is asked for", l.join(","));
      t.ok(l.includes("ambience:courtyard"), "the courtyard's ambience bed is asked for", l.join(","));
      const p = await t.open("kingdom.html?fresh=1&class=crusader&level=30&theme=0&floor=3&seed=7");
      await t.ready(p);
      await p.keyboard.press("KeyJ");
      await p.waitForTimeout(600);
      l = await log(p);
      t.ok(l.includes("music:crypt"), "the Crypt's own tune plays on its floor", l.join(","));
      t.ok(l.includes("ambience:crypt"), "the Crypt's ambience bed plays", l.join(","));
      t.ok(!l.some((x) => x.startsWith("music:boss")), "no boss track while the boss sleeps", l.join(","));
      // A fixture: wake the boss room the way the runner does when the party walks in (walking there takes minutes).
      const boss = await p.evaluate(() => { const sc = window.__kingdom.scene, r = sc.runner, step = r.step.bind(r); let woke = false;
        r.step = () => { step(); if (!woke) { woke = true; r._wake(sc.map.boss_room); } }; // inside the runner's step, as when the party walks in
        for (let i = 0; i < 3; i++) window.__kingdom.step(new window.__hal.SI()); return String(r.boss_unit_id()); });
      t.note("fixture: the boss room woken at once; boss " + boss);
      await p.waitForTimeout(500);
      l = await log(p);
      t.ok(l.includes("music:boss_" + boss), `the boss's own track switches in (boss_${boss})`, l.join(","));
      await clear(p);
      await p.evaluate(() => { const sc = window.__kingdom.scene, r = sc.runner, step = r.step.bind(r); r.step = () => { step(); r.finished = true; }; for (let i = 0; i < 3; i++) window.__kingdom.step(new window.__hal.SI()); });
      await p.waitForTimeout(900);
      l = await log(p);
      t.ok(l.some((x) => x.startsWith("fall:fall_")), "the boss's fall plays its sting", l.join(","));
      t.ok(l.includes("sfx:gate_open"), "the exit gate sounds", l.join(","));
      t.ok(l.includes("music:crypt"), "the floor's tune is asked for again after the boss", l.join(","));
      t.summary = `boss_${boss}, fall sting, back to the Crypt's tune`;
    },
  },
];
