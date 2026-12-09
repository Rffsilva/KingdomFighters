// How a body moves (view/fighter_motion.ts, the port of character_painter.gd): the walk's arm swing, sway, counter-twist and leg cycle, a
// spinning move turning the body through the facings, and the hold of a hit (the pose kept, the one that got hit shaking). The page is
// stepped by hand (play.html?hold=1, `__step`), since a headless tab draws about 2 frames a second and would miss all of it.
export default [
  {
    id: "classes.body_motion", area: "classes", title: "A walk swings the arms and turns the body, a spin turns through the facings, a hit holds and shakes",
    covers: { pages: ["play.html"], systems: ["fighter_motion"] },
    async run(t) {
      const ctx = await t.context();
      const open = async (query) => {
        const p = await t.open("play.html?hold=1&view=300&" + query, { in: ctx });
        await p.waitForFunction(() => window.__kf?.ready && window.__step && window.__play, null, { timeout: 120000 });
        return p;
      };
      const motions = (p, ticks, press = [], move = [0, 0], who = 0) => p.evaluate(([ticks, press, move, who]) => {
        const out = [];
        for (let k = 0; k < ticks; k++) { window.__step(1, k === 0 ? press : [], move); const m = window.__play.snap().fighters[who]?.motion; if (m) out.push({ legs: m.legFrame, sway: m.sway, twist: m.twist, facing: m.facing, shake: m.shake ?? 0, l: m.poses[0][0], body: m.body[1] }); }
        return out;
      }, [ticks, press, move, who]);

      // The walk.
      const a = await open("class=barbarian_war_hammer&foes=-999");
      await motions(a, 20);
      const still = await motions(a, 10);
      const walk = await motions(a, 40, [], [1, 1]);
      const span = (rows, key) => Math.max(...rows.map((r) => r[key])) - Math.min(...rows.map((r) => r[key]));
      t.ok(new Set(walk.map((r) => r.legs)).size >= 3, "the legs go through the walk cycle", [...new Set(walk.map((r) => r.legs))].join(","));
      t.ok(span(walk, "l") > 0.1, "the arms swing while walking", span(walk, "l").toFixed(2));
      t.ok(span(walk, "twist") > 0.02, "the body counters the stride with a twist", span(walk, "twist").toFixed(3));
      t.ok(span(walk, "sway") > 0.05, "the carried weapon sways with the stride", span(walk, "sway").toFixed(2));
      t.ok(span(walk, "body") > 0.3, "the body bobs with each step", span(walk, "body").toFixed(2));
      t.ok(span(still, "l") < 0.05 && still.every((r) => r.legs === 0), "standing still, the arms rest and the legs stand");
      await a.waitForTimeout(1500);
      await motions(a, 7, [], [1, 1]);
      await t.shot(a, "walk");

      // A spin: the Monk's scythe Unique turns the body through the facings while it is active.
      const b = await open("class=monk_windreaper&foes=-999");
      await motions(b, 30);
      const spin = await motions(b, 60, ["unique"]);
      const faced = [...new Set(spin.map((r) => r.facing))];
      t.ok(faced.length >= 4, "the spin turns the body through the facings", faced.join(","));

      // The hold of a hit: the foe is put in reach, a Combo hit lands, the foe's body shakes for the hold and then stops.
      const c = await open("class=barbarian_war_hammer&foes=1&level=30");
      await motions(c, 5);
      let shook = 0, hits = 0;
      for (let round = 0; round < 6 && !shook; round++) {
        await c.evaluate(() => { const s = window.__play.sim(), me = s.fighters[0], foe = s.fighters[1]; foe.pos.x = me.pos.x + 5000; foe.pos.y = me.pos.y; me.facing = 2; });
        const rows = await motions(c, 45, ["normal"], [0, 0], 1);
        shook += rows.filter((r) => r.shake !== 0).length;
        hits = await c.evaluate(() => window.__play.renderer.fx.look.made.impacts);
      }
      t.ok(shook >= 2, "the body that got hit shakes through the hold", `${shook} ticks, ${hits} bursts`);
      const after = await motions(c, 40, [], [0, 0], 1);
      t.ok(after.slice(-10).every((r) => r.shake === 0), "and the hold ends");
      t.summary = `walk legs ${[...new Set(walk.map((r) => r.legs))].join("")}, spin facings ${faced.length}, hold ${shook} ticks`;
    },
  },
];
