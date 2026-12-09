// The signature Uniques (2026-12-09, Proposed; docs/design/weapon-customization.md "Signature Uniques"): each weapon family's own
// Unique has one rule. Hal presses Y (the page's `?hold=1` steps the real sim on request: `__step(ticks, ["unique"])` holds Y
// for all of those ticks) in the Play page for eight families of different kinds and checks the visible result: a zone (Greatmaul's
// crack Slows), a held beam (Staff, drains Stamina), a chain (Wand), a pull (Windreaper), a heal (Penitent Lash), the back stab
// (Rimeblood Kris), verses (Litany Scroll) and a piercing shot (Galewing Recurve).
const PAGE = (preset) => `play.html?foes=3&class=${preset}&hold=1&level=1&race=troll`;

// The page's own helpers, as a script the checks share: the sim, the player, the foes, and a way to put a foe somewhere.
const HELPERS = `(() => {
  const sim = () => window.__play.sim();
  window.__sig = {
    sim,
    // Puts foe k (1-based) at (x, y) px, facing f, with no mind of its own and plenty of Health.
    foe(k, x, y, face = 4) {
      const f = sim().fighters[k]; const V = f.pos.constructor;
      f.pos = new V(x * 100, y * 100); f.facing = face; f.stats.ai = null; f.stats.move_speed = 0; f.health_milli = f.max_health() * 1000;
    },
    // The player stands at (-300, 0): moves it to (x, y) px facing east.
    me(x, y) { const f = sim().fighters[0]; const V = f.pos.constructor; f.pos = new V(x * 100, y * 100); f.facing = 0; },
    lost(k) { const f = sim().fighters[k]; return f.max_health() * 1000 - f.health_milli; },
    health(k) { return sim().fighters[k].health_milli; },
    status(k) { const f = sim().fighters[k]; return f.status_effect ? String(f.status_effect.id) : ""; },
    stamina() { return sim().fighters[0].stamina_milli / 1000; },
    zones(id) { return sim().projectiles.filter((p) => String(p.action.id) === id).length; },
    gap(k) { const a = sim().fighters[0].pos, b = sim().fighters[k].pos; return Math.round(Math.hypot(a.x - b.x, a.y - b.y) / 100); },
    refill() { const f = sim().fighters[0]; f.stamina_milli = f.max_stamina() * 1000; },
    away() { for (const k of [1, 2, 3]) window.__sig.foe(k, 2000 + k * 200, 900); },
  };
})()`;

async function open(t, ctx, preset) {
  const p = await t.open(PAGE(preset), { in: ctx });
  await p.waitForFunction(() => !!window.__play && !!window.__step, null, { timeout: 120000 });
  await p.evaluate(HELPERS);
  await p.evaluate(() => window.__sig.away());
  return p;
}
const step = (p, ticks, press = []) => p.evaluate(([n, b]) => window.__step(n, b), [ticks, press]);
const sig = (p, fn, ...args) => p.evaluate(([f, a]) => window.__sig[f](...a), [fn, args]);

