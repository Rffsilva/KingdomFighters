// The second and third Uniques of the signature families (2026-12-09 "Three signatures per weapon", Proposed;
// docs/design/weapon-customization.md "Signature Uniques"): the play page's `?unique=N` bakes the family's N-th Unique into the
// fighter, the way a pick at the Weapon Master does (WeaponPicks.baked). Hal presses Y for eight of them and checks the visible result.
import { open, step, sig } from "./signature_uniques.mjs";


export default [
  {
    id: "classes.signature_picks", area: "classes",
    title: "Signature picks: Arcane Lance, Arc Nova, Rapid Shot, Titan Sweep, Sunwheel, Knife Dance, Judgment Bolt, Reaper's Hook, Ground Breaker, Shadow Step, Consecrate, Javelin and Verse of Binding",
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

      // Greatmaul, second Unique (Bundle S3b): Ground Breaker winds up while Y is held, so the quake grows wide enough to reach a far enemy.
      {
        const p = await open(t, ctx, "barbarian_greatmaul", "&unique=1");
        await sig(p, "foe", 1, -190, 0); // 110 px away
        const tap = await sig(p, "peak", 1, 120);
        await sig(p, "refill");
        await step(p, 100, []);
        await sig(p, "foe", 1, -190, 0);
        const held = await sig(p, "peak", 160, 60);
        t.ok(held > 0 && held > tap * 2, "Ground Breaker: only the held swing's wide quake reaches the far enemy", `${tap} tap, ${held} held`);
        await t.shot(p, "ground_breaker");
        await p.close();
        done.push("breaker");
      }

      // Kestrel Knives, third Unique: Shadow Step swaps the Ranger and the enemy its knife hits.
      {
        const p = await open(t, ctx, "ranger_kestrel_knives", "&unique=2");
        await sig(p, "foe", 1, -100, 0);
        await step(p, 80, ["unique"]);
        const xs = await p.evaluate(() => { const s = window.__play.sim(); return [s.fighters[0].pos.x / 100, s.fighters[1].pos.x / 100]; });
        t.ok(xs[0] > -160 && xs[1] < -250, "Shadow Step: the Ranger and the enemy swapped places", JSON.stringify(xs));
        await t.shot(p, "shadow_step");
        await p.close();
        done.push("swap");
      }

      // Last Rite Sceptre, third Unique: Consecrate wards the Cleric (no ally near); the ward shows as time left on the fighter.
      {
        const p = await open(t, ctx, "cleric_last_rite_sceptre", "&unique=2");
        await step(p, 40, ["unique"]);
        const ward = await p.evaluate(() => window.__play.sim().fighters[0].sig_ward_ticks);
        t.ok(ward > 300, "Consecrate: the Cleric is warded for about 6 seconds", String(ward));
        await t.shot(p, "consecrate");
        await p.close();
        done.push("ward");
      }

      // Elderthorn Spear, third Unique: the Javelin stays where it landed; Y again leaps the Druid to it for free.
      {
        const p = await open(t, ctx, "druid_elderthorn_spear", "&unique=2");
        await sig(p, "foe", 1, -100, 0);
        await step(p, 50, ["unique"]);
        const spot = await p.evaluate(() => { const m = window.__play.sim().projectiles.find((q) => q.action.projectile.marker); return m ? m.pos.x / 100 : null; });
        t.ok(spot !== null, "Javelin: the spear stays where it landed", String(spot));
        await t.shot(p, "javelin_stuck");
        const before = await sig(p, "stamina");
        await step(p, 40, ["unique"]);
        const x = await p.evaluate(() => window.__play.sim().fighters[0].pos.x / 100);
        const after = await sig(p, "stamina");
        t.ok(spot !== null && Math.abs(x - spot) < 30 && after >= before - 1, "Javelin: Y again leaps the Druid to the spear for free", `${x} at ${spot}, Stamina ${before} then ${after}`);
        await p.close();
        done.push("leap");
      }

      // Litany Scroll, second Unique: Verse of Binding binds the target and the nearest other enemy; the damage is shared.
      {
        const p = await open(t, ctx, "scholar_litany_scroll", "&unique=1");
        await sig(p, "foe", 1, -100, 0); await sig(p, "foe", 2, -100, 90);
        await step(p, 80, ["unique"]);
        const bound = await p.evaluate(() => { const f = window.__play.sim().fighters; return [f[1].sig_bind_with, f[2].sig_bind_with]; });
        const other = await sig(p, "lost", 2);
        t.ok(bound[0] === 2 && bound[1] === 1 && other > 0, "Verse of Binding: the two enemies are bound and the second is hurt by the first's hit", JSON.stringify(bound) + " " + other);
        await t.shot(p, "verse_of_binding");
        await p.close();
        done.push("bind");
      }
      t.summary = `${done.length} picks pressed Y and showed their rule: ${done.join(", ")}`;
    },
  },
];
