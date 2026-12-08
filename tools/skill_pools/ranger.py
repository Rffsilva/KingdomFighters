"""The Ranger's Skill pool (Dexterity; Ranged and Neutral; see tools/gen_skill_pools.py).

Class identity (docs/design/class-identity.md, 2026-10-31): Tempo.
Main: Cast time and Range, with i-frames. Secondary: Utility through snares
(Rooted, Slowed, Poisoned, Bleeding). Flaw: low Area, low damage per hit, low
Hitstun, no sustain. Unique: **Mark** (only Dexterity Skills mark a target;
every hit of the whole party on it deals more), on about a third of the pool.
Inspired by fighting-game rushdown and anime hunters: vanishing steps, knives
from every angle, the hunter's sigil. Every number is **Proposed**.
"""

SKILLS = [
    # --- Specials, tier I (Dex 6 to 12): early picks ---
    dict(id="hunters_mark", name="Hunter's Mark", cat="special", type="ranged", req=dict(prec=6),
         desc="A fast flicked knife that Marks the target: the whole party hits it harder for six seconds.",
         f=(8, 2, 16), dmg=40, hs=18, poise=0, push=(10, 4), mark=(15, 360),
         proj=dict(speed=620, lifetime=40, radius=10, spawn=28), motion="knife_throw", look="pierce", shape="knife"),
    dict(id="backflip_shot", name="Backflip Shot", cat="special", type="ranged", req=dict(prec=6),
         desc="Backflips out of reach, untouchable, and fires a shot on the way.",
         f=(4, 2, 18), dmg=50, hs=20, poise=0, push=(20, 6), move=(-150, 0, 14), inv=(0, 14),
         proj=dict(speed=560, lifetime=40, radius=10, spawn=28), motion="duck_shot", look="pierce", shape="arrow"),
    dict(id="snare_wire", name="Snare Wire", cat="special", type="ranged", req=dict(prec=12),
         desc="Throws a weighted wire that wraps the enemy's legs (Rooted).",
         f=(10, 2, 18), dmg=30, hs=20, poise=0, push=(0, 1), status="rooted",
         proj=dict(speed=480, lifetime=40, radius=12, spawn=28), motion="throw", look="pierce", shape="chain"),
    dict(id="hunters_shadow_step", name="Shadow Step", cat="special", type="neutral", req=dict(prec=12), mana=20, stam=10,
         desc="Vanishes and reappears a few steps ahead, untouchable the whole way.",
         f=(2, 10, 12), no_hitbox=True, move=(180, 2, 10), through=True, inv=(0, 16), motion="dash", look="arcane"),
    # --- Specials, tier II (Dex 24 to 30) ---
    dict(id="mark_for_death", name="Mark for Death", cat="special", type="ranged", req=dict(prec=24),
         desc="A slow, careful shot that pins the target (Rooted) and Marks it deep: the whole party hits it much harder.",
         f=(18, 2, 22), dmg=60, hs=24, poise=0, push=(10, 4), status="rooted", mark=(25, 300),
         proj=dict(speed=700, lifetime=40, radius=10, spawn=28), motion="take_aim", look="pierce", shape="arrow"),
    dict(id="fan_of_blades", name="Fan of Blades", cat="special", type="ranged", req=dict(prec=24),
         desc="Throws five knives in a wide fan that leave everything they cut Bleeding.",
         f=(10, 2, 18), dmg=35, hs=18, poise=0, push=(10, 4), status="bleeding",
         proj=dict(speed=500, lifetime=30, radius=40, spawn=28, hits=2, interval=4, pierce=True),
         motion="knife_fan", look="slash", shape="twin_knife"),
    dict(id="rolling_volley", name="Rolling Volley", cat="special", type="ranged", req=dict(prec=24),
         desc="Rolls forward through enemies, untouchable, and shoots three times as you come up.",
         f=(4, 2, 18), dmg=35, hs=18, poise=0, push=(10, 4), move=(160, 0, 14), through=True, inv=(0, 14),
         proj=dict(speed=560, lifetime=40, radius=10, spawn=28, hits=3, interval=6), motion="duck_shot",
         look="pierce", shape="arrow"),
    dict(id="hamstring_bolt", name="Hamstring Bolt", cat="special", type="ranged", req=dict(prec=30),
         desc="A low shot at the legs that Slows the target and Marks it for the party.",
         f=(10, 2, 18), dmg=50, hs=20, poise=0, push=(10, 4), status="slowed", mark=(15, 300),
         proj=dict(speed=620, lifetime=40, radius=10, spawn=28), motion="crossbow_shot", look="pierce", shape="arrow"),
    # --- Specials, tier III (Dex 48 to 60) ---
    dict(id="thousand_needles", name="Thousand Needles", cat="special", type="ranged", req=dict(prec=54),
         desc="A blur of needles that hits the target again and again in a heartbeat and Marks it.",
         f=(10, 2, 20), dmg=18, hs=20, poise=0, push=(10, 4), mark=(20, 300),
         proj=dict(speed=700, lifetime=30, radius=14, spawn=28, hits=8, interval=2), motion="knife_flurry",
         look="pierce", shape="knife"),
    dict(id="afterimage_strike", name="Afterimage Strike", cat="special", type="ranged", req=dict(prec=48),
         desc="Dashes through the enemy so fast you leave an afterimage, cutting them on the way (Bleeding).",
         f=(4, 10, 18), dmg=110, hs=22, poise=0, reach=28, hw=30, move=(240, 2, 10), through=True,
         inv=(0, 16), push=(10, 4), status="bleeding", motion="dash_low", look="slash"),
    # --- Specials, tier IV (Dex 72 to 84) ---
    dict(id="dead_aim", name="Dead Aim", cat="special", type="ranged", req=dict(prec=78),
         desc="Aims for one breath and fires a piercing shot across the arena that Marks everything it goes through.",
         f=(20, 2, 22), dmg=200, hs=30, poise=1, push=(40, 8), mark=(25, 360),
         proj=dict(speed=900, lifetime=40, radius=12, spawn=28, hits=4, interval=1, pierce=True),
         motion="take_aim", look="pierce", shape="arrow"),
    # --- Special, capstone (Dex 108) ---
    dict(id="moment_of_the_hunt", name="Moment of the Hunt", cat="special", type="ranged", req=dict(prec=108), mana=45, stam=15,
         desc="Time slows for you: a dash that Marks the prey deeply and leaves you blindingly fast for a while.",
         f=(4, 10, 14), dmg=120, hs=26, poise=0, reach=30, hw=30, move=(220, 0, 10), through=True, inv=(0, 18),
         push=(10, 4), mark=(35, 420),
         contact_buff=dict(id="moment_of_the_hunt", name="Moment of the Hunt", duration=480, speed=125, move=125, cost=70),
         motion="dash", look="pierce"),
    # --- Supers ---
    dict(id="storm_of_arrows", name="Arrow Storm", cat="super", type="ranged", req=dict(prec=24),
         desc="Looses a storm of arrows into the sky that rains on the nearest enemy for three seconds.",
         f=(10, 2, 24), dmg=30, hs=20, push=(10, 4), status="slowed",
         proj=dict(speed=0, lifetime=180, radius=80, spawn=260, hits=9, interval=20), motion="bow_sky",
         look="pierce", shape="arrow_rain"),
    dict(id="hunters_verdict", name="Hunter's Verdict", cat="super", type="ranged", req=dict(prec=30),
         desc="A burst of fast shots that each Mark the target deeper, then a kick that sends it flying.",
         f=(6, 2, 0), dmg=40, hs=20, push=(0, 1), mark=(30, 420),
         proj=dict(speed=700, lifetime=30, radius=10, spawn=28, hits=5, interval=4), motion="barrage",
         look="pierce", shape="arrow",
         next=dict(suffix="kick", name="Hunter's Verdict Kick", type="neutral", f=(6, 4, 22), dmg=20, hs=36,
                   reach=12, hw=26, push=(120, 14), motion="spin_kick", shape="kick")),
    dict(id="wolf_pack_volley", name="Wolf Pack Volley", cat="super", type="ranged", req=dict(prec=54),
         desc="Eight arrows that curve after the nearest enemy one after another, each one Marking it.",
         f=(10, 2, 24), dmg=30, hs=20, push=(10, 4), mark=(20, 360),
         proj=dict(motion="seek", speed=420, lifetime=120, radius=10, spawn=28, seek=500, count=4,
                   hits=2, interval=20), motion="bow_power", look="pierce", shape="arrow"),
    dict(id="vanishing_assault", name="Vanishing Assault", cat="super", type="ranged", req=dict(prec=66),
         desc="Vanishes, reappears behind the enemy and stabs, three times from three sides, then Marks it.",
         f=(4, 8, 0), dmg=70, hs=24, reach=30, hw=28, move=(200, 0, 8), through=True, inv=(0, 12), push=(0, 1),
         motion="dash", look="slash",
         next=dict(suffix="second", name="Vanishing Assault Second", f=(2, 8, 0), dmg=70, hs=24, reach=30,
                   hw=28, move=(-200, 0, 8), through=True, inv=(0, 10), push=(0, 1), motion="dash",
                   next=dict(suffix="third", name="Vanishing Assault Third", f=(2, 8, 22), dmg=110, hs=34,
                             reach=30, hw=28, move=(200, 0, 8), through=True, inv=(0, 10), push=(60, 10),
                             mark=(25, 360), motion="dash"))),
    dict(id="perfect_kill", name="Perfect Kill", cat="super", type="ranged", req=dict(prec=108),
         desc="One shot through the heart of the arena: it pierces everything and Marks it for the kill.",
         f=(14, 2, 24), dmg=360, hs=40, push=(60, 10), status="rooted", mark=(40, 480),
         proj=dict(speed=1000, lifetime=40, radius=16, spawn=28, hits=6, interval=1, pierce=True),
         motion="take_aim", look="pierce", shape="arrow"),
    # --- Ultimates ---
]
