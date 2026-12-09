// The second and third Uniques of the signature families (2026-12-09 "Three signatures per weapon", Proposed;
// docs/design/weapon-customization.md "Signature Uniques"): the play page's `?unique=N` bakes the family's N-th Unique into the
// fighter, the way a pick at the Weapon Master does (WeaponPicks.baked). Hal presses Y for eight of them and checks the visible result.
import { open, step, sig } from "./signature_uniques.mjs";


export default [
  {
    id: "classes.signature_picks", area: "classes",
    title: "Signature picks: Arcane Lance, Arc Nova, Rapid Shot, Titan Sweep, Sunwheel, Knife Dance, Judgment Bolt and Reaper's Hook",
    covers: { pages: ["play.html"], systems: ["signature_uniques", "weapon_moves"] },
    async run(t) {
      const ctx = await t.context();
      const done = [];

      // Staff, second Unique: Arcane Lance hits harder the farther the target stands.
      {
        const p = await open(t, ctx, "wizard_staff", "&unique=1");
        await sig(p, "foe", 1, -250, 0); // 50 px away
        await step(p, 90, ["unique"]);
        const near = await sig(p, "lost", 1);
        await sig(p, "refill");
        await step(p, 80, []);
        await sig(p, "foe", 1, -40, 0); // 260 px away
        await step(p, 90, ["unique"]);
        const far = await sig(p, "lost", 1);
        t.ok(near > 0 && far > near * 1.8, "Arcane Lance: the far target takes much more than the near one", `${near} near, ${far} far`);
        await t.shot(p, "arcane_lance");
        await p.close();
        done.push("lance");
      }

      // Wand, second Unique: Arc Nova knocks every enemy around the Wizard back.
      {
        const p = await open(t, ctx, "wizard_wand", "&unique=1");
        await sig(p, "foe", 1, -240, 0);
        await sig(p, "foe", 2, -360, 0);
        await sig(p, "foe", 3, -300, 70);
        const before = [await sig(p, "gap", 1), await sig(p, "gap", 2), await sig(p, "gap", 3)];
        await step(p, 80, ["unique"]);
        const after = [await sig(p, "gap", 1), await sig(p, "gap", 2), await sig(p, "gap", 3)];
        t.ok(after.every((g, k) => g > before[k] + 25), "Arc Nova: every enemy in the ring is knocked back", JSON.stringify([before, after]));
        await t.shot(p, "arc_nova");
        await p.close();
        done.push("nova");
      }

      // Galewing Recurve, second Unique: Rapid Shot looses one arrow at each of the three nearest enemies.
      {
        const p = await open(t, ctx, "ranger_galewing_recurve", "&unique=1");
        await sig(p, "foe", 1, -140, -60);
        await sig(p, "foe", 2, -120, 0);
        await sig(p, "foe", 3, -140, 60);
        await step(p, 70, ["unique"]);
        const hit = [await sig(p, "lost", 1), await sig(p, "lost", 2), await sig(p, "lost", 3)].filter((n) => n > 0).length;
        t.ok(hit === 3, "Rapid Shot: an arrow reaches each of the three enemies", String(hit));
        await t.shot(p, "rapid_shot");
        await p.close();
        done.push("rapid");
      }

      // Greatmaul, third Unique: Titan Sweep hurts more for every other enemy in the circle.
      {
        const p = await open(t, ctx, "barbarian_greatmaul", "&unique=2");
        await sig(p, "foe", 1, -240, 0);
        await step(p, 90, ["unique"]);
        const alone = await sig(p, "lost", 1);
        await sig(p, "refill");
        await step(p, 90, []);
        await sig(p, "foe", 1, -240, 0); await sig(p, "foe", 2, -360, 0); await sig(p, "foe", 3, -300, 60);
        await step(p, 90, ["unique"]);
        const crowd = await sig(p, "lost", 1);
        t.ok(alone > 0 && crowd > alone * 1.2, "Titan Sweep: the same enemy takes more in a crowd", `${alone} alone, ${crowd} in a crowd`);
        await t.shot(p, "titan_sweep");
        await p.close();
        done.push("sweep");
      }

      // Dawnbreaker, second Unique: Sunwheel heals the Crusader for each enemy it hits.
      {
        const p = await open(t, ctx, "crusader_dawnbreaker", "&unique=1");
        await sig(p, "foe", 1, -240, 0); await sig(p, "foe", 2, -360, 0); await sig(p, "foe", 3, -300, 60);
        await p.evaluate(() => { const f = window.__play.sim().fighters[0]; f.health_milli = Math.floor(f.max_health() * 500); });
        const hurt = await sig(p, "health", 0);
        await step(p, 100, ["unique"]);
        const healed = (await sig(p, "health", 0)) - hurt;
        t.ok(healed > 0, "Sunwheel: the spin heals the Crusader", String(healed));
        await t.shot(p, "sunwheel");
        await p.close();
        done.push("sunwheel");
      }

      // Kestrel Knives, second Unique: Knife Dance gives Stamina back for each knife that hits.
      {
        const p = await open(t, ctx, "ranger_kestrel_knives", "&unique=1");
        await sig(p, "foe", 1, -240, 0); await sig(p, "foe", 2, -360, 0); await sig(p, "foe", 3, -300, 60);
        const before = await sig(p, "stamina");
        await step(p, 40, ["unique"]);
        const spent = before - (await sig(p, "stamina"));
        t.ok(spent < 28, "Knife Dance: three knives give Stamina back (the cost is 35)", String(spent));
        await t.shot(p, "knife_dance");
        await p.close();
        done.push("dance");
      }

      // Last Rite Sceptre, second Unique: Judgment Bolt is much harder on a nearly dead target.
      {
        const p = await open(t, ctx, "cleric_last_rite_sceptre", "&unique=1");
        await sig(p, "foe", 1, -150, 0);
        await step(p, 80, ["unique"]);
        const full = await sig(p, "lost", 1);
        await sig(p, "refill");
        await step(p, 80, []);
        await sig(p, "foe", 1, -150, 0);
        await p.evaluate(() => { const f = window.__play.sim().fighters[1]; f.health_milli = Math.floor(f.max_health() * 100); });
        const h0 = await sig(p, "health", 1);
        await step(p, 80, ["unique"]);
        const low = h0 - (await sig(p, "health", 1));
        t.ok(full > 0 && low > full * 1.6, "Judgment Bolt: it hits a nearly dead target nearly twice as hard", `${full} at full Health, ${low} near 0`);
        await t.shot(p, "judgment_bolt");
        await p.close();
        done.push("judgment");
      }

      // Windreaper, third Unique: an enemy Reaper's Hook hit that dies soon drops a Health orb.
      {
        const p = await open(t, ctx, "monk_windreaper", "&unique=2");
        await sig(p, "foe", 1, -200, 0);
        await step(p, 60, ["unique"]);
        const orbs = await p.evaluate(() => window.__play.sim().pickups.length);
        await p.evaluate(() => window.__play.sim().hazard_hit(1, 99999));
        const after = await p.evaluate(() => window.__play.sim().pickups.length);
        t.ok(after === orbs + 1, "Reaper's Hook: the marked enemy drops a Health orb when it dies", `${orbs} then ${after}`);
        await t.shot(p, "reapers_hook");
        await p.close();
        done.push("hook");
      }
      t.summary = `eight picks pressed Y and showed their rule: ${done.join(", ")}`;
    },
  },
];
