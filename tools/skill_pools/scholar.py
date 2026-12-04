"""The Scholar's Skill pool (Intelligence / Spirit; Magic, Holy and Neutral; see tools/gen_skill_pools.py).

Class identity (docs/design/class-identity.md, 2026-10-31): the living library.
Intelligence Skills are Magic (spell cards, glyphs, written storms) and may
carry **Familiars**: the owl that hunts and the wisps that circle you;
Spirit Skills are Holy (scripture, light, blessings) and may carry **Heal**.
About two in five lean to each side and need only its stat (the
stat-weighted raffle skews the offers toward what you invest in); a few
balanced ones need both and may carry both. No Marks and no Hyperarmor.
Inspired by spell-card duels, summoner anime and pages that come alive.
Statuses: Slowed, Rooted, Burning. Every number is **Proposed**.
"""

SKILLS = [
    # --- Specials, tier I: early picks ---
    dict(id="page_wisp", name="Page Wisp", cat="special", type="magic", req=dict(int=6),
         desc="A torn page folds itself into a wisp that circles you for four seconds and burns whoever comes near.",
         f=(10, 2, 18), dmg=6, hs=16, poise=0, push=(20, 6), status="burning",
         proj=dict(motion="orbit", familiar="wisp", orbit=60, turn=4, count=1, speed=300, lifetime=240,
                   radius=12, spawn=0, hits=4, interval=40), motion="page_flick", look="arcane"),
    dict(id="warding_word", name="Warding Word", cat="special", type="holy", req=dict(spirit=6),
         desc="Speaks a word of warding: untouchable as it starts, it shoves close foes away and mends you a little.",
         f=(10, 3, 20), dmg=6, hs=22, poise=0, area=50, push=(60, 10), inv=(0, 14), heal=6,
         motion="pray", look="sacred", shape="nova"),
    dict(id="ink_bolt", name="Illuminated Bolt", cat="special", type="magic", req=dict(int=12),
         desc="A bolt of living ink that splashes on the enemy and Slows them.",
         f=(10, 2, 18), dmg=24, hs=20, poise=0, push=(20, 6), status="slowed",
         proj=dict(speed=420, lifetime=40, radius=12, spawn=28), motion="page_flick", look="arcane", shape="orb"),
    dict(id="psalm_of_mending", name="Psalm of Mending", cat="special", type="holy", req=dict(spirit=12),
         desc="Reads a psalm aloud and light pours over you, mending your wounds.",
         f=(14, 4, 16), no_hitbox=True, heal=16, motion="tome_raise", look="sacred"),
    # --- Specials, tier II ---
    dict(id="hunting_owl", name="Owl of Mercy", cat="special", type="magic", req=dict(int=30),
         desc="An owl of starlight steps out of the book and hunts the nearest enemy, striking from above.",
         f=(14, 2, 22), dmg=8, hs=20, poise=0, push=(20, 6),
         proj=dict(motion="seek", familiar="owl", speed=320, lifetime=420, radius=14, spawn=20, seek=400,
                   hits=7, interval=40), motion="tome_raise", look="arcane"),
    dict(id="sacred_seal", name="Sacred Seal", cat="special", type="holy", req=dict(spirit=30),
         desc="Stamps a seal of light under the nearest enemy that bursts and holds them fast (Rooted).",
         f=(14, 2, 22), dmg=20, hs=28, poise=0, push=(0, 1), status="rooted",
         proj=dict(speed=0, lifetime=20, radius=40, spawn=200), motion="scroll_swat", look="sacred",
         shape="rune_ring"),
    dict(id="margin_notes", name="Margin Notes", cat="special", type="magic", req=dict(int=12, spirit=12),
         desc="Scribbles in the air: a line of glowing glyphs stays where you walked, burning whoever crosses them.",
         f=(6, 18, 18), no_hitbox=True, move=(150, 6, 18), motion="dash", look="arcane",
         trail=dict(every=6, tile=dict(dmg=5, hs=16, push=(0, 1), status="burning",
                                       proj=dict(speed=0, lifetime=240, radius=24, spawn=0, hits=4, interval=60),
                                       shape="crawl_rune"))),
    # --- Specials, tier III ---
    dict(id="benediction", name="Benediction", cat="special", type="holy", req=dict(spirit=48),
         desc="A long blessing read aloud: it mends you and every ally near, then lets you move faster for a while.",
         f=(16, 4, 18), no_hitbox=True, heal=22, heal_r=160,
         self_buff=dict(id="benediction", name="Benediction", duration=360, move=115),
         motion="pray", look="sacred"),
    # --- Specials, tier IV ---
    dict(id="lexicon_storm", name="Lexicon Storm", cat="special", type="magic", req=dict(int=61),
         desc="Every page tears loose and swirls around you for five seconds, a razor storm of words.",
         f=(14, 2, 24), dmg=10, hs=22, poise=1, push=(40, 8),
         proj=dict(motion="orbit", orbit=100, turn=4, count=8, speed=300, lifetime=300, radius=12, spawn=0,
                   hits=6, interval=24), motion="verse_unfurl", look="arcane", shape="glyph"),
    dict(id="cathedral_beam", name="Cathedral Beam", cat="special", type="holy", req=dict(spirit=59),
         desc="Holds the book high: a beam of cathedral light pierces everything in a line, and its glow mends you.",
         f=(18, 2, 26), dmg=60, hs=30, poise=1, push=(60, 10), status="burning", heal=14,
         proj=dict(speed=900, lifetime=24, radius=22, spawn=40, hits=3, interval=2, pierce=True),
         motion="beam", look="holy", shape="beam"),
    dict(id="familiar_tome", name="Familiar Tome", cat="special", type="magic", req=dict(int=48, spirit=36),
         desc="The book itself flies off your hand and circles your most hurt ally (you, when nobody else is hurt) for six seconds, snapping at foes and mending them every second.",
         f=(12, 2, 22), dmg=10, hs=22, poise=1, push=(30, 6),
         proj=dict(motion="orbit", familiar="tome", orbit=80, turn=3, count=1, speed=300, lifetime=360,
                   radius=18, spawn=0, hits=8, interval=36, heal=10, heal_every=60, follows_ally=True),
         motion="tome_raise", look="sacred"),
    dict(id="burning_familiar", name="Burning Familiar", cat="special", type="magic", req=dict(int=54, spirit=48),
         desc="A familiar of holy light steps out of the book and hunts the nearest enemy for seven seconds, burning whatever it strikes. The damage build, where the Familiar Tome is the healing one.",
         f=(14, 2, 22), dmg=14, hs=18, poise=1, push=(20, 6), status="burning",
         proj=dict(motion="seek", familiar="wisp", speed=300, lifetime=420, radius=16, spawn=20, seek=400, hits=9,
                   interval=40), motion="tome_raise", look="sacred"),
    # --- Special, capstone ---
    # --- Supers ---
    dict(id="owl_parliament_court", name="Court of Owls", cat="super", type="magic", req=dict(int=30),
         desc="The court of owls is in session: two starlight owls hunt for nine seconds.",
         f=(14, 2, 26), dmg=10, hs=22, push=(20, 6), status="slowed",
         proj=dict(motion="seek", familiar="owl", speed=340, lifetime=540, radius=16, spawn=20, seek=440,
                   count=2, hits=14, interval=36), motion="sky_hop", look="arcane"),
    dict(id="hymn_of_dawn", name="Hymn of Dawn", cat="super", type="holy", req=dict(spirit=24),
         desc="Sings the dawn hymn: a burst of morning light around you that burns foes and mends you greatly.",
         f=(14, 4, 26), dmg=30, hs=30, area=130, push=(90, 12), status="burning", heal=30, inv=(0, 18),
         motion="pray", look="holy", shape="nova"),
    dict(id="bullet_hell", name="Bullet Hell", cat="super", type="magic", req=dict(int=50),
         desc="A spell card declaration: a storm of glyph bullets fills the space ahead for three seconds.",
         f=(12, 2, 26), dmg=8, hs=20, push=(20, 6),
         proj=dict(speed=0, lifetime=180, radius=120, spawn=160, hits=16, interval=10), motion="verse_unfurl",
         look="arcane", shape="glyph"),
    dict(id="last_rites", name="Last Rites", cat="super", type="holy", req=dict(spirit=57),
         desc="Reads the last rites over the nearest enemy: a column of light falls on them, burning long, and mends you and every ally near.",
         f=(18, 2, 28), dmg=60, hs=36, push=(-20, 6), status="burning", heal=20, heal_r=150,
         proj=dict(speed=0, lifetime=120, radius=80, spawn=240, hits=5, interval=24), motion="sky",
         look="holy", shape="holy_light"),
    dict(id="apocrypha", name="Apocrypha", cat="ultimate", type="holy", req=dict(int=60, spirit=60),
         desc="Reads the forbidden gospel: wings of light and glyph fill the area ahead, burning foes and mending you as they burn.",
         f=(14, 2, 28), dmg=14, hs=30, push=(30, 6), status="burning", heal=6,
         proj=dict(speed=0, lifetime=240, radius=140, spawn=180, hits=10, interval=24), motion="tome_raise",
         look="sacred", shape="holy_light"),
    # --- Ultimates ---
]
