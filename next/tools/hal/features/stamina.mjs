// Stamina (2026-12-09): a dodge and a Unique take it from the green bar, time fills it back, and a move that the bar cannot pay does not start
// (sim/combat_sim.gd `stamina_cost_milli`, client/hud.ts the bar under Mana).
export default [
  {
    id: "classes.stamina", area: "classes", title: "Stamina: a dodge and a Unique lower the bar, it refills, an empty bar refuses the Unique",
    covers: { pages: ["play.html"], systems: ["stamina"] },
    async run(t) {
      const ctx = await t.context();
      const p = await t.open("play.html?foes=0&class=assassin_rimeblood_kris", { in: ctx });
      await p.waitForFunction(() => !!window.__play, null, { timeout: 120000 });
      const stamina = () => p.evaluate(() => { const f = window.__play.sim().fighters[0]; return { now: f.stamina_milli / 1000, max: f.max_stamina(), action: f.action ? String(f.action.id) : "" }; });
      const press = async (key) => { await p.keyboard.down(key); await p.waitForTimeout(150); await p.keyboard.up(key); };
      const start = await stamina();
      t.ok(start.now === start.max && start.max >= 100, "the bar starts full", JSON.stringify(start));
      await press("Space");
      const afterDodge = await stamina();
      t.ok(afterDodge.now < start.now - 20, "a dodge lowers the bar", JSON.stringify(afterDodge));
      await t.shot(p, "after_dodge");
      await p.waitForTimeout(350);
      const preUnique = await stamina();
      await press("k");
      const afterUnique = await stamina();
      t.ok(afterUnique.now < preUnique.now - 25, "a Unique lowers it again", JSON.stringify([preUnique, afterUnique]));
      await p.waitForTimeout(9000);
      const refilled = await stamina();
      t.ok(refilled.now === refilled.max, "time refills it (about 8 s from empty)", JSON.stringify(refilled));
      // An empty bar: the Unique is refused.
      await p.evaluate(() => { window.__play.sim().fighters[0].stamina_milli = 0; });
      await press("k");
      const empty = await stamina();
      t.ok(empty.action === "" || !/unique/.test(empty.action), "the Unique is refused with an empty bar", JSON.stringify(empty));
      await t.shot(p, "empty");
      t.summary = "a dodge and a Unique lowered the bar, it filled back in time, the Unique was refused at zero";
    },
  },
];
