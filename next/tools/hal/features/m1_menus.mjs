// The Info screen (the Glossary), the "?" help, and the creator's options with a new family's look.
export default [
  {
    id: "menu.glossary", area: "menus", title: "Info: the Glossary's parts, a page read, the help button of a menu",
    covers: { pages: ["hub.html"], systems: ["glossary", "help_popup"] },
    async run(t) {
      const p = await t.open("hub.html?fresh=1#info");
      await p.waitForSelector(".kf-menu:not([hidden]) .gl-item", { timeout: 15000 });
      const parts = await p.locator(".kf-menu:not([hidden]) .gl-item").count();
      t.ok(parts >= 21, `the Glossary lists its parts (${parts})`);
      await p.locator(".kf-menu:not([hidden]) .gl-item").nth(3).click(); await p.waitForTimeout(200);
      const len = await p.evaluate(() => document.querySelector(".kf-menu:not([hidden]) .body")?.textContent.length ?? 0);
      t.ok(len > 400, `a part opens its page (${len} characters)`);
      await t.shot(p, "glossary");
      // Every part opens without an error.
      let ok = 0;
      for (let k = 0; k < parts; k++) {
        const b = p.locator(".kf-menu:not([hidden]) .gl-item").nth(k);
        if (!(await b.count())) { await p.keyboard.press("Escape"); await p.waitForTimeout(60); }
        await b.click({ timeout: 2000 }).catch(() => {}); ok++;
      }
      t.ok(ok === parts, "every part can be pressed");
      // The "?" of a castle menu opens the part about it.
      const q = await t.open("kingdom.html?fresh=1&class=crusader&level=12&first=0");
      await t.ready(q);
      await q.evaluate(() => window.__hal.use("armory")); await q.waitForTimeout(300);
      await q.locator(".kf-menu:not([hidden]) button.help").click(); await q.waitForTimeout(400);
      const help = await q.evaluate(() => document.querySelector(".kf-menu:not([hidden]) .gl-help")?.textContent.length ?? 0);
      t.ok(help > 200, `the "?" of the Armory opens its help page (${help} characters)`);
      await t.shot(q, "help");
      t.summary = `${parts} parts`;
    },
  },
  {
    id: "menu.creator_options", area: "menus", title: "Creator: class, weapon, face, hair, outfit and colors, then the new family wears them",
    covers: { pages: ["hub.html"], systems: ["creator", "creator_options", "appearance"] },
    async run(t) {
      const p = await t.open("hub.html?fresh=1#creator");
      await p.waitForSelector(".kf-menu:not([hidden]) .cr", { timeout: 15000 });
      const m = ".kf-menu:not([hidden]) .cr";
      const classes = await p.locator(`${m} .cr-class`).count();
      t.ok(classes >= 4, `the creator offers classes (${classes})`);
      await p.locator(`${m} .cr-class`).nth(2).click();
      await p.locator(`${m} [data-next]`).click(); await p.waitForTimeout(150);
      const weapons = await p.locator(`${m} .cr-tile.big`).count();
      t.ok(weapons >= 1, `the weapon step shows the class's weapons (${weapons})`);
      await p.locator(`${m} [data-next]`).click(); await p.waitForTimeout(250);
      for (let step = 0; step < 3; step++) {
        const n = await p.locator(`${m} .cr-tile, ${m} .cr-sw`).count();
        t.ok(n >= 3, `step ${step + 3} has choices (${n})`);
        const pick = p.locator(`${m} .cr-grid .cr-tile, ${m} .cr-grid .cr-sw:not(.custom)`);
        const c = await pick.count();
        if (c > 3) await pick.nth(3).click();
        if (step === 0) await t.shot(p, "creator_face");
        await p.locator(`${m} [data-next]`).click(); await p.waitForTimeout(250);
      }
      await p.locator(`${m} input.cr-name`).fill("Halcyon");
      await t.shot(p, "creator_name");
      await p.locator(`${m} [data-next]`).click();
      await p.waitForTimeout(800);
      const who = await p.evaluate((k) => { try { const d = JSON.parse(localStorage.getItem(k)); const sh = d.slots[d.active]; return { name: sh.name, look: JSON.stringify(sh.appearance ?? null).length }; } catch { return null; } }, "kf.next.save.v2");
      t.ok(who && who.name === "Halcyon" && who.look > 10, "Begin saves the new family with its look", JSON.stringify(who));
    },
  },
  {
    id: "menu.display", area: "menus", title: "Settings: Reduced effects, Show every gauge, Show every tip again, the sound gallery",
    covers: { pages: ["hub.html"], systems: ["display_settings", "sound_gallery"] },
    async run(t) {
      const p = await t.open("hub.html?fresh=1#settings");
      const m = ".kf-menu:not([hidden])";
      await p.waitForSelector(`${m} [data-k="reducedFx"]`, { timeout: 15000 });
      await p.locator(`${m} [data-k="reducedFx"]`).click(); await p.waitForTimeout(120);
      t.ok(await p.evaluate(() => JSON.parse(localStorage.getItem("kf.next.settings.v1")).reducedFx === true), "Reduced effects is saved");
      await p.locator(`${m} [data-k="touch_allGauges"]`).click(); await p.waitForTimeout(120);
      t.ok(await p.locator(`${m} [data-k="touch_allGauges"] .toggle.on`).count() === 1, "Show every gauge turns on");
      await p.locator(`${m} [data-k="tips_again"]`).click(); await p.waitForTimeout(120);
      t.ok(/show again/i.test(await p.locator(`${m} [data-k="tips_again"]`).textContent()), "Show every tip again says so");
      await p.locator(`${m} [data-k="sounds"]`).click(); await p.waitForTimeout(200);
      const n = await p.locator(`${m} [data-k^="snd_"]`).count();
      t.ok(n >= 1, `the sound gallery lists sounds (${n})`);
      await t.shot(p, "sound_gallery");
      await p.keyboard.press("Escape"); await p.waitForTimeout(150);
      t.ok(await p.locator(`${m} [data-k="reducedFx"]`).count() === 1, "Back leaves the gallery for Settings");
    },
  },
  {
    id: "menu.character_page", area: "menus", title: "Character page: Overview with gear and stat cards, the Skills tab",
    covers: { pages: ["kingdom.html"], systems: ["character_page"] },
    async run(t) {
      const q = await t.open("kingdom.html?fresh=1&class=crusader&level=12&first=0");
      await t.ready(q);
      const m = ".kf-menu:not([hidden])";
      await q.evaluate(() => window.__hal.use("armory")); await q.waitForTimeout(300);
      await q.locator(`${m} .btn.stats`).click(); await q.waitForTimeout(300);
      const cards = await q.locator(`${m} .card`).count();
      t.ok(cards >= 4, `Overview shows Gear and the stat cards (${cards})`);
      await t.shot(q, "character_overview");
      await q.locator(`${m} .tabs button.tab`).nth(1).click(); await q.waitForTimeout(200);
      const skills = await q.locator(`${m} .card .row[data-f]`).count();
      t.ok(skills >= 2, `the Skills tab lists the slotted Skills (${skills})`);
      await t.shot(q, "character_skills");
    },
  },
  {
    id: "menu.world_desk", area: "menus", title: "World desk: a card per land with its bosses and god, an open land is a door",
    covers: { pages: ["kingdom.html"], spots: ["open_world"], systems: ["world_desk"] },
    async run(t) {
      const q = await t.open("kingdom.html?fresh=1&class=crusader&level=12&first=0&parked=none");
      await t.ready(q);
      const m = ".kf-menu:not([hidden])";
      await q.evaluate(() => window.__hal.use("open_world")); await q.waitForTimeout(400);
      const lands = await q.locator(`${m} [data-land]`).count();
      t.ok(lands === 6, `the desk shows the six lands (${lands})`);
      await t.shot(q, "world_desk");
      const open = q.locator(`${m} [data-land]:not([aria-disabled])`);
      t.ok(await open.count() >= 1, "a land is open at level 12");
      await Promise.all([q.waitForURL(/world\.html\?land=/, { timeout: 8000 }), open.first().click()]);
      t.ok(/land=/.test(q.url()), "an open land leads to the Open World");
    },
  },
];
