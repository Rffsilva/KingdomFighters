// Bundle G1 (first-hour flows and HUD bits of the old game): the Kingdom tour and the stop reveal, the in-fight tips, the run's lesson, the
// phone's portrait card and the courtyard minimap.
import { interact, menu, closeMenus } from "./shared.js";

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
];
