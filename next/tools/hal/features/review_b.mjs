// UI review batch 2, helper B: the quest log, the Gatekeeper, the creator's face tiles and preview, the Timeline Manager, the world desk.
const open = (p, spot) => p.evaluate((s) => window.__hal.use(s), spot).then(() => p.waitForTimeout(450));
const M = ".kf-menu:not([hidden])";
export default [
  {
    id: "menu.review_b_quests", area: "menus", title: "Quest log: emblem per row, reward chips with icons, a progress bar, no leading marks",
    covers: { systems: ["quest_log_pictures"] },
    async run(t) {
      const p = await t.open("kingdom.html?fresh=1&class=barbarian&level=12&first=0");
      await t.ready(p);
      await p.keyboard.press("Escape");
      await p.waitForSelector(M, { timeout: 12000 });
      await p.locator(`${M} .body button`, { hasText: /^Quests$/ }).first().click();
      await p.waitForTimeout(300);
      const rows = await p.evaluate(() => [...document.querySelectorAll('.kf-menu:not([hidden]) .qrow')].map((r) => ({ img: !!r.querySelector("img.ic"), text: r.textContent.trim() })));
      t.ok(rows.length > 5, `the log lists its quests (${rows.length})`);
      t.ok(rows.every((r) => r.img), "every row carries a quest emblem");
      t.ok(rows.every((r) => !/^[►…·•]/.test(r.text)), "no leading marks on a row");
      const chips = await p.evaluate(() => [...document.querySelectorAll('.kf-menu:not([hidden]) .qrew .rc img.ic')].map((i) => i.getAttribute("src")));
      t.ok(chips.some((s) => /gold_coin/.test(s)), "the reward shows the coin icon");
      const bars = await p.evaluate(() => document.querySelectorAll(".kf-menu:not([hidden]) .qbar").length);
      t.ok(bars > 0, `a quest with a count shows its progress bar (${bars})`);
      // The Kingdom tab pays Renown and shows its mark; the quests stay reachable by key.
      const tab = p.locator(`${M} [data-k^="tab"]`, { hasText: /Kingdom/ }).first();
      await tab.click(); await p.waitForTimeout(250);
      const ren = await p.evaluate(() => document.querySelectorAll('.kf-menu:not([hidden]) .qrew .rc img[src*="menu/kingdom"]').length);
      t.ok(ren > 0, "a Renown reward wears the Kingdom mark");
      await t.shot(p, "quests");
      t.summary = `${rows.length} rows`;
    },
  },
  {
    id: "menu.review_b_gatekeeper", area: "menus", title: "Gatekeeper: a row per dungeon with its emblem and levels, floors, rank pictures below, locked rows dim",
    covers: { systems: ["gatekeeper_rows"] },
    async run(t) {
      const p = await t.open("kingdom.html?fresh=1&class=crusader&level=12&first=0");
      await t.ready(p);
      await open(p, "gatekeeper");
      const info = await p.evaluate(() => ({ rows: document.querySelectorAll(".kf-menu:not([hidden]) .gk-row").length, em: document.querySelectorAll(".kf-menu:not([hidden]) .gk-row img.em").length, lv: [...document.querySelectorAll(".kf-menu:not([hidden]) .gk-name")].map((e) => e.textContent), locked: document.querySelectorAll(".kf-menu:not([hidden]) .gk-row.locked").length, floors: document.querySelectorAll(".kf-menu:not([hidden]) [data-floor]").length, ranks: document.querySelectorAll(".kf-menu:not([hidden]) .gk-below img[src*=rank_]").length, sentences: [...document.querySelectorAll(".kf-menu:not([hidden]) .gk-row .small.muted")].filter((e) => /Opens when/.test(e.textContent)).length }));
      t.ok(info.rows >= 6, `one row per dungeon (${info.rows})`);
      t.ok(info.em === info.rows, "each row has its emblem");
      t.ok(info.lv.every((s) => /Lv \d+-\d+/.test(s)), "each row shows its level range", info.lv.join(" | "));
      t.ok(info.floors >= 18, `three floors a dungeon (${info.floors})`);
      t.ok(info.ranks > 0, `the floor in focus shows rank pictures (${info.ranks})`);
      t.ok(info.locked > 0 && info.sentences === 0, `locked dungeons dim, with no sentence per row (${info.locked} locked)`);
      await t.shot(p, "descent");
      t.summary = `${info.rows} dungeons`;
    },
  },
  {
    id: "menu.review_b_creator", area: "menus", title: "Creator: each face, marking and hair tile draws its own option; the preview holds the class weapon and shield",
    covers: { systems: ["creator_tiles", "creator_preview"] },
    async run(t) {
      const p = await t.open("hub.html?fresh=1#creator");
      await p.waitForSelector(`${M} .cr`, { timeout: 15000 });
      await p.click('[data-c="barbarian"]'); await p.waitForTimeout(300);
      await p.locator(`${M} .cr .tab`).nth(2).click(); await p.waitForTimeout(2500);
      const sums = () => p.$$eval(`${M} .cr-row:nth-of-type(1) canvas.cr-head`, (cs) => cs.map((c) => { const d = c.getContext("2d").getImageData(0, 0, c.width, c.height).data; let h = 0, n = 0; for (let i = 3; i < d.length; i += 4) if (d[i] > 0) { n++; h = (h * 31 + d[i - 3] + d[i - 2] * 3 + d[i - 1] * 7) | 0; } return `${n}:${h}`; }));
      const face = await sums();
      t.ok(face.length >= 8 && new Set(face).size >= face.length - 1, `the face tiles are all different (${new Set(face).size} of ${face.length})`);
      const all = await p.$$eval(`${M} canvas.cr-head`, (cs) => cs.filter((c) => { const d = c.getContext("2d").getImageData(0, 0, c.width, c.height).data; for (let i = 3; i < d.length; i += 4) if (d[i] > 0) return false; return true; }).length);
      t.ok(all === 0, `no tile is empty (${all})`);
      // The marking tiles differ from one another too (None is the plain face).
      const mk = await p.$$eval(`${M} .cr-row:nth-of-type(4) canvas.cr-head`, (cs) => cs.map((c) => { const d = c.getContext("2d").getImageData(0, 0, c.width, c.height).data; let h = 0; for (let i = 0; i < d.length; i += 4) h = (h * 31 + d[i + 3] + d[i]) | 0; return h; }));
      t.ok(mk.length >= 4 && new Set(mk).size === mk.length, `the marking tiles are all different (${new Set(mk).size} of ${mk.length})`);
      const hair = await (async () => { await p.locator(`${M} .cr .tab`).nth(3).click(); await p.waitForTimeout(2000); return sums(); })();
      t.ok(new Set(hair).size >= hair.length - 1, `the hair tiles are all different (${new Set(hair).size} of ${hair.length})`);
      // The preview: larger, and the barbarian's hammer and shield are drawn on it (pixels outside the body's width).
      const box = await p.locator(`${M} canvas.cr-doll`).boundingBox();
      t.ok(box && box.width >= 380, `the preview is larger (${box && Math.round(box.width)} px wide)`);
      const wide = await p.$eval(`${M} canvas.cr-doll`, (c) => { const g = c.getContext("2d"), d = g.getImageData(0, 0, c.width, c.height).data; let lo = c.width, hi = 0; for (let y = 0; y < c.height; y++) for (let x = 0; x < c.width; x++) if (d[(y * c.width + x) * 4 + 3] > 0) { lo = Math.min(lo, x); hi = Math.max(hi, x); } return hi - lo; });
      t.ok(wide > 250, `the figure holds its weapon and shield (${wide} px wide)`);
      await t.shot(p, "creator");
      t.summary = "tiles differ, preview armed";
    },
  },
  {
    id: "menu.review_b_timeline", area: "menus", title: "Timeline Manager: a detail card with the focused boss's portrait, land, name and state",
    covers: { systems: ["timeline_detail"] },
    async run(t) {
      const p = await t.open("kingdom.html?fresh=1&class=crusader&level=12&first=0");
      await t.ready(p);
      await open(p, "timeline");
      t.ok(await p.locator(`${M} .tl-detail`).count() === 1, "the page has a detail card");
      await p.locator(`${M} [data-yard]`).nth(1).focus(); await p.waitForTimeout(150);
      const d = await p.evaluate(() => { const e = document.querySelector(".kf-menu:not([hidden]) .tl-detail"); return { img: !!e.querySelector("img.pt"), name: e.querySelector(".nm")?.textContent, chip: e.querySelector(".state-chip")?.textContent, text: e.textContent }; });
      t.ok(d.img && !!d.name && /Standing|Fallen/.test(d.chip ?? ""), "portrait, name and state chip", JSON.stringify(d));
      await t.shot(p, "timeline");
      t.summary = d.name;
    },
  },
  {
    id: "menu.review_b_world_desk", area: "menus", title: "World desk: four boss portraits per land with a brazier, the god as one line",
    covers: { systems: ["world_desk_portraits"] },
    async run(t) {
      const p = await t.open("kingdom.html?fresh=1&class=crusader&level=12&first=0");
      await t.ready(p);
      await open(p, "open_world");
      const d = await p.evaluate(() => ({ lands: document.querySelectorAll(".kf-menu:not([hidden]) [data-land]").length, per: [...document.querySelectorAll(".kf-menu:not([hidden]) [data-land]")].map((c) => c.querySelectorAll(".wd-boss").length), chips: document.querySelectorAll(".kf-menu:not([hidden]) [data-land] .chip").length, braz: document.querySelectorAll(".kf-menu:not([hidden]) .wd-boss img.br").length }));
      t.ok(d.lands >= 6, `the lands (${d.lands})`);
      t.ok(d.per.every((n) => n === 4), `four boss portraits a land (${d.per.join(",")})`);
      t.ok(d.chips === 0 && d.braz === d.lands * 4, "no name chips; a brazier mark on each portrait");
      await t.shot(p, "desk");
      t.summary = `${d.lands} lands`;
    },
  },
];
