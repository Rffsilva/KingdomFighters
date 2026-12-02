"""The Monk's Skill pool (Dexterity / Spirit; Ranged, Holy and Neutral; see tools/gen_skill_pools.py).

Class identity (docs/design/class-identity.md, 2026-10-31): the reaper monk.
Dexterity Skills are Ranged (scythe arcs thrown as crescents of ki, the chain
sash) and may carry the **Mark** that makes the whole party hit the target
harder; Spirit Skills are Holy (prayer flames, temple bells, lightning of
heaven) and may carry **Heal**. About two in five lean to each side and need
only its stat (the stat-weighted raffle skews the offers toward what you
invest in); a few balanced ones need both and may carry both. No Hyperarmor
and no Familiars. Fast casts and i-frames on the vaults. Inspired by reaper
anime (crescent slashes of spirit energy), shaolin legends and ki blasts.
Statuses: Staggered, Rooted, Burning. Every number is **Proposed**.
"""

SKILLS = [
    # --- Specials, tier I: early picks ---
    dict(id="crane_hook", name="Crane's Hook", cat="special", type="ranged", req=dict(prec=6),
         desc="Hooks the scythe's blade behind the enemy and yanks them right up to you, Marked.",
         f=(12, 4, 20), dmg=80, hs=24, poise=1, reach=110, hw=16, push=(-60, 10), mark=(15, 300),
         motion="reap_cut", look="slash"),
    dict(id="temple_bell", name="Temple Bell", cat="special", type="holy", req=dict(spirit=6),
         desc="Strikes the air like a temple bell, untouchable as it rings: a ring of light knocks close foes away and mends you.",
         f=(12, 4, 22), dmg=16, hs=22, poise=0, area=56, push=(60, 10), inv=(0, 12), heal=6,
         motion="burst", look="holy", shape="shockwave"),
    dict(id="chain_sash", name="Chain Sash Lash", cat="special", type="ranged", req=dict(prec=12),
         desc="Whips the chain sash out at a distance; it wraps the target's legs, roots them and Marks them.",
         f=(10, 2, 18), dmg=50, hs=18, poise=0, push=(10, 4), status="rooted", mark=(10, 240),
         proj=dict(speed=600, lifetime=16, radius=8, spawn=24), motion="whip_crack", look="pierce", shape="chain"),
    dict(id="saffron_ember", name="Saffron Ember", cat="special", type="holy", req=dict(spirit=12),
         desc="Flicks a burning prayer flame across the floor that sets the target Burning.",
         f=(12, 2, 18), dmg=16, hs=20, poise=0, push=(20, 6), status="burning",
         proj=dict(speed=380, lifetime=40, radius=12, spawn=28), motion="cast", look="fire", shape="fireball"),
    # --- Specials, tier II ---
    dict(id="moon_fang", name="Moon Fang", cat="special", type="ranged", req=dict(prec=24),
         desc="Swings the scythe so fast the arc flies off as a crescent of ki, cutting through everything in a line.",
         f=(12, 2, 20), dmg=90, hs=24, poise=0, push=(30, 6), mark=(15, 300),
         proj=dict(speed=560, lifetime=30, radius=22, spawn=36, pierce=True), motion="reap_sweep",
         look="ki", shape="crescent"),
    dict(id="scythe_vault", name="Scythe Vault", cat="special", type="ranged", req=dict(prec=30),
         desc="Pole-vaults forward on the scythe, untouchable in the air, slicing through everyone in the way.",
         f=(10, 10, 20), dmg=120, hs=28, poise=1, reach=50, hw=30, move=(180, 2, 10), through=True,
         push=(40, 10), inv=(2, 12), motion="reap_leap", look="slash"),
    dict(id="incense_trail", name="Incense Trail", cat="special", type="holy", req=dict(spirit=24),
         desc="Walks a quick circle of prayer: burning incense stays on the floor behind you, your steps mend you, and every ally you pass through is mended too.",
         f=(6, 18, 18), no_hitbox=True, move=(150, 6, 18), heal=8, pass_heal=True, motion="dash", look="fire",
         trail=dict(every=6, tile=dict(dmg=5, hs=16, push=(0, 1), status="burning",
                                       proj=dict(speed=0, lifetime=240, radius=24, spawn=0, hits=4, interval=60),
                                       shape="flames"))),
    dict(id="storm_lotus", name="Storm Lotus", cat="special", type="holy", req=dict(spirit=30),
         desc="Calls a bolt of heaven's lightning down on the nearest enemy, Staggering whoever stands there.",
         f=(16, 4, 22), dmg=40, hs=26, poise=1, push=(20, 6), status="staggered",
         proj=dict(speed=0, lifetime=10, radius=36, spawn=200), motion="sky", look="lightning", shape="lightning"),
    dict(id="harvest_moon", name="Harvest Moon", cat="special", type="ranged", req=dict(prec=12, spirit=12),
         desc="A full circle of the scythe along the floor that drags foes in, Staggers them and puts the Mark of Life on them: every hit on the mark mends whoever lands it.",
         f=(14, 6, 24), dmg=90, hs=26, poise=1, area=80, push=(-30, 8), status="staggered", inv=(0, 10),
         mark=(10, 240), mark_heal=30, motion="reap_sweep", look="slash", shape="sweep"),
    # --- Specials, tier III ---
    dict(id="heavens_tether", name="Heaven's Tether", cat="special", type="holy", req=dict(spirit=48),
         desc="Throws a lance of light far ahead; it binds the target and drags them back toward you, mending you as it lands.",
         f=(16, 2, 24), dmg=26, hs=30, poise=1, push=(-90, 14), status="rooted", heal=10,
         proj=dict(speed=640, lifetime=40, radius=12, spawn=30), motion="throw", look="holy", shape="spear"),
    # --- Specials, tier IV ---
    dict(id="crescent_moon_flash", name="Crescent Moon Flash", cat="special", type="ranged", req=dict(prec=61),
         desc="Flash steps behind the enemy, untouchable, and three crescents of ki cross where they stood.",
         f=(8, 4, 26), dmg=60, hs=30, poise=1, area=90, rehit=4, move=(160, 0, 6), through=True, inv=(0, 14),
         push=(40, 8), mark=(20, 360), motion="reap_leap", look="ki", shape="crescent"),
    dict(id="thousand_prayers", name="Thousand Prayers", cat="special", type="holy", req=dict(spirit=59),
         desc="A thousand hands of light strike the area ahead, Staggering everyone in it, and the prayer mends you.",
         f=(16, 2, 26), dmg=12, hs=28, poise=2, push=(30, 6), status="staggered", heal=16,
         proj=dict(speed=0, lifetime=60, radius=110, spawn=160, hits=6, interval=10), motion="pray",
         look="holy", shape="palm"),
    # --- Special, capstone ---
    # --- Supers ---
    dict(id="moon_reaver", name="Moon Reaver", cat="super", type="ranged", req=dict(prec=24),
         desc="A giant crescent of black ki tears forward across the arena, cutting and Marking everything in its path.",
         f=(14, 2, 26), dmg=160, hs=34, push=(60, 10), mark=(20, 360),
         proj=dict(speed=500, lifetime=44, radius=40, spawn=40, hits=3, interval=8, pierce=True),
         motion="reap_sweep", look="ki", shape="crescent"),
    dict(id="temple_of_dawn", name="Temple of Dawn", cat="super", type="holy", req=dict(spirit=30),
         desc="Raises a temple of light around you for five seconds: foes inside burn, and you are mended greatly.",
         f=(14, 2, 26), dmg=8, hs=22, push=(40, 8), status="burning", heal=30,
         proj=dict(speed=0, lifetime=300, radius=130, spawn=0, hits=10, interval=30), motion="pray",
         look="holy", shape="rune_ring"),
    dict(id="heavens_thunder", name="Heaven's Thunder", cat="super", type="holy", req=dict(spirit=50),
         desc="Opens heaven's gate over the nearest enemy: lightning rains on the area for three seconds.",
         f=(16, 2, 26), dmg=16, hs=28, push=(-20, 6), status="staggered",
         proj=dict(speed=0, lifetime=180, radius=120, spawn=220, hits=9, interval=20), motion="sky",
         look="lightning", shape="sky_lightning"),
    # --- Ultimates ---
    dict(id="black_moon", name="Black Moon", cat="ultimate", type="ranged", req=dict(prec=50),
         desc="Releases everything: a black crescent moon falls on the arena, then lingers, cutting and Marking for five seconds.",
         f=(12, 2, 0), dmg=300, hs=50, area=170, push=(100, 14), mark=(40, 480), inv=(0, 20), motion="reap_sweep",
         look="ki", shape="crescent",
         next=dict(suffix="eclipse", name="Black Moon Eclipse", f=(4, 2, 28), dmg=10, hs=28, push=(-20, 6),
                   mark=(20, 300), proj=dict(speed=0, lifetime=300, radius=170, spawn=0, hits=10, interval=30),
                   motion="sky", shape="vortex")),
    dict(id="samsara", name="Samsara", cat="ultimate", type="holy", req=dict(prec=61, spirit=61),
         desc="The wheel of life and death: holy flames and crescents of ki circle you for eight seconds, Marking and burning, mending you as they cut.",
         f=(10, 2, 28), dmg=16, hs=30, push=(40, 8), status="burning", mark=(25, 360), heal=6, inv=(0, 20),
         proj=dict(motion="orbit", orbit=110, turn=4, count=8, speed=300, lifetime=480, radius=18, spawn=0,
                   hits=12, interval=30), motion="raise", look="ki", shape="crescent"),
]
