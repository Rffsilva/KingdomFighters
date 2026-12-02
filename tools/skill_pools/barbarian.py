"""The Barbarian's Skill pool (Strength; Melee and Neutral; see tools/gen_skill_pools.py).

Class identity (docs/design/class-identity.md, 2026-10-31): Impact.
Main: Damage and Hitstun. Secondary: Displacement and Poise. Flaw: short Range,
slow Cast, almost no Duration or Utility. Unique: **Hyperarmor** (only
Strength Skills go through hits, taking less damage), on about a third of the
pool. Inspired by grapplers and juggernauts: wrestling throws, ground-splitting
slams, unstoppable charges. Statuses: Staggered and Bleeding. Every number is
**Proposed**.
"""

SKILLS = [
    # --- Specials, tier I (Str 6 to 12): early picks ---
    dict(id="skull_cracker", name="Skull Cracker", cat="special", type="melee", req=dict(str=6),
         desc="Grabs the enemy's head and brings it down on your knee: a short, brutal hit that leaves them Staggered.",
         f=(10, 4, 20), dmg=110, hs=30, poise=0, reach=36, hw=24, push=(20, 6), status="staggered",
         motion="hammer_swing", look="blunt", shape="crash"),
    dict(id="bull_rush", name="Bull Rush", cat="special", type="melee", req=dict(str=12),
         desc="Lowers your head and charges, Hyperarmored, flattening whatever stands in the way.",
         f=(14, 12, 24), dmg=90, hs=26, poise=1, reach=26, hw=30, move=(190, 10, 14), push=(70, 12),
         hyper=50, motion="shoulder_charge", look="blunt", shape="crash"),
    dict(id="stone_fling", name="Stone Fling", cat="special", type="neutral", req=dict(str=6),
         desc="Kicks up a chunk of the floor and punts it at the enemy: a heavy rock that knocks them back.",
         f=(14, 2, 20), dmg=14, hs=24, poise=0, push=(50, 10),
         proj=dict(speed=420, lifetime=36, radius=14, spawn=30), motion="throw", look="blunt", shape="boulder"),
    dict(id="gut_hook", name="Gut Hook", cat="special", type="melee", req=dict(str=12),
         desc="Hooks the weapon into the enemy and drags them in close, bleeding, for the next blow.",
         f=(12, 4, 20), dmg=80, hs=30, poise=0, reach=60, hw=20, push=(-60, 10), status="bleeding",
         motion="chop", look="slash"),
    # --- Specials, tier II (Str 24 to 30) ---
    dict(id="earthrender", name="Earthrender", cat="special", type="melee", req=dict(str=30),
         desc="Drives the weapon into the ground and rips a crack along the floor that staggers what it crosses.",
         f=(20, 2, 24), dmg=120, hs=32, poise=1, push=(40, 8), status="staggered",
         proj=dict(speed=320, lifetime=50, radius=20, spawn=30), motion="slam", look="blunt", shape="fissure"),
    dict(id="reaver_spin", name="Reaver Spin", cat="special", type="melee", req=dict(str=24),
         desc="Whirls the weapon around you three times, Hyperarmored, cutting every foe in reach open (Bleeding).",
         f=(12, 24, 26), dmg=45, hs=24, poise=1, area=80, rehit=8, push=(20, 6), status="bleeding", hyper=40,
         motion="spin", look="slash", shape="spin"),
    dict(id="mountain_shove", name="Mountain Shove", cat="special", type="melee", req=dict(str=24),
         desc="A two-handed shove that launches the enemy across the floor into a wall.",
         f=(12, 4, 22), dmg=70, hs=26, poise=1, reach=46, hw=32, push=(140, 14),
         motion="palm_strike", look="blunt", shape="crash"),
    dict(id="war_stomp", name="War Stomp", cat="special", type="neutral", req=dict(str=30),
         desc="Stamps the ground so hard everyone around you is thrown off their feet (Staggered).",
         f=(16, 4, 24), dmg=14, hs=30, poise=1, area=90, push=(40, 8), status="staggered",
         motion="slam_side", look="blunt", shape="quake"),
    # --- Specials, tier III (Str 48 to 60) ---
    dict(id="titan_drop", name="Titan Drop", cat="special", type="melee", req=dict(str=54),
         desc="Leaps sky-high and crashes down far ahead, Hyperarmored all the way, a crater that staggers everything under it.",
         f=(24, 5, 28), dmg=230, hs=36, poise=2, area=90, move=(240, 2, 22), push=(60, 12),
         status="staggered", hyper=50, motion="slam", look="blunt", shape="shockwave"),
    dict(id="juggernaut", name="Juggernaut", cat="special", type="neutral", req=dict(str=54), mana=35, stam=10,
         desc="Becomes unstoppable: for a while you take hits without flinching and hit harder.",
         f=(12, 4, 14), no_hitbox=True, hyper=50,
         self_buff=dict(id="juggernaut", name="Juggernaut", duration=480, poise=3, bonus=4),
         motion="roar", look="blunt"),
    # --- Specials, tier IV (Str 72 to 84) ---
    dict(id="avalanche_charge", name="Avalanche Charge", cat="special", type="melee", req=dict(str=72),
         desc="Charges through the whole crowd, Hyperarmored, trampling each foe and leaving a trail of shattered stone.",
         f=(14, 24, 26), dmg=110, hs=28, poise=2, reach=28, hw=36, move=(320, 12, 24), through=True,
         push=(60, 10), status="staggered", hyper=50, motion="shoulder_charge", look="blunt",
         trail=dict(every=8, tile=dict(dmg=40, hs=20, push=(20, 4), status="staggered",
                                       proj=dict(speed=0, lifetime=40, radius=26, spawn=0), shape="fissure"))),
    # --- Special, capstone (Str 108) ---
    dict(id="colossus_fist", name="Colossus Fist", cat="special", type="melee", req=dict(str=108), mana=50, stam=20,
         desc="Winds up a single world-ending blow, Hyperarmored, that sends the enemy flying the length of the arena.",
         f=(30, 4, 30), dmg=420, hs=46, poise=2, reach=60, hw=40, push=(220, 18), hyper=70,
         motion="hammer_swing", look="blunt", shape="crash"),
    # --- Supers ---
    dict(id="raging_bull", name="Raging Bull", cat="super", type="melee", req=dict(str=24),
         desc="A long stampede across the arena that runs through every foe in its path; nothing touches you while it charges.",
         f=(10, 30, 26), dmg=60, hs=30, reach=30, hw=40, move=(380, 8, 30), through=True, rehit=10,
         push=(60, 10), motion="shoulder_charge", look="blunt", shape="crash"),
    dict(id="tectonic_slam", name="Tectonic Slam", cat="super", type="melee", req=dict(str=30),
         desc="Smashes the floor and splits it in three cracks that fan out ahead, staggering everything they reach.",
         f=(16, 2, 30), dmg=110, hs=36, push=(50, 10), status="staggered",
         proj=dict(speed=340, lifetime=60, radius=40, spawn=30, hits=3, interval=10, pierce=True),
         motion="slam_side", look="blunt", shape="fissure"),
    dict(id="unbreakable", name="Unbreakable", cat="super", type="neutral", req=dict(str=60),
         desc="Roars and turns to iron: a long stretch of big poise and hard hits.",
         f=(8, 6, 14), no_hitbox=True,
         self_buff=dict(id="unbreakable", name="Unbreakable", duration=600, poise=3, bonus=6, speed=110),
         motion="roar", look="blunt"),
    dict(id="headsman", name="Headsman", cat="super", type="melee", req=dict(str=84),
         desc="Lifts the weapon high and brings it down in one execution stroke that cleaves a deep, bleeding wound.",
         f=(20, 4, 30), dmg=420, hs=46, reach=70, hw=34, push=(80, 12), status="bleeding",
         motion="hammer_swing", look="slash", shape="crash"),
    dict(id="ragnarok_cleave", name="Ragnarok Cleave", cat="super", type="melee", req=dict(str=108),
         desc="A cleave so big it splits the arena: a wave of force rolls from the weapon through everything ahead.",
         f=(18, 2, 30), dmg=120, hs=40, push=(120, 14), status="staggered",
         proj=dict(speed=500, lifetime=50, radius=60, spawn=30, hits=4, interval=6, pierce=True),
         motion="axe_cleave", look="slash", shape="crescent"),
    # --- Ultimates ---
]
