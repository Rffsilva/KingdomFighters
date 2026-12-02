"""The Gladiator's Skill pool (Strength / Dexterity; Melee, Ranged and Neutral; see tools/gen_skill_pools.py).

Class identity (docs/design/class-identity.md, 2026-10-31): the showman of the
arena. Strength Skills are Melee (axes and halberds swung) and may carry
**Hyperarmor**; Dexterity Skills are Ranged (axes and javelins thrown, nets)
and may carry **Mark**. About two in five lean to each side and need only its
stat, so a Gladiator who invests in Strength is offered more heavy swings and
one who invests in Dexterity more throws and snares (the stat-weighted raffle
does it); a few balanced ones need both and may carry both uniques. Inspired
by gladiator films and fighting-game showboats: net and trident, crowd-pleasing
spins, a thumbs-down finisher. Statuses: Bleeding, Rooted, Staggered. Every
number is **Proposed**.
"""

SKILLS = [
    # --- Specials, tier I: early picks ---
    dict(id="arena_rush", name="Arena Rush", cat="special", type="melee", req=dict(str=6),
         desc="Charges shoulder first, Hyperarmored, and knocks the enemy off balance (Staggered).",
         f=(12, 10, 22), dmg=80, hs=26, poise=1, reach=26, hw=30, move=(170, 8, 12), push=(60, 10),
         status="staggered", hyper=50, motion="shoulder_charge", look="blunt", shape="crash"),
    dict(id="hatchet_toss", name="Hatchet Toss", cat="special", type="ranged", req=dict(prec=6),
         desc="Spins a hatchet at the enemy that Marks it for the crowd.",
         f=(10, 2, 18), dmg=60, hs=20, poise=0, push=(20, 6), mark=(15, 300),
         proj=dict(speed=480, lifetime=40, radius=14, spawn=28), motion="axe_throw", look="slash", shape="axe"),
    dict(id="net_throw", name="Retiarius Net", cat="special", type="ranged", req=dict(prec=12),
         desc="Casts a weighted net that tangles the enemy where they stand (Rooted).",
         f=(12, 2, 20), dmg=30, hs=22, poise=0, push=(0, 1), status="rooted",
         proj=dict(speed=360, lifetime=40, radius=26, spawn=28), motion="throw", look="pierce", shape="chain"),
    dict(id="gut_cleave", name="Gut Cleave", cat="special", type="melee", req=dict(str=12),
         desc="A rising cleave that opens a bleeding wound and lifts the enemy off their feet.",
         f=(12, 4, 22), dmg=110, hs=30, poise=0, reach=56, hw=26, push=(40, 10), status="bleeding",
         motion="axe_cleave", look="slash"),
    # --- Specials, tier II ---
    dict(id="whirling_halberd", name="Whirling Halberd", cat="special", type="melee", req=dict(str=30),
         desc="Spins the halberd around you three times, Hyperarmored, cutting everyone in reach (Bleeding).",
         f=(12, 24, 26), dmg=45, hs=24, poise=1, area=90, rehit=8, push=(30, 6), status="bleeding", hyper=40,
         motion="halberd_sweep", look="slash", shape="spin"),
    dict(id="javelin_pin", name="Javelin Pin", cat="special", type="ranged", req=dict(prec=30),
         desc="Hurls a javelin that pins the target to the ground (Rooted) and Marks it.",
         f=(16, 2, 22), dmg=110, hs=26, poise=0, push=(10, 4), status="rooted", mark=(20, 300),
         proj=dict(speed=640, lifetime=40, radius=12, spawn=28), motion="halberd_hurl", look="pierce", shape="spear"),
    dict(id="sand_kick", name="Sand Kick", cat="special", type="neutral", req=dict(prec=24),
         desc="Kicks sand in the enemy's eyes and hops back: they're Slowed and Marked.",
         f=(8, 4, 18), dmg=10, hs=20, poise=0, area=50, push=(20, 6), move=(-80, 12, 10), status="slowed",
         mark=(15, 240), motion="spin_kick", look="blunt", shape="gale"),
    # --- Specials, tier III ---
    dict(id="arena_champion", name="Champion's Gambit", cat="special", type="melee", req=dict(str=30, prec=30),
         desc="Challenges the enemy: a Hyperarmored lunge that Marks it, so the whole party hits it harder, and makes it attack only you for six seconds, then a spin that cuts everything near.",
         f=(10, 6, 0), dmg=90, hs=24, poise=1, reach=40, hw=26, move=(120, 2, 8), push=(10, 4), hyper=50,
         mark=(25, 360), taunt=360, motion="lunge", look="slash",
         next=dict(suffix="spin", name="Champion's Gambit Spin", f=(4, 16, 24), dmg=50, hs=28, area=80,
                   rehit=8, push=(50, 10), status="bleeding", motion="spin", shape="spin")),
    dict(id="caltrop_ring", name="Caltrop Ring", cat="special", type="ranged", req=dict(prec=48),
         desc="Scatters caltrops in a ring around you that stay five seconds, Slowing and Marking whoever steps on them.",
         f=(10, 2, 20), dmg=15, hs=16, poise=0, push=(0, 1), status="slowed", mark=(15, 240),
         proj=dict(speed=0, lifetime=300, radius=90, spawn=0, hits=5, interval=60), motion="knife_fan",
         look="slash", shape="thorns"),
    dict(id="colossus_overhead", name="Colossus Overhead", cat="special", type="melee", req=dict(str=52),
         desc="A huge overhead chop, Hyperarmored, that splits the floor in front of you.",
         f=(22, 4, 28), dmg=260, hs=36, poise=2, reach=70, hw=34, push=(60, 12), status="staggered",
         hyper=60, motion="axe_cleave", look="slash", shape="crash"),
    # --- Specials, tier IV ---
    dict(id="unyielding_gladiator", name="Unyielding", cat="special", type="neutral", req=dict(str=59), mana=35, stam=10,
         desc="Fights through anything: a short Hyperarmor, then harder hits and a big poise for a while.",
         f=(6, 4, 12), no_hitbox=True, hyper=50,
         self_buff=dict(id="unyielding", name="Unyielding", duration=480, poise=3, bonus=4),
         motion="roar", look="blunt"),
    # --- Special, capstone ---
    dict(id="emperors_decree", name="Emperor's Decree", cat="special", type="melee", req=dict(str=60, prec=54), mana=50, stam=20,
         desc="A Hyperarmored dash through the whole crowd that Marks every enemy it cuts and hits one under a third of its Health half as hard again.",
         f=(10, 16, 26), dmg=160, hs=32, poise=2, reach=30, hw=40, move=(300, 6, 16), through=True,
         push=(40, 8), status="bleeding", hyper=50, mark=(25, 360), execute=50, motion="lunge", look="slash"),
    # --- Supers ---
    dict(id="spinning_titan", name="Spinning Titan", cat="super", type="melee", req=dict(str=24),
         desc="A spinning advance across the arena that shreds everything it passes.",
         f=(10, 36, 26), dmg=45, hs=26, area=100, rehit=6, move=(240, 10, 36), push=(30, 6),
         status="bleeding", motion="spin", look="slash", shape="spin"),
    dict(id="rain_of_spears", name="Rain of Spears", cat="super", type="ranged", req=dict(prec=30),
         desc="Javelins rain on the nearest enemy for three seconds, pinning and Marking all under them.",
         f=(12, 2, 26), dmg=50, hs=24, push=(10, 4), status="rooted", mark=(20, 300),
         proj=dict(speed=0, lifetime=180, radius=90, spawn=260, hits=6, interval=30), motion="halberd_hurl",
         look="pierce", shape="arrow_rain"),
    dict(id="arena_quake", name="Arena Quake", cat="super", type="melee", req=dict(str=50),
         desc="Slams the halberd into the sand: a quake throws everyone around you away.",
         f=(16, 4, 28), dmg=200, hs=40, area=140, push=(120, 14), status="staggered",
         motion="slam", look="blunt", shape="quake"),
    # --- Ultimates ---
    dict(id="titan_of_the_arena", name="Titan of the Arena", cat="ultimate", type="melee", req=dict(str=50),
         desc="Becomes a titan: a long rampage of spins across the sand, then a quake.",
         f=(6, 40, 0), dmg=50, hs=34, area=110, rehit=8, move=(300, 6, 40), push=(30, 6), status="bleeding", motion="spin", look="slash", shape="spin",
         next=dict(suffix="quake", name="Titan Quake", f=(6, 4, 28), dmg=300, hs=50, area=160, push=(180, 18),
                   status="staggered", motion="slam", shape="quake")),
    dict(id="ave_imperator", name="Ave Imperator", cat="ultimate", type="melee", req=dict(str=61, prec=61),
         desc="Salutes the emperor and puts on the show of a lifetime: a Marking javelin, a dash and a final beheading cleave.",
         f=(6, 2, 20), dmg=120, hs=44, push=(0, 1), mark=(40, 600),
         proj=dict(speed=900, lifetime=20, radius=14, spawn=28), motion="halberd_hurl", look="slash", shape="spear",
         next=dict(suffix="dash", name="Ave Imperator Dash", f=(4, 14, 0), dmg=120, hs=44, reach=30, hw=40,
                   move=(260, 2, 14), through=True, push=(0, 1), motion="lunge",
                   next=dict(suffix="cleave", name="Ave Imperator Cleave", f=(8, 4, 30), dmg=500, hs=60, reach=90,
                             hw=60, push=(220, 20), status="bleeding", motion="axe_cleave", shape="crash"))),
]
