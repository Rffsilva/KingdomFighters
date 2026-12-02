"""The Cleric's Skill pool (Spirit; Holy and Neutral; see tools/gen_skill_pools.py).

Class identity (docs/design/class-identity.md, 2026-10-31): clutch support.
Main: Utility and Area (big heals, holy ground, buffs). Secondary: Duration
(auras and consecrated ground that stay). Flaw: low Damage, slow Cast, short
reach. Unique: **Heal** (only Spirit Skills heal), on about a third of the
pool. Inspired by paladins and anime saints: pillars of light, halos, wings,
divine judgment from the sky. Statuses: Rooted and Burning (and Staggered on
body moves). Every number is **Proposed**.
"""

SKILLS = [
    # --- Specials, tier I (Spi 6 to 12): early picks ---
    dict(id="mending_light", name="Mending Light", cat="special", type="holy", req=dict(spirit=6), mana=25, stam=10,
         desc="A warm light washes over you and closes your wounds.",
         f=(12, 4, 16), no_hitbox=True, heal=14, motion="pray", look="holy"),
    dict(id="holy_spark", name="Holy Spark", cat="special", type="holy", req=dict(spirit=6),
         desc="Flicks a spark of light that bursts on the enemy and sets them Burning.",
         f=(14, 2, 20), dmg=12, hs=22, poise=0, push=(20, 6), status="burning",
         proj=dict(speed=380, lifetime=50, radius=12, spawn=28), motion="seal_spark", look="holy", shape="spark"),
    dict(id="consecrate", name="Consecrate", cat="special", type="holy", req=dict(spirit=12),
         desc="Blesses the ground around you for four seconds: it burns every enemy that stands on it.",
         f=(14, 2, 22), dmg=5, hs=16, poise=0, push=(10, 4), status="burning",
         proj=dict(speed=0, lifetime=240, radius=80, spawn=0, hits=8, interval=30), motion="pray_kneel",
         look="holy", shape="rune_ring"),
    dict(id="shove_of_faith", name="Shove of Faith", cat="special", type="neutral", req=dict(spirit=12),
         desc="An open-palmed shove that throws the enemy back, Staggered, and heals you a little.",
         f=(10, 4, 20), dmg=8, hs=22, poise=0, reach=36, hw=22, push=(90, 12), status="staggered", heal=6,
         motion="palm_strike", look="holy", shape="palm"),
    # --- Specials, tier II (Spi 24 to 30) ---
    dict(id="pillar_of_dawn", name="Pillar of Dawn", cat="special", type="holy", req=dict(spirit=30),
         desc="A pillar of light falls on the nearest enemy and pins them there (Rooted).",
         f=(18, 2, 24), dmg=24, hs=30, poise=1, push=(0, 1), status="rooted",
         proj=dict(speed=0, lifetime=12, radius=34, spawn=220), motion="seal_column", look="holy", shape="pillar"),
    dict(id="renewing_aura", name="Renewing Aura", cat="special", type="holy", req=dict(spirit=24), mana=30, stam=10,
         desc="Heals you and wraps you in a calm aura that refills your Stamina and steadies you.",
         f=(12, 4, 14), no_hitbox=True, heal=12,
         self_buff=dict(id="renewing_aura", name="Renewing Aura", duration=480, poise=1, refill_dodge=1),
         motion="pray", look="holy"),
    dict(id="lightwing_dash", name="Lightwing Dash", cat="special", type="holy", req=dict(spirit=24),
         desc="Glides forward on wings of light, untouchable for a moment, leaving a trail of holy fire.",
         f=(6, 16, 20), no_hitbox=True, move=(170, 6, 16), through=True, inv=(0, 10), motion="dash", look="holy",
         trail=dict(every=6, tile=dict(dmg=5, hs=16, push=(10, 4), status="burning",
                                       proj=dict(speed=0, lifetime=180, radius=24, spawn=0, hits=4, interval=40),
                                       shape="holy_light"))),
    dict(id="martyrs_stand", name="Martyr's Stand", cat="special", type="holy", req=dict(spirit=30), mana=30, stam=10,
         desc="Plants your sceptre and kneels: a wave of light heals you and every ally near you, slow to cast.",
         f=(24, 4, 24), no_hitbox=True, heal=26, heal_r=170, motion="pray_kneel", look="sacred"),
    # --- Specials, tier III (Spi 48 to 60) ---
    dict(id="wings_of_mercy", name="Wings of Mercy", cat="special", type="holy", req=dict(spirit=48),
         desc="Great wings open behind you: a burst of light that pushes foes away and heals you.",
         f=(14, 4, 24), dmg=12, hs=24, poise=1, area=90, push=(70, 12), heal=16, inv=(0, 10),
         motion="raise", look="holy", shape="nova"),
    dict(id="radiant_lance", name="Radiant Lance", cat="special", type="holy", req=dict(spirit=54),
         desc="Hurls a lance of light that pierces every enemy in a line and sets them Burning.",
         f=(16, 2, 24), dmg=20, hs=26, poise=1, push=(30, 8), status="burning",
         proj=dict(speed=620, lifetime=40, radius=14, spawn=28, hits=3, interval=2, pierce=True),
         motion="throw", look="holy", shape="spear"),
    # --- Specials, tier IV (Spi 72 to 84) ---
    dict(id="sacred_heart", name="Sacred Heart", cat="special", type="holy", req=dict(spirit=78), mana=40, stam=10,
         desc="A heart of light flares in your chest: a deep heal, and a burst that burns everything near.",
         f=(16, 4, 26), dmg=16, hs=26, poise=1, area=100, push=(40, 8), status="burning", heal=28,
         motion="raise_plant", look="holy", shape="holy_light"),
    # --- Special, capstone (Spi 108) ---
    dict(id="miracle", name="Miracle", cat="special", type="holy", req=dict(spirit=108), mana=60, stam=20,
         desc="Calls a miracle down: a huge heal for you and every ally near, a moment untouchable, and a wave of light that throws every enemy back.",
         f=(20, 4, 30), dmg=20, hs=34, poise=2, area=150, push=(120, 14), heal=46, heal_r=220, inv=(0, 24),
         motion="raise", look="holy", shape="holy_light"),
    # --- Supers ---
    dict(id="hammer_of_dawn", name="Hammer of Dawn", cat="super", type="holy", req=dict(spirit=30),
         desc="A giant hammer of light falls on the nearest enemy and roots everything in the crater.",
         f=(16, 2, 28), dmg=70, hs=40, push=(80, 12), status="rooted",
         proj=dict(speed=0, lifetime=14, radius=90, spawn=260), motion="star_smite", look="holy", shape="meteor"),
    dict(id="angelic_descent", name="Angelic Descent", cat="super", type="holy", req=dict(spirit=48),
         desc="Rises on wings, untouchable, and comes down far ahead in a pillar of light that heals you.",
         f=(16, 4, 26), dmg=60, hs=40, area=100, move=(260, 2, 16), push=(90, 12), heal=20,
         motion="raise_plant", look="holy", shape="pillar"),
    dict(id="judgment_day", name="Judgment Day", cat="super", type="holy", req=dict(spirit=108),
         desc="Three great pillars of light hammer the nearest enemy one after another, the last throwing them off the screen.",
         f=(18, 2, 0), dmg=40, hs=40, push=(0, 1), status="rooted",
         proj=dict(speed=0, lifetime=12, radius=80, spawn=260), motion="seal_column", look="holy", shape="pillar",
         next=dict(suffix="second", name="Judgment Day Second", f=(12, 2, 0), dmg=60, hs=40, push=(0, 1),
                   proj=dict(speed=0, lifetime=12, radius=90, spawn=260), motion="seal_column", shape="pillar",
                   next=dict(suffix="last", name="Judgment Day Last", f=(14, 2, 30), dmg=120, hs=50,
                             push=(160, 16), proj=dict(speed=0, lifetime=14, radius=110, spawn=260),
                             motion="star_smite", shape="pillar"))),
    # --- Ultimates ---
    dict(id="sanctuary", name="Sanctuary", cat="ultimate", type="holy", req=dict(spirit=54),
         desc="A dome of light rises around you for eight seconds: it burns every enemy inside, and every second it heals you and every ally under it.",
         f=(10, 2, 26), dmg=10, hs=24, push=(20, 6), status="burning", heal=20,
         proj=dict(speed=0, lifetime=480, radius=170, spawn=0, hits=16, interval=30, heal=10), motion="raise_plant",
         look="holy", shape="rune_ring"),
    dict(id="divine_resurrection", name="Divine Resurrection", cat="ultimate", type="holy", req=dict(spirit=108),
         desc="Heaven answers: you and every ally near are healed to the brim, untouchable for a moment, and a column of light erases everything around you.",
         f=(16, 4, 30), dmg=200, hs=60, area=180, push=(200, 20), status="rooted", heal=120, heal_r=260,
         motion="raise", look="holy", shape="holy_light"),
]
