"""The Crusader's Skill pool (Strength / Spirit; Melee, Holy and Neutral; see tools/gen_skill_pools.py).

Class identity (docs/design/class-identity.md, 2026-10-31): the holy juggernaut.
Strength Skills are Melee (flail and morning star blows) and may carry
**Hyperarmor**; Spirit Skills are Holy (sacred fire, auras, consecrated ground)
and may carry **Heal**. About two in five lean to each side and need only its
stat (the stat-weighted raffle skews the offers toward what you invest in); a
few balanced ones need both and may carry both uniques. Inspired by holy
knights and anime paladins: flaming flails, burning halos, an unstoppable march
of faith. Statuses: Burning, Staggered, Rooted. Every number is **Proposed**.
"""

SKILLS = [
    # --- Specials, tier I: early picks ---
    dict(id="iron_march", name="Pilgrim's March", cat="special", type="melee", req=dict(str=6),
         desc="Marches forward behind the flail, Hyperarmored, and smashes whoever stands in the way.",
         f=(12, 10, 22), dmg=90, hs=26, poise=1, reach=40, hw=30, move=(120, 6, 12), push=(50, 10),
         hyper=50, motion="mace_strike", look="blunt", shape="crash"),
    dict(id="ember_censer", name="Ember Censer", cat="special", type="holy", req=dict(spirit=6),
         desc="Swings the censer and flings burning embers that set the enemy alight.",
         f=(12, 2, 20), dmg=12, hs=22, poise=0, push=(20, 6), status="burning",
         proj=dict(speed=380, lifetime=40, radius=16, spawn=28, hits=2, interval=8), motion="whip_sweep",
         look="fire", shape="fireball"),
    dict(id="penitent_prayer", name="Penitent Prayer", cat="special", type="holy", req=dict(spirit=12), mana=25, stam=10,
         desc="A short prayer between blows that heals you.",
         f=(12, 4, 14), no_hitbox=True, heal=14, motion="pray", look="holy"),
    dict(id="chain_snap", name="Smiting Chain", cat="special", type="melee", req=dict(str=12),
         desc="Snaps the flail's chain out at mid range and yanks the enemy into reach.",
         f=(10, 4, 20), dmg=70, hs=28, poise=0, reach=90, hw=16, push=(-60, 10), motion="whip_crack",
         look="blunt"),
    # --- Specials, tier II ---
    dict(id="burning_ground", name="Consecration", cat="special", type="holy", req=dict(spirit=24),
         desc="Consecrates the ground around you for four seconds: enemies on it burn and must attack you, allies on it are mended, and you stand on it with hyperarmor.",
         f=(14, 2, 22), dmg=5, hs=16, poise=0, push=(10, 4), status="burning", taunt=180,
         proj=dict(speed=0, lifetime=240, radius=80, spawn=0, hits=8, interval=30, heal=8, heal_every=60, hyper=40),
         motion="pray_kneel",
         look="fire", shape="flames"),
    dict(id="morning_star_crush", name="Hallowed Crush", cat="special", type="melee", req=dict(str=30),
         desc="Steps in with a two-handed overhead crush, Hyperarmored, that staggers everything under it.",
         f=(16, 4, 26), dmg=220, hs=34, poise=1, area=80, move=(48, 2, 10), push=(40, 10), status="staggered", hyper=50,
         motion="star_smite", look="blunt", shape="quake"),
    dict(id="blessed_armor", name="Blessed Armor", cat="special", type="holy", req=dict(spirit=30), mana=30, stam=10,
         desc="Your armor glows: a heal, then steadier footing and cheaper costs for a while.",
         f=(10, 4, 14), no_hitbox=True, heal=10,
         self_buff=dict(id="blessed_armor", name="Blessed Armor", duration=480, poise=2, cost=85),
         motion="pray", look="holy"),
    dict(id="judgment_smite", name="Judgment Smite", cat="special", type="holy", req=dict(spirit=30),
         desc="A pillar of holy fire on the nearest enemy that pins them (Rooted).",
         f=(18, 2, 24), dmg=26, hs=30, poise=1, push=(0, 1), status="rooted",
         proj=dict(speed=0, lifetime=12, radius=36, spawn=220), motion="smite", look="holy", shape="pillar"),
    dict(id="crusaders_charge", name="Crusader's Charge", cat="special", type="melee", req=dict(str=30),
         desc="A long Hyperarmored charge that tramples through the line, leaving a trail of holy fire.",
         f=(14, 18, 24), dmg=90, hs=26, poise=1, reach=28, hw=34, move=(240, 10, 18), through=True,
         push=(50, 10), hyper=50, motion="shoulder_charge", look="fire",
         trail=dict(every=6, tile=dict(type="holy", dmg=6, hs=16, push=(10, 4), status="burning",
                                       proj=dict(speed=0, lifetime=150, radius=24, spawn=0, hits=4, interval=36),
                                       shape="flames"))),
    # --- Specials, tier III ---
    dict(id="hammer_of_faith", name="Hammer of Faith", cat="special", type="melee", req=dict(str=50),
         desc="Leaps and brings the morning star down far ahead, Hyperarmored, a crater that staggers everyone.",
         f=(22, 4, 28), dmg=240, hs=36, poise=2, area=90, move=(200, 2, 20), push=(60, 12),
         status="staggered", hyper=50, motion="star_smite", look="blunt", shape="quake"),
    dict(id="vow_of_the_martyr", name="Vow of the Martyr", cat="special", type="melee", req=dict(str=48, spirit=36),
         desc="Takes the blow and answers it: a Hyperarmored stance that heals you and ends in a crushing swing.",
         f=(4, 24, 0), dmg=20, hs=24, area=50, push=(20, 6), hyper=60, heal=16, motion="breathe", look="holy",
         shape="holy_light",
         next=dict(suffix="answer", name="Vow of the Martyr Answer", f=(6, 4, 24), dmg=200, hs=36, reach=60,
                   hw=34, push=(80, 12), status="burning", motion="mace_strike", shape="crash")),
    # --- Specials, tier IV ---
    # --- Special, capstone ---
    dict(id="avatar_of_dawn", name="Avatar of Dawn", cat="special", type="holy", req=dict(str=54, spirit=60), mana=55, stam=20,
         desc="Wings of fire open: you are healed, Hyperarmored, and a burst of holy flame throws every enemy back.",
         f=(16, 4, 28), dmg=24, hs=34, poise=2, area=150, push=(120, 14), status="burning", heal=30, hyper=50,
         motion="raise_plant", look="fire", shape="holy_light"),
    # --- Supers ---
    dict(id="holy_crusade", name="Holy Crusade", cat="super", type="melee", req=dict(str=24),
         desc="A march across the arena, each step a blow that crushes the line.",
         f=(10, 36, 26), dmg=60, hs=30, reach=50, hw=40, rehit=8, move=(280, 8, 36), push=(40, 8),
         status="staggered", motion="mace_strike", look="holy", shape="crash"),
    dict(id="sacred_flames", name="Sacred Flames", cat="super", type="holy", req=dict(spirit=30),
         desc="A wide circle of sacred fire around you for five seconds that heals you and burns every enemy in it.",
         f=(12, 2, 26), dmg=8, hs=20, push=(10, 4), status="burning", heal=20,
         proj=dict(speed=0, lifetime=300, radius=130, spawn=0, hits=10, interval=30), motion="pray_kneel",
         look="fire", shape="flames"),
    dict(id="seraphs_wrath", name="Seraph's Wrath", cat="super", type="holy", req=dict(spirit=50),
         desc="Calls six pillars of holy fire around the nearest enemy, one after another.",
         f=(16, 2, 28), dmg=14, hs=30, push=(20, 6), status="burning",
         proj=dict(speed=0, lifetime=120, radius=100, spawn=260, hits=6, interval=20), motion="smite",
         look="holy", shape="pillar"),
    dict(id="templar_storm", name="Templar Storm", cat="super", type="melee", req=dict(str=61),
         desc="A storm of flail blows on one enemy, the last one blasting them off the screen.",
         f=(6, 30, 0), dmg=50, hs=34, reach=60, hw=36, rehit=5, push=(0, 1), motion="mace_strike",
         look="blunt",
         next=dict(suffix="blast", name="Templar Storm Blast", f=(8, 4, 28), dmg=300, hs=50, reach=60, hw=40,
                   push=(200, 18), status="staggered", motion="star_smite", shape="crash")),
    # --- Ultimates ---
    dict(id="last_crusade", name="The Last Crusade", cat="ultimate", type="melee", req=dict(str=61, spirit=61),
         desc="Heaven and steel: healed, you smash the earth in a cross of holy fire that erases everything around.",
         f=(10, 4, 30), dmg=500, hs=60, area=180, push=(240, 20), status="burning", heal=80,
         motion="star_smite", look="fire", shape="quake"),
]
