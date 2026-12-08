"""The Wizard's Skill pool (Intelligence; Magic; see tools/gen_skill_pools.py).

Class identity (docs/design/class-identity.md, 2026-10-31): master of space.
Main: Range and Area. Secondary: **Duration** (orbs that circle you, carpets
of fire, storms that stay). Flaw: slow Cast and no self-protection (no
i-frames, little poise). Unique: **Familiars** (a Skill with a will of its own
that stays on the battlefield doing one job), on about a third of the pool.
Inspired by anime mages and fighting-game zoners: orbiting funnels, giant
summoning circles, screen-filling beams. Statuses: Slowed, Rooted, Burning.
Every number is **Proposed**.
"""

SKILLS = [
    # --- Specials, tier I (Int 6 to 12): early picks ---
    dict(id="ember_motes", name="Ember Motes", cat="special", type="magic", req=dict(int=6),
         desc="Three embers spring up and circle you for a few seconds, burning whoever comes close.",
         f=(14, 2, 22), dmg=6, hs=18, poise=0, push=(20, 6), status="burning",
         proj=dict(motion="orbit", orbit=56, turn=2, count=3, speed=300, lifetime=240, radius=12, spawn=0,
                   hits=4, interval=20), motion="cast", look="fire", shape="fireball"),
    dict(id="arcane_bolt", name="Arcane Bolt", cat="special", type="magic", req=dict(int=6),
         desc="A quick bolt of raw arcane force that flies the length of the arena.",
         f=(12, 2, 20), dmg=14, hs=22, poise=0, push=(20, 6),
         proj=dict(speed=520, lifetime=60, radius=12, spawn=28), motion="wand_flick", look="arcane", shape="orb"),
    dict(id="spirit_owl", name="Spirit Owl", cat="special", type="magic", req=dict(int=12),
         desc="Calls an owl of starlight that hunts the nearest enemy on its own for a while, diving at them again and again.",
         f=(16, 2, 22), dmg=6, hs=18, poise=0, push=(10, 4),
         proj=dict(motion="seek", familiar="owl", speed=260, lifetime=420, radius=14, spawn=20, seek=360,
                   hits=7, interval=40), motion="cast_push", look="arcane"),
    dict(id="frost_circle", name="Frost Circle", cat="special", type="magic", req=dict(int=12),
         desc="Draws a ring of frost on the nearest enemy that stays a few seconds, Slowing all who stand in it.",
         f=(16, 2, 22), dmg=5, hs=18, poise=0, push=(0, 1), status="slowed",
         proj=dict(speed=0, lifetime=180, radius=50, spawn=220, hits=6, interval=30), motion="cast_sweep",
         look="ice", shape="rune"),
    # --- Specials, tier II (Int 24 to 30) ---
    dict(id="flame_stride", name="Flame Stride", cat="special", type="magic", req=dict(int=24),
         desc="Glides forward on a carpet of fire that keeps burning behind you.",
         f=(8, 18, 22), no_hitbox=True, move=(180, 8, 18), motion="dash", look="fire",
         trail=dict(every=6, tile=dict(dmg=6, hs=16, push=(10, 4), status="burning",
                                       proj=dict(speed=0, lifetime=150, radius=26, spawn=0, hits=5, interval=30),
                                       shape="flames"))),
    dict(id="chain_lightning", name="Chain Lightning", cat="special", type="magic", req=dict(int=24),
         desc="A crackling bolt that pierces every enemy in a line and pins them for a moment (Rooted).",
         f=(16, 2, 24), dmg=18, hs=26, poise=0, push=(10, 4), status="rooted",
         proj=dict(speed=600, lifetime=40, radius=14, spawn=28, hits=3, interval=2, pierce=True),
         motion="wand_lash", look="lightning", shape="spark"),
    dict(id="gravity_well", name="Gravity Well", cat="special", type="magic", req=dict(int=30),
         desc="Opens a small black hole on the nearest enemy that pulls everyone around it inward for two seconds.",
         f=(18, 2, 24), dmg=5, hs=24, poise=0, push=(-40, 8),
         proj=dict(speed=0, lifetime=120, radius=60, spawn=220, hits=6, interval=20), motion="cast_sweep",
         look="arcane", shape="vortex"),
    dict(id="force_push", name="Force Push", cat="special", type="magic", req=dict(int=24),
         desc="Thrusts a wall of force out of your palm that blows the enemy across the arena.",
         f=(14, 2, 24), dmg=12, hs=24, poise=0, push=(130, 14),
         proj=dict(speed=420, lifetime=30, radius=30, spawn=30), motion="burst", look="arcane", shape="crescent"),
    # --- Specials, tier III (Int 48 to 60) ---
    dict(id="glacier_spikes", name="Glacier Spikes", cat="special", type="magic", req=dict(int=48),
         desc="A line of ice spikes erupts along the floor ahead, one after another, freezing what they catch (Rooted).",
         f=(18, 2, 24), dmg=16, hs=28, poise=1, push=(20, 6), status="rooted",
         proj=dict(speed=340, lifetime=60, radius=22, spawn=30, hits=3, interval=8, pierce=True),
         motion="raise", look="ice", shape="crawl_rune"),
    dict(id="blink_nova", name="Blink Nova", cat="special", type="magic", req=dict(int=54),
         desc="Steps through space a short way forward and bursts in a nova of force on arrival.",
         f=(10, 6, 0), dmg=8, hs=20, reach=20, hw=30, push=(0, 1), move=(150, 0, 6), through=True, inv=(0, 16),
         motion="dash", look="arcane",
         next=dict(suffix="nova", name="Blink Nova Burst", f=(4, 4, 26), dmg=24, hs=30, area=80, push=(80, 12),
                   motion="burst", shape="nova")),
    # --- Specials, tier IV (Int 72 to 84) ---
    dict(id="prism_lance", name="Prism Lance", cat="special", type="magic", req=dict(int=84),
         desc="A thick ray of every color sweeps the arena, hitting more than once and hurling the enemy back.",
         f=(22, 2, 30), dmg=22, hs=32, poise=2, push=(90, 12),
         proj=dict(speed=800, lifetime=40, radius=40, spawn=30, hits=4, interval=5, pierce=True),
         motion="beam", look="arcane", shape="beam"),
    # --- Special, capstone (Int 108) ---
    dict(id="black_hole", name="Black Hole", cat="special", type="magic", req=dict(int=108), mana=55, stam=20,
         desc="Tears a black hole open on the nearest enemy: for four seconds it drags in and crushes everything around it.",
         f=(26, 2, 30), dmg=10, hs=32, poise=2, push=(-60, 10), status="rooted",
         proj=dict(speed=0, lifetime=240, radius=110, spawn=260, hits=12, interval=20), motion="cast_push",
         look="arcane", shape="vortex"),
    # --- Supers ---
    dict(id="fire_carpet", name="Fire Carpet", cat="super", type="magic", req=dict(int=24),
         desc="Rides a rolling wave of fire across the arena, leaving a long carpet of flames burning behind you.",
         f=(8, 30, 24), dmg=20, hs=24, area=50, rehit=10, move=(360, 6, 30), through=True, push=(30, 6),
         status="burning", motion="dash", look="fire", shape="flames",
         trail=dict(every=5, tile=dict(dmg=8, hs=18, push=(10, 4), status="burning",
                                       proj=dict(speed=0, lifetime=240, radius=30, spawn=0, hits=8, interval=30),
                                       shape="flames"))),
    dict(id="owl_parliament", name="Parliament of Owls", cat="super", type="magic", req=dict(int=30),
         desc="Summons two owls of starlight at once; they hunt on their own for a long while.",
         f=(16, 2, 26), dmg=8, hs=20, push=(10, 4),
         proj=dict(motion="seek", familiar="owl", speed=280, lifetime=600, radius=14, spawn=20, seek=400,
                   count=2, hits=12, interval=36), motion="raise_sweep", look="arcane"),
    dict(id="blizzard", name="Blizzard", cat="super", type="magic", req=dict(int=48),
         desc="A blizzard engulfs the nearest enemy for five seconds, battering and Slowing everyone in a wide area.",
         f=(18, 2, 28), dmg=8, hs=24, push=(10, 4), status="slowed",
         proj=dict(speed=0, lifetime=300, radius=120, spawn=260, hits=10, interval=30), motion="sky",
         look="ice", shape="cloud"),
    dict(id="hyperbeam", name="Hyper Beam", cat="super", type="magic", req=dict(int=72),
         desc="Charges both hands and fires a beam as wide as a house down the whole arena.",
         f=(20, 2, 30), dmg=24, hs=40, push=(120, 14),
         proj=dict(speed=900, lifetime=40, radius=70, spawn=30, hits=6, interval=5, pierce=True),
         motion="beam", look="arcane", shape="beam"),
    # --- Ultimates ---
    dict(id="apocalypse_dragon", name="Apocalypse Dragon", cat="ultimate", type="magic", req=dict(int=108),
         desc="Calls a dragon of pure arcane fire that hunts across the arena for twelve seconds, burning all it bites.",
         f=(16, 2, 30), dmg=20, hs=34, push=(60, 12), status="burning",
         proj=dict(motion="seek", familiar="dragon", speed=380, lifetime=720, radius=30, spawn=20, seek=600,
                   hits=18, interval=36), motion="raise", look="fire"),
]
