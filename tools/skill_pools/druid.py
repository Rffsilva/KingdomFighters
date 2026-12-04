"""The Druid's Skill pool (Strength / Intelligence; Melee, Magic and Neutral; see tools/gen_skill_pools.py).

Class identity (docs/design/class-identity.md, 2026-10-31): the wild.
Strength Skills are Melee (club and spear blows, bestial strength) and may
carry **Hyperarmor**; Intelligence Skills are Magic (roots, thorns, storms) and
may carry **Familiars**: the bear, the wolf and the wildcat that fight beside
you. About two in five lean to each side and need only its stat (the
stat-weighted raffle skews the offers toward what you invest in); a few
balanced ones need both and may carry both. No heals (no Spirit). Inspired by
shapeshifters and anime beast tamers. Statuses: Rooted, Poisoned, Bleeding,
Staggered. Every number is **Proposed**.
"""

SKILLS = [
    # --- Specials, tier I: early picks ---
    dict(id="wolf_companion", name="Wolf Companion", cat="special", type="magic", req=dict(int=6),
         desc="Calls a spirit wolf that runs down the nearest enemy and bites again and again for a while.",
         f=(14, 2, 22), dmg=6, hs=18, poise=0, push=(10, 4), status="bleeding",
         proj=dict(motion="seek", familiar="wolf", speed=300, lifetime=420, radius=14, spawn=20, seek=380,
                   hits=7, interval=40), motion="cast", look="nature"),
    dict(id="oak_bash", name="Rootbreaker", cat="special", type="melee", req=dict(str=6),
         desc="A heavy, Hyperarmored swing of the club that knocks the enemy off balance (Staggered).",
         f=(14, 4, 22), dmg=130, hs=28, poise=1, reach=50, hw=30, push=(50, 10), status="staggered", hyper=40,
         motion="club_swing", look="blunt", shape="crash"),
    dict(id="bramble_snare", name="Bramble Snare", cat="special", type="magic", req=dict(int=12),
         desc="Brambles burst from the ground at the nearest enemy and hold them fast (Rooted).",
         f=(14, 2, 22), dmg=10, hs=24, poise=0, push=(0, 1), status="rooted",
         proj=dict(speed=0, lifetime=20, radius=34, spawn=200), motion="raise", look="nature", shape="roots"),
    dict(id="spear_lunge_beast", name="Beast Lunge", cat="special", type="melee", req=dict(str=12),
         desc="Lunges like a hunting cat, spear first, and drives the enemy back.",
         f=(10, 6, 20), dmg=100, hs=26, poise=0, reach=60, hw=20, move=(120, 2, 8), push=(60, 10),
         motion="spear_lunge", look="pierce"),
    # --- Specials, tier II ---
    dict(id="bear_form_charge", name="Thornpath Charge", cat="special", type="melee", req=dict(str=30),
         desc="Charges like a grizzly, Hyperarmored, bowling over everything in the way.",
         f=(12, 14, 24), dmg=100, hs=28, poise=1, reach=28, hw=34, move=(200, 8, 14), through=True,
         push=(70, 12), status="staggered", hyper=50, motion="shoulder_charge", look="blunt", shape="crash"),
    dict(id="thorn_carpet", name="Thorn Carpet", cat="special", type="magic", req=dict(int=24),
         desc="Bounds forward on a carpet of thorns that stays behind you, Poisoning whoever crosses it.",
         f=(6, 18, 22), no_hitbox=True, move=(170, 6, 18), motion="dash", look="nature",
         trail=dict(every=6, tile=dict(dmg=5, hs=16, push=(0, 1), status="poisoned",
                                       proj=dict(speed=0, lifetime=240, radius=26, spawn=0, hits=4, interval=60),
                                       shape="thorns"))),
    dict(id="mauling_frenzy", name="Pack Frenzy", cat="special", type="melee", req=dict(str=24),
         desc="A savage flurry of club blows, Hyperarmored, the last one sending the enemy flying.",
         f=(10, 18, 0), dmg=40, hs=22, poise=1, reach=50, hw=28, rehit=6, push=(0, 1), hyper=40,
         motion="club_bash", look="blunt",
         next=dict(suffix="finish", name="Mauling Frenzy Finish", f=(6, 4, 24), dmg=120, hs=32, reach=50, hw=30,
                   push=(100, 12), motion="club_swing", shape="crash")),
    dict(id="swarm_of_wasps", name="Swarm of Wasps", cat="special", type="magic", req=dict(int=30),
         desc="A cloud of wasps that orbits you for four seconds, stinging and Poisoning whoever comes close.",
         f=(12, 2, 22), dmg=5, hs=16, poise=0, push=(10, 4), status="poisoned",
         proj=dict(motion="orbit", orbit=60, turn=4, count=5, speed=300, lifetime=240, radius=10, spawn=0,
                   hits=4, interval=30), motion="cast_sweep", look="nature", shape="spark"),
    # --- Specials, tier III ---
    dict(id="grizzly_familiar", name="Spirit Grizzly", cat="special", type="magic", req=dict(int=50),
         desc="Calls a great spirit bear that lumbers after the nearest enemy and mauls them, slow and heavy.",
         f=(18, 2, 24), dmg=16, hs=28, poise=1, push=(50, 10), status="staggered",
         proj=dict(motion="seek", familiar="bear", speed=200, lifetime=480, radius=24, spawn=20, seek=380,
                   hits=6, interval=60), motion="raise_plant", look="nature"),
    dict(id="primal_roar", name="Primal Roar", cat="special", type="neutral", req=dict(str=50),
         desc="Roars like a beast, Hyperarmored: everyone near is thrown back and Staggered.",
         f=(10, 6, 24), dmg=16, hs=30, poise=2, area=110, push=(90, 12), status="staggered", hyper=50,
         motion="roar", look="blunt", shape="roar"),
    # --- Specials, tier IV ---
    # --- Special, capstone ---
    dict(id="primal_avatar", name="Bear Shape", cat="special", type="neutral", req=dict(str=60, int=54), mana=50, stam=15,
         desc="Takes the shape of the great bear for ten seconds: half as much Health again and a roar that makes the enemies near you attack you.",
         f=(10, 4, 14), dmg=12, hs=20, poise=1, area=90, push=(30, 6), hyper=60, taunt=300,
         self_buff=dict(id="primal_avatar", name="Bear Shape", duration=600, poise=2, max_health=150),
         motion="roar", look="nature", shape="roar"),
    dict(id="wolf_form", name="Wolf Form", cat="special", type="neutral", req=dict(str=54, int=48), mana=50, stam=15,
         desc="Takes the shape of the wolf for ten seconds: faster steps, faster Skills and a bite of extra damage on every hit. The damage shape, where the bear is the tank.",
         f=(10, 4, 16), no_hitbox=True,
         self_buff=dict(id="wolf_form", name="Wolf Form", duration=600, move=130, speed=120, bonus=4),
         motion="roar", look="nature"),
    # --- Supers ---
    dict(id="stampede", name="Stampede", cat="super", type="melee", req=dict(str=24),
         desc="A stampede across the arena that tramples everything in its path.",
         f=(10, 30, 26), dmg=60, hs=30, reach=30, hw=44, move=(380, 8, 30), through=True, rehit=10,
         push=(60, 10), status="staggered", motion="shoulder_charge", look="nature", shape="stampede"),
    dict(id="call_of_the_pack", name="Call of the Pack", cat="super", type="magic", req=dict(int=30),
         desc="Two spirit wolves come bounding out of the woods and hunt for a long while.",
         f=(14, 2, 26), dmg=8, hs=20, push=(10, 4), status="bleeding",
         proj=dict(motion="seek", familiar="wolf", speed=320, lifetime=600, radius=14, spawn=20, seek=420,
                   count=2, hits=12, interval=36), motion="roar", look="nature"),
    dict(id="hurricane", name="Hurricane", cat="super", type="magic", req=dict(int=54),
         desc="A hurricane sits on the nearest enemy for four seconds, dragging everyone in and battering them.",
         f=(16, 2, 28), dmg=8, hs=26, push=(-60, 10), status="slowed",
         proj=dict(speed=0, lifetime=240, radius=120, spawn=260, hits=12, interval=20), motion="sky",
         look="nature", shape="tornado"),
    # --- Ultimates ---
    dict(id="feral_rampage", name="Feral Rampage", cat="ultimate", type="melee", req=dict(str=50),
         desc="Becomes the beast: a long rampage of claws and blows, then a crushing leap.",
         f=(6, 36, 0), dmg=60, hs=36, reach=50, hw=40, rehit=6, move=(260, 6, 36), push=(10, 4),
         status="bleeding", motion="club_bash", look="nature",
         next=dict(suffix="leap", name="Feral Rampage Leap", f=(10, 4, 28), dmg=320, hs=50, area=140,
                   move=(120, 0, 10), push=(180, 18), status="staggered", motion="slam", shape="quake")),
    dict(id="world_tree", name="The World Tree", cat="ultimate", type="melee", req=dict(str=61, int=61),
         desc="A colossal tree bursts up around you: you smash the earth, its roots crush and hold everything for six seconds.",
         f=(10, 4, 0), dmg=360, hs=56, area=170, push=(160, 18), status="staggered", motion="slam_side",
         look="nature", shape="quake",
         next=dict(suffix="roots", name="The World Tree Roots", type="magic", f=(4, 2, 28), dmg=14, hs=36,
                   push=(-30, 6), status="rooted",
                   proj=dict(speed=0, lifetime=360, radius=170, spawn=0, hits=12, interval=30), motion="raise",
                   shape="roots")),
]
