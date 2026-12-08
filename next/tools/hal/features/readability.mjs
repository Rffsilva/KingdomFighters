// Fight readability (bundle B1): what the old game draws on and around fighters reaches the view: a head bar and a ring on every
// monster, rank marks on Champions and Elites, the status chip and aura on a body, a pickup on the floor after a kill.
export default [
  {
    id: "fight.readability", area: "fight", title: "A fight reads: head bars, rank marks, rings, pickups and the HUD's poise and status",
    covers: { systems: ["fight_readability", "head_bars", "rank_marks", "pickups"] },
    async run(t) {
      const p = await t.open("kingdom.html?fresh=1&class=barbarian&level=25&theme=0&floor=2&seed=12&view=520");
      await t.ready(p);
      const seen = { monsters: 0, withBar: 0, withRing: 0, rank: 0, mini: 0, pickups: 0, kinds: new Set(), cast: 0, status: 0, poise: 0, combo: 0, party: 0 };
      let shotAt = false;
      for (let round = 0; round < 80; round++) {
        const st = await p.evaluate(() => window.__hal.fight(30, "melee"));
        if (st.err) break;
        const s = await p.evaluate(() => {
          const sn = window.__kingdom.scene.snapshot();
          const mons = sn.fighters.filter((f) => f.id !== 0 && f.faction !== "ally" && f.marks && !f.flags.ko);
          return {
            n: mons.length, bars: mons.filter((f) => f.marks.bar && f.marks.hp01 >= 0 && f.marks.hp01 <= 1).length, rings: mons.filter((f) => f.marks.ring >= 1).length,
            rank: mons.filter((f) => f.marks.rankRing).length, mini: mons.filter((f) => f.marks.miniBoss).length,
            pickups: (sn.pickups ?? []).map((k) => k.kind), cast: sn.fighters.filter((f) => f.marks && f.marks.cast !== undefined).length,
            simPickups: window.__kingdom.scene.sim.pickups.length, kills: Number(window.__kingdom.scene.runner.kills), status: sn.fighters.filter((f) => f.marks?.status).length, poise: sn.hud?.poise ?? 0, combo: sn.hud?.combo?.hits ?? 0,
          };
        });
        seen.monsters = Math.max(seen.monsters, s.n); seen.withBar = Math.max(seen.withBar, s.bars); seen.withRing = Math.max(seen.withRing, s.rings);
        seen.rank = Math.max(seen.rank, s.rank); seen.mini = Math.max(seen.mini, s.mini); seen.pickups = Math.max(seen.pickups, s.pickups.length);
        s.pickups.forEach((k) => seen.kinds.add(k)); seen.cast += s.cast; seen.status += s.status; seen.simPickups = Math.max(seen.simPickups ?? 0, s.simPickups); seen.kills = s.kills; seen.poise = Math.max(seen.poise, s.poise); seen.combo = Math.max(seen.combo, s.combo);
        if (!shotAt && s.n >= 2 && s.pickups.length) { await t.shot(p, "fight"); shotAt = true; }
      }
      // A fixture when the floor dropped nothing: the sim throws a potion and a coin where the fighter stands; the view must list both.
      const fixture = seen.pickups === 0;
      if (fixture) {
        const fx = await p.evaluate(() => {
          const sc = window.__kingdom.scene, sim = sc.sim, me = sim.fighters[0], loot = sim.config.loot;
          sim._add_pickup(0, me.pos, 0, 40, loot.potion_ready_ticks, loot.potion_life_ticks);
          sim._add_pickup(2, me.pos, 5, 40, loot.coin_ready_ticks, 0);
          // Read before stepping: a fighter standing on them picks them up as soon as they are ready.
          return sc.snapshot().pickups.map((k) => k.kind);
        });
        fx.forEach((k) => seen.kinds.add(k)); seen.pickups = fx.length;
        t.note("no drop on this floor: a potion and a coin were thrown in by the sim to check the view");
      }
      if (!shotAt || fixture) await t.shot(p, "fight");
      t.ok(seen.monsters > 0 && seen.withBar === seen.monsters, `every live monster has a head bar in the view data (${seen.withBar} of ${seen.monsters})`);
      t.ok(seen.withRing > 0, "monsters have the red team ring");
      t.ok(seen.pickups > 0, `a potion or gold lies on the floor after kills (${[...seen.kinds].join(", ") || "none"})`);
      if (seen.rank === 0) t.warn("no Champion or Elite met on this floor: the rank rings were not checked");
      else t.ok(true, `rank rings on ${seen.rank} soldiers`);
      t.fact("readability", { ...seen, kinds: [...seen.kinds] });
      t.summary = `${seen.withBar} bars, ${seen.rank} ranked, ${seen.pickups} pickups, combo ${seen.combo}`;
    },
  },
];
