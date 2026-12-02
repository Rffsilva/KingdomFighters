"""The Assassin's Skill pool (Intelligence / Dexterity; Magic, Ranged and Neutral; see tools/gen_skill_pools.py).

Class identity (docs/design/class-identity.md, 2026-10-31): the shadow.
Intelligence Skills are Magic (shadow, frost and venom) and may carry
**Familiars**: the shadow cat, the serpent and the raven that hunt for you;
Dexterity Skills are Ranged (knives, wires and kunai-style throws) and may
carry the **Mark** that makes the whole party hit the target harder. About two
in five lean to each side and need only its stat (the stat-weighted raffle
skews the offers toward what you invest in); a few balanced ones need both and
may carry both. No heals and no Hyperarmor. Fast casts and invulnerable
teleports throughout. Inspired by ninja anime, shadow clones and the fighting
games' teleport-behind-you rushdown. Statuses: Slowed, Poisoned, Bleeding,
Rooted. Every number is **Proposed**.
"""

SKILLS = [
    # --- Specials, tier I: early picks ---
    dict(id="viper_knife", name="Viper Knife", cat="special", type="ranged", req=dict(prec=6),
         desc="A flick of a venom-coated knife that Poisons and Marks whoever it hits.",
         f=(8, 2, 16), dmg=40, hs=18, poise=0, push=(8, 4), status="poisoned", mark=(15, 300),
         proj=dict(speed=480, lifetime=30, radius=8, spawn=28), motion="knife_throw", look="nature", shape="knife"),
    dict(id="shadow_cat", name="Shadow Cat", cat="special", type="magic", req=dict(int=6),
         desc="A cat made of shadow slips out of your cloak and claws at the nearest enemy, fast and relentless.",
         f=(12, 2, 20), dmg=5, hs=16, poise=0, push=(8, 4), status="bleeding",
         proj=dict(motion="seek", familiar="cat", speed=400, lifetime=360, radius=12, spawn=20, seek=380,
                   hits=9, interval=26), motion="cast", look="arcane"),
    dict(id="knifepoint_rush", name="Knifepoint Rush", cat="special", type="ranged", req=dict(prec=12),
         desc="Blinks forward blade first, untouchable, slipping through the enemy and cutting as you pass.",
         f=(6, 10, 18), dmg=100, hs=24, poise=0, reach=30, hw=20, move=(140, 4, 10), through=True, inv=(0, 12),
         push=(30, 6), motion="lunge", look="pierce"),
    dict(id="black_frost", name="Black Frost", cat="special", type="magic", req=dict(int=12),
         desc="A ring of black frost bursts around you, untouchable as it starts, and Slows everyone it touches.",
         f=(8, 4, 18), dmg=10, hs=22, poise=0, area=60, push=(40, 8), status="slowed", inv=(0, 10),
         motion="burst", look="ice", shape="frost"),
    # --- Specials, tier II ---
    dict(id="serpent_coil", name="Serpent Coil", cat="special", type="magic", req=dict(int=24),
         desc="A spirit serpent glides after the nearest enemy, coils around them and holds them fast (Rooted).",
         f=(14, 2, 22), dmg=8, hs=22, poise=0, push=(0, 1), status="rooted",
         proj=dict(motion="seek", familiar="serpent", speed=260, lifetime=360, radius=14, spawn=20, seek=380,
                   hits=4, interval=60), motion="cast", look="nature"),
    dict(id="umbral_step", name="Umbral Step", cat="special", type="magic", req=dict(int=30),
         desc="Sinks into the floor and rises at your farthest Shade, or far ahead when there is none, untouchable, leaving a pool of shadow that Slows whoever steps in.",
         f=(4, 16, 16), no_hitbox=True, move=(220, 4, 14), inv=(0, 18), blink_to_shade=True, motion="dash", look="arcane",
         trail=dict(every=8, tile=dict(dmg=4, hs=14, push=(0, 1), status="slowed",
                                       proj=dict(speed=0, lifetime=180, radius=26, spawn=0, hits=3, interval=60),
                                       shape="cloud"))),
    # --- Specials, tier III ---
    dict(id="death_lotus", name="Death Lotus", cat="special", type="ranged", req=dict(prec=50),
         desc="Spins on one heel and lets knives fly in every direction: whoever they hit is Marked.",
         f=(10, 12, 22), dmg=50, hs=22, poise=1, area=110, rehit=6, push=(40, 8), mark=(15, 300),
         motion="spin", look="slash", shape="spin"),
    dict(id="nightmare_cat", name="Nightmare Cat", cat="special", type="magic", req=dict(int=48),
         desc="A great shadow panther pounces on the nearest enemy and mauls them; its bites Poison.",
         f=(14, 2, 22), dmg=10, hs=22, poise=1, push=(20, 6), status="poisoned",
         proj=dict(motion="seek", familiar="cat", speed=380, lifetime=420, radius=16, spawn=20, seek=400,
                   hits=10, interval=30), motion="cast", look="arcane"),
    # --- Specials, tier IV ---
    dict(id="assassinate", name="Assassinate", cat="special", type="ranged", req=dict(prec=61),
         desc="Appears behind the nearest enemy, untouchable, and drives the blade in: a huge hit that Marks for long.",
         f=(10, 2, 26), dmg=260, hs=36, poise=1, reach=40, hw=24, move=(160, 0, 8), through=True, inv=(0, 14),
         push=(40, 8), status="bleeding", mark=(30, 420), motion="blade_thrust", look="slash"),
    dict(id="viper_nest", name="Viper Nest", cat="special", type="magic", req=dict(int=59),
         desc="Two shadow serpents slither out after the nearest enemies, biting and Poisoning for six seconds.",
         f=(14, 2, 24), dmg=8, hs=18, poise=0, push=(10, 4), status="poisoned",
         proj=dict(motion="seek", familiar="serpent", speed=280, lifetime=360, radius=14, spawn=20, seek=420,
                   count=2, hits=8, interval=40), motion="raise_plant", look="nature"),
    dict(id="shadow_clones", name="Shades", cat="special", type="magic", req=dict(int=48, prec=36),
         desc="Splits into three Shades that circle you for five seconds, then hunt the Marked enemy first, slashing whoever they reach and Marking them. Umbral Step blinks to them.",
         f=(10, 2, 20), dmg=12, hs=20, poise=1, push=(30, 6), mark=(15, 240), inv=(0, 10),
         proj=dict(motion="seek", shade=True, seek=320, orbit=70, turn=4, count=3, speed=300, lifetime=300, radius=16,
                   spawn=0, hits=6, interval=30), motion="burst", look="arcane", shape="twin_knife"),
    # --- Special, capstone ---
    dict(id="ghost_kunai", name="Ghost Kunai", cat="special", type="ranged", req=dict(prec=30),
         desc="Throws a kunai that splits in flight and pierces everything in a line, Marking them all.",
         f=(10, 2, 18), dmg=70, hs=22, poise=0, push=(20, 6), mark=(15, 300),
         proj=dict(speed=620, lifetime=34, radius=12, spawn=28, hits=1, pierce=True), motion="knife_throw",
         look="arcane", shape="knife"),
    # --- Supers ---
    dict(id="raven_storm", name="Raven Storm", cat="super", type="magic", req=dict(int=30),
         desc="A storm of ravens bursts from your cloak: two of them hunt the nearest enemies for eight seconds.",
         f=(14, 2, 26), dmg=8, hs=20, push=(10, 4), status="bleeding",
         proj=dict(motion="seek", familiar="raven", speed=360, lifetime=480, radius=14, spawn=20, seek=420,
                   count=2, hits=12, interval=36), motion="sky_hop", look="arcane"),
    dict(id="shadow_dance", name="Shadow Dance", cat="super", type="ranged", req=dict(prec=30, int=30),
         desc="Dashes from shadow to shadow across the arena, untouchable, cutting everyone in your path and leaving dark pools.",
         f=(6, 28, 24), dmg=40, hs=26, reach=26, hw=40, rehit=8, move=(360, 4, 28), through=True, inv=(0, 30),
         push=(20, 6), mark=(15, 300), motion="dash", look="arcane",
         trail=dict(every=10, tile=dict(type="magic", dmg=5, hs=14, push=(0, 1), status="slowed", look="arcane",
                                        proj=dict(speed=0, lifetime=180, radius=28, spawn=0, hits=3, interval=60),
                                        shape="cloud"))),
    dict(id="final_contract", name="Final Contract", cat="super", type="ranged", req=dict(prec=61),
         desc="Seals the contract: a blink, one perfect cut through the enemy and a Mark the whole party feeds on.",
         f=(10, 2, 28), dmg=320, hs=44, reach=44, hw=26, move=(200, 0, 8), through=True, inv=(0, 16),
         push=(60, 10), status="bleeding", mark=(40, 480), motion="blade_thrust", look="slash"),
    # --- Ultimates ---
    dict(id="thousand_shadows", name="Thousand Shadows", cat="ultimate", type="ranged", req=dict(prec=50),
         desc="A thousand shadows of you strike at once from every side, untouchable, then you reappear and Mark everyone.",
         f=(6, 40, 0), dmg=40, hs=34, area=150, rehit=5, inv=(0, 46), push=(0, 1), status="bleeding",
         motion="barrage", look="arcane", shape="spin",
         next=dict(suffix="mark", name="Thousand Shadows Mark", f=(4, 4, 28), dmg=200, hs=44, area=150,
                   push=(140, 16), mark=(40, 480), motion="blade_thrust", shape="nova")),
    dict(id="eclipse", name="Eclipse", cat="ultimate", type="magic", req=dict(int=61, prec=61),
         desc="Swallows the sun: a vast black eclipse sits on the arena for six seconds, freezing and cutting everyone, every hit Marking them.",
         f=(10, 2, 28), dmg=14, hs=32, push=(-30, 6), status="slowed", mark=(25, 360), inv=(0, 16),
         proj=dict(speed=0, lifetime=360, radius=190, spawn=200, hits=14, interval=24), motion="sky",
         look="arcane", shape="vortex"),
]