export default [
  {
    id: "classes.signature_uniques", area: "classes", title: "Signature Uniques: a zone, a held beam, a chain, a pull, a heal, the back stab, verses and a piercing shot",
    covers: { pages: ["play.html"], systems: ["signature_uniques"] },
    async run(t) {
      const ctx = await t.context();
      const done = [];

      // A zone: Greatmaul's Colossus Crush cracks the ground and Slows whoever of the enemy stands on it.
      {
        const p = await open(t, ctx, "barbarian_greatmaul");
        await sig(p, "foe", 1, -230, 0);
        await step(p, 90, ["unique"]);
        const zone = await sig(p, "zones", "greatmaul_crack");
        const slow = await sig(p, "status", 1);
        t.ok(zone === 1, "Greatmaul: the hit leaves a crack on the ground", String(zone));
        t.ok(slow === "slowed", "Greatmaul: the enemy on the crack is Slowed", slow);
        await t.shot(p, "greatmaul_crack");
        await p.close();
        done.push("zone");
      }

      // A held beam: Staff's Arcane Surge pulses while Y is held and drains Stamina; a tap is one pulse.
      {
        const p = await open(t, ctx, "wizard_staff");
        await sig(p, "foe", 1, -180, 0);
        const before = await sig(p, "stamina");
        await step(p, 100, ["unique"]);
        const held = await sig(p, "lost", 1);
        const spent = before - (await sig(p, "stamina"));
        await t.shot(p, "staff_beam");
        await step(p, 1, []);
        await step(p, 120, []);
        await sig(p, "refill");
        await sig(p, "foe", 1, -180, 0);
        await step(p, 100, []); // (rests)
        await step(p, 1, ["unique"]);
        await step(p, 100, []);
        const tapped = await sig(p, "lost", 1);
        t.ok(held > tapped * 2.5, "Staff: holding Y pulses again and again, a tap is one pulse", `${held} held, ${tapped} tapped`);
        t.ok(spent > 15, "Staff: and the beam takes Stamina", String(spent));
        await p.close();
        done.push("held");
      }

      // A chain: Wand's Spark Burst jumps from one enemy to the next.
      {
        const p = await open(t, ctx, "wizard_wand");
        await sig(p, "foe", 1, -200, 0);
        await sig(p, "foe", 2, -140, 50);
        await sig(p, "foe", 3, -140, -50);
        await step(p, 70, ["unique"]);
        const hit = [await sig(p, "lost", 1), await sig(p, "lost", 2), await sig(p, "lost", 3)].filter((n) => n > 0).length;
        t.ok(hit === 3, "Wand: one spark hits all three enemies", String(hit));
        await t.shot(p, "wand_chain");
        await p.close();
        done.push("chain");
      }

      // A pull: Windreaper's Reaping Gale pulls every enemy in a wide ring in to the Monk.
      {
        const p = await open(t, ctx, "monk_windreaper");
        await sig(p, "foe", 1, -170, 0);
        await sig(p, "foe", 2, -300, 130);
        await sig(p, "foe", 3, -300, -130);
        const before = [await sig(p, "gap", 1), await sig(p, "gap", 2), await sig(p, "gap", 3)];
        await step(p, 80, ["unique"]);
        const after = [await sig(p, "gap", 1), await sig(p, "gap", 2), await sig(p, "gap", 3)];
        t.ok(after.every((g, k) => g < before[k] - 15), "Windreaper: every enemy in the ring is pulled in", JSON.stringify([before, after]));
        await t.shot(p, "windreaper_pull");
        await p.close();
        done.push("pull");
      }

      // A heal: Penitent Lash's Scourge heals the user by half of what it deals.
      {
        const p = await open(t, ctx, "cleric_penitent_lash");
        await sig(p, "foe", 1, -250, 0);
        await p.evaluate(() => { const f = window.__play.sim().fighters[0]; f.health_milli = Math.floor(f.max_health() * 500); });
        const hurt = await sig(p, "health", 0);
        await step(p, 70, ["unique"]);
        const healed = (await p.evaluate(() => window.__play.sim().fighters[0].health_milli)) - hurt;
        const dealt = await sig(p, "lost", 1);
        t.ok(dealt > 0 && healed > 0 && Math.abs(healed - dealt / 2) <= dealt / 5, "Penitent Lash: half the damage comes back as Health", `${dealt} dealt, ${healed} healed`);
        await t.shot(p, "penitent_scourge");
        await p.close();
        done.push("heal");
      }

      // The back stab: Rimeblood Kris deals double to an enemy that faces away.
      {
        const p = await open(t, ctx, "assassin_rimeblood_kris");
        await sig(p, "foe", 1, -250, 0, 4); // faces the user
        await step(p, 40, ["unique"]);
        const front = await sig(p, "lost", 1);
        await step(p, 60, []);
        await sig(p, "refill");
        await sig(p, "me", -300, 0);
        await sig(p, "foe", 1, -250, 0, 0); // turned away
        await step(p, 40, ["unique"]);
        const back = await sig(p, "lost", 1);
        t.ok(front > 0 && back > front * 1.8 && back < front * 2.2, "Rimeblood Kris: a hit on a turned back deals double", `${front} then ${back}`);
        await t.shot(p, "kris_back");
        await p.close();
        done.push("back stab");
      }

      // Verses: Litany Scroll's Recitation is stronger the longer Y is held.
      {
        const p = await open(t, ctx, "scholar_litany_scroll");
        await sig(p, "foe", 1, -200, 0);
        await step(p, 1, ["unique"]);
        await step(p, 200, []);
        const tap = await sig(p, "lost", 1);
        await sig(p, "refill");
        await sig(p, "foe", 1, -200, 0);
        await step(p, 160, ["unique"]);
        await step(p, 1, []);
        await step(p, 200, []);
        const full = await sig(p, "lost", 1);
        t.ok(tap > 0 && full > tap * 1.5, "Litany Scroll: three verses make a much stronger ray than a tap", `${tap} then ${full}`);
        await t.shot(p, "litany_verses");
        await p.close();
        done.push("verses");
      }

      // A piercing shot: Galewing Recurve's arrow flies through every enemy in its line.
      {
        const p = await open(t, ctx, "ranger_galewing_recurve");
        await sig(p, "foe", 1, -150, 0);
        await sig(p, "foe", 2, 0, 0);
        await sig(p, "foe", 3, 150, 0);
        await step(p, 80, ["unique"]);
        const hit = [await sig(p, "lost", 1), await sig(p, "lost", 2), await sig(p, "lost", 3)].filter((n) => n > 0).length;
        t.ok(hit === 3, "Galewing Recurve: one arrow hits all three enemies in its line", String(hit));
        await t.shot(p, "galewing_pierce");
        await p.close();
        done.push("pierce");
      }
      t.summary = `eight families pressed Y and showed their rule: ${done.join(", ")}`;
    },
  },
];
