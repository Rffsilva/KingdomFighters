"""The second and third Uniques of the signature families (decided 2026-12-09, "Three signatures per weapon", numbers
Proposed; docs/design/weapon-customization.md, "Signature Uniques"): each alternative Unique gets one rule nobody else has.
Same shape as tools/signature_uniques.py (path, set, drop, refs, stamina, purpose, files); `slot` is the move's place in
the family's move set (1 = second Unique, 2 = third), `name` its Weapon Master name. tools/gen_signature_picks.py writes
them, and tools/gen_weapon_moves.py leaves these families alone."""
from signature_uniques import _tres, projectile, tile  # noqa: F401

W = "res://data/weapons/"

PICKS = {
    "staff": [dict(
        slot=1, name="Arcane Lance", path="data/weapons/staff/staff_unique_bolt.tres", stamina=35,
        purpose="reach: the farther the target, the harder the bolt (70% point blank to 160% at the end of its flight)",
        description="The bolt's damage grows with the distance to its target: 70% point blank, 160% at the end of its flight.",
        set={"damage_percent": 148, "sig_dist_near": 70, "sig_dist_far": 160, "sig_dist_range": 300}, drop=[], refs={}, files={}),
        dict(slot=2, name="Gravity Well", path="data/weapons/staff/staff_unique_hook.tres", stamina=45,
             purpose="control: an orb that drags every enemy near it toward its centre for 3 seconds, hurting them a little",
             description="An orb on the ground for 3 seconds: it drags every enemy near it toward its centre and hurts them a little (never moves a boss).",
             set={"startup": 22, "active": 4, "recovery": 26, "damage_percent": 28, "reach": 200, "half_width": 16, "no_hitbox": "true", "push_distance": 0, "area_radius": 0, "cone_percent": -1},
             drop=[], refs={"projectile": W + "staff/staff_gravity_well_projectile.tres"},
             files={"data/weapons/staff/staff_gravity_well_projectile.tres": projectile(
                 ["speed = 0", "lifetime = 180", "radius = 95", "spawn_distance = 200", "max_hits = 9", "hit_interval = 20", "heal_interval = 20",
                  "pull_px = 22", "pull_frames = 10"])})],
    "wand": [
        dict(slot=1, name="Arc Nova", path="data/weapons/wand/wand_unique_nova.tres", stamina=35,
             purpose="space: a ring that knocks every enemy back from you",
             description="A ring of force that knocks every enemy around you back (never a boss).",
             set={"damage_percent": 143, "push_distance": 110, "push_frames": 12, "shoves": "true"}, drop=[], refs={}, files={}),
        dict(slot=2, name="Hex Bolt", path="data/weapons/wand/wand_unique_bolt.tres", stamina=30,
             purpose="reach: a hit gives 15 Mana back",
             description="A heavy bolt: a hit gives 15 Mana back.",
             set={"damage_percent": 200, "sig_mana_back": 15}, drop=[], refs={}, files={})],
    "kestrel_knives": [dict(
        slot=1, name="Knife Dance", path="data/weapons/kestrel_knives/kestrel_knives_unique_cleave.tres", stamina=35,
        purpose="crowd: knives all around; each knife that hits gives 4 Stamina back (up to 6)",
        description="Knives fly all around you: each one that hits gives 4 Stamina back, up to 6 times.",
        set={"damage_percent": 160, "area_radius": 100, "reach": 0, "half_width": 0, "cone_percent": -1, "move_distance": 0, "sig_hit_refund": 4, "sig_hit_refund_max": 6},
        drop=[], refs={}, files={}),
        dict(slot=2, name="Shadow Step", path="data/weapons/kestrel_knives/kestrel_knives_unique_lunge.tres", stamina=35,
             purpose="mobility: a thrown knife; where it hits, you and the target swap places",
             description="A thrown knife: the enemy it hits and you swap places (never a boss).",
             set={"startup": 14, "active": 2, "recovery": 24, "damage_percent": 170, "reach": 0, "half_width": 12, "move_distance": 0, "push_distance": 0,
                  "sig_swap": "true"}, drop=["stop_in_range"], refs={"projectile": W + "kestrel_knives/kestrel_shadow_knife.tres"},
             files={"data/weapons/kestrel_knives/kestrel_shadow_knife.tres": projectile(
                 ["speed = 600", "lifetime = 36", "radius = 10", "spawn_distance = 26", "max_hits = 1"])})],
    "last_rite_sceptre": [dict(
        slot=1, name="Judgment Bolt", path="data/weapons/last_rite_sceptre/last_rite_sceptre_unique_volley.tres", stamina=40,
        purpose="single target: the lower the target's Health, the harder the bolt (double at 0)",
        description="The bolt's damage grows as its target's Health drops: up to double at 0.",
        set={"damage_percent": 190, "sig_low_percent": 100}, drop=[], refs={}, files={}),
        dict(slot=2, name="Consecrate", path="data/weapons/last_rite_sceptre/last_rite_sceptre_unique_impale.tres", stamina=45,
             purpose="single target: wards the nearest ally (you when none): the next hit on them within 6 seconds deals nothing",
             description="Wards the nearest ally in range, or you if none: the next hit on them within 6 seconds deals nothing.",
             set={"startup": 24, "active": 2, "recovery": 26, "damage_percent": 0, "no_hitbox": "true", "reach": 0, "half_width": 0, "area_radius": 200,
                  "move_distance": 0, "push_distance": 0, "sig_ward_ticks": 360, "sig_ward_range": 200}, drop=["stop_in_range", "hit_status"], refs={}, files={})],
    "penitent_lash": [dict(
        slot=2, name="Judgment Crack", path="data/weapons/penitent_lash/penitent_lash_unique_impale.tres", stamina=0,
        purpose="single target: a very hard hit that costs 10% of your Health and no Stamina (not usable below that Health)",
        description="A very hard hit that costs 10% of your max Health and no Stamina; you cannot use it with less Health than that.",
        set={"damage_percent": 420, "health_cost_percent": 10, "sig_health_gate": "true"}, drop=[], refs={}, files={}),
        dict(slot=1, name="Lash Pull", path="data/weapons/penitent_lash/penitent_lash_unique_hook.tres", stamina=30,
             purpose="control: pulls the most hurt ally in front to your side; with no hurt ally, pulls an enemy",
             description="Pulls the most hurt ally in range in front to your side; with no hurt ally, it pulls an enemy instead (never a boss).",
             set={"damage_percent": 150, "push_distance": 0, "sig_pull_range": 220}, drop=[], refs={}, files={})],
    "dawnbreaker": [
        dict(slot=1, name="Sunwheel", path="data/weapons/dawnbreaker/dawnbreaker_unique_nova.tres", stamina=40,
             purpose="crowd: a spin that heals you 3% of your Health for each enemy it hits (up to 5)",
             description="A spin all around you: each enemy it hits heals you 3% of your max Health, up to 5 enemies.",
             set={"damage_percent": 190, "sig_heal_percent": 3, "sig_heal_max": 5}, drop=[], refs={}, files={}),
        dict(slot=2, name="Radiant Rush", path="data/weapons/dawnbreaker/dawnbreaker_unique_lunge.tres", stamina=35,
             purpose="control: a charge; every enemy you pass is taunted for 4 seconds",
             description="A charge: every enemy you pass is taunted for 4 seconds (it turns on you).",
             set={"startup": 14, "active": 18, "recovery": 30, "damage_percent": 200, "move_distance": 220, "move_start": 14, "move_frames": 18,
                  "pass_through": "true", "reach": 80, "sig_taunt_ticks": 240}, drop=["stop_in_range"], refs={}, files={})],
    "greatmaul": [
        dict(slot=1, name="Ground Breaker", path="data/weapons/greatmaul/greatmaul_unique_cleave.tres", stamina=40,
             purpose="crowd: hold Y to wind the swing up (2 seconds at most): the quake grows wider and harder with the hold",
             description="Hold Y to wind the swing up for up to 2 seconds: the quake it makes grows wider and hits harder the longer you hold; a tap is the small one.",
             set={"startup": 30, "active": 6, "recovery": 40, "damage_percent": 140, "area_radius": 70, "reach": 0, "half_width": 0, "cone_percent": -1,
                  "move_distance": 0, "move_start": 0, "push_distance": 40, "sig_charge": "true", "sig_charge_radius": 90, "sig_charge_percent": 120,
                  "sig_hold_min": 60, "sig_hold_max": 120}, drop=["stop_in_range"], refs={}, files={}),
        dict(slot=2, name="Titan Sweep", path="data/weapons/greatmaul/greatmaul_unique_nova.tres", stamina=40,
             purpose="crowd: a full circle; every enemy in it takes 15% more for each other enemy in it (up to 60%)",
             description="A full circle: every enemy in it takes 15% more damage for each other enemy in it, up to 60% more.",
             set={"damage_percent": 200, "area_radius": 110, "sig_crowd_percent": 15, "sig_crowd_max": 60}, drop=[], refs={}, files={})],
    "codex_of_ages": [
        dict(slot=1, name="Page Storm", path="data/weapons/codex_of_ages/codex_of_ages_unique_volley.tres", stamina=45,
             purpose="crowd: pages orbit you for 5 seconds and cut the enemies that come near",
             description="Three pages orbit you for 5 seconds and cut every enemy that comes near.",
             set={"damage_percent": 130, "reach": 90, "half_width": 40}, drop=[],
             refs={"projectile": W + "codex_of_ages/codex_page_storm.tres"},
             files={"data/weapons/codex_of_ages/codex_page_storm.tres": projectile(
                 ["motion = 1", "orbit_radius = 70", "orbit_turn = 2", "orbit_count = 3", "speed = 0", "lifetime = 300", "radius = 20",
                  "spawn_distance = 0", "max_hits = 30", "hit_interval = 20"])}),
        dict(slot=2, name="Codex Pull", path="data/weapons/codex_of_ages/codex_of_ages_unique_hook.tres", stamina=30,
             purpose="control: stops the target's cast, and a stopped cast gives the Stamina back",
             description="Stops the cast of the enemy it hits; a stopped cast gives the Stamina back.",
             set={"damage_percent": 130, "push_distance": 0, "reach": 100, "interrupts": "true", "sig_interrupt_refund": "true"}, drop=[], refs={}, files={})],
    "rimeblood_kris": [
        dict(slot=1, name="Frost Fan", path="data/weapons/rimeblood_kris/rimeblood_kris_unique_volley.tres", stamina=35,
             purpose="crowd: five blades in a fan; the closer the target, the more of them land",
             description="Five blades fly out in a fan: the closer the target stands, the more of them hit it.",
             set={"damage_percent": 200, "shots": 5, "shot_fan": "true", "shot_percent": 50}, drop=[],
             refs={"projectile": W + "rimeblood_kris/rimeblood_frost_blade.tres"},
             files={"data/weapons/rimeblood_kris/rimeblood_frost_blade.tres": projectile(
                 ["speed = 720", "lifetime = 30", "radius = 7", "spawn_distance = 26", "sibling_hits = true"])}),
        dict(slot=2, name="Shadow Lunge", path="data/weapons/rimeblood_kris/rimeblood_kris_unique_lunge.tres", stamina=35,
             purpose="mobility: a lunge; if it kills, the Stamina comes back",
             description="A lunge: if its hit kills, the Stamina it cost comes back.",
             set={"damage_percent": 400, "sig_kill_refund": "true"}, drop=[], refs={}, files={})],
    "galewing_recurve": [
        dict(slot=1, name="Rapid Shot", path="data/weapons/hunting_bow/galewing_recurve_unique_volley.tres", stamina=40,
             purpose="crowd: three arrows, one at each of the three nearest enemies in front",
             description="Three arrows, one at each of the three nearest enemies in front (all at one target when alone, each weaker).",
             set={"damage_percent": 122, "shots": 3, "shot_percent": 70}, drop=[], refs={}, files={}),
        dict(slot=2, name="Kick Away", path="data/weapons/hunting_bow/galewing_recurve_unique_repel.tres", stamina=30,
             purpose="space: knocks the enemy back and you hop back the other way",
             description="A kick that knocks the enemy back (never a boss) while you hop back the other way.",
             set={"damage_percent": 139, "shoves": "true", "sig_hop_px": 120}, drop=[], refs={}, files={})],
    "windreaper": [
        dict(slot=1, name="Gale Blade", path="data/weapons/windreaper/windreaper_unique_volley.tres", stamina=35,
             purpose="reach: a wind blade that flies out and back to you, hitting each enemy once each way",
             description="A wind blade flies out and returns to you, hitting every enemy once each way.",
             set={"damage_percent": 150}, drop=[], refs={"projectile": W + "windreaper/windreaper_gale_blade.tres"},
             files={"data/weapons/windreaper/windreaper_gale_blade.tres": projectile(
                 ["speed = 480", "lifetime = 64", "radius = 34", "spawn_distance = 30", "max_hits = 1", "pierce = true", "returns = true"])}),
        dict(slot=2, name="Reaper's Hook", path="data/weapons/windreaper/windreaper_unique_hook.tres", stamina=35,
             purpose="control: an enemy it hits that dies within 4 seconds drops a Health orb",
             description="A hook: an enemy it hits that dies within 4 seconds drops a Health orb.",
             set={"damage_percent": 150, "push_distance": 0, "reach": 118, "sig_reap_ticks": 240}, drop=[], refs={}, files={})],
    "colosseum_halberd": [
        dict(slot=1, name="Whirling Halberd", path="data/weapons/colosseum_halberd/colosseum_halberd_unique_nova.tres", stamina=15,
             purpose="crowd: spins as long as Y is held, for 25 Stamina a second, and you can walk at half speed",
             description="Spins the halberd as long as you hold Y, for 25 Stamina a second; you can walk at half speed while it spins.",
             set={"startup": 22, "active": 4, "recovery": 28, "damage_percent": 60, "hitstop": 2, "area_radius": 100, "move_distance": 0, "push_distance": 0,
                  "walk_percent": 50, "sig_hold_stamina": 25, "sig_hold_beat": 20, "sig_hold_min": 60, "sig_hold_max": 300}, drop=["stop_in_range"], refs={}, files={}),
        dict(slot=2, name="Halberd Hook", path="data/weapons/colosseum_halberd/colosseum_halberd_unique_hook.tres", stamina=40,
             purpose="control: hooks one enemy and throws it behind you; it and the enemies where it lands take damage",
             description="Hooks the first enemy it hits and throws it behind you: it and every enemy where it lands take damage (never a boss).",
             set={"damage_percent": 130, "push_distance": 0, "sig_hook_px": 140, "sig_hook_percent": 140, "sig_hook_radius": 70}, drop=[], refs={}, files={})],
    "elderthorn_spear": [
        dict(slot=1, name="Thorn Burst", path="data/weapons/spear/elderthorn_spear_unique_nova.tres", stamina=40,
             purpose="crowd: a burst of thorns; for 4 seconds every enemy that hits you takes thorn damage back",
             description="A burst of thorns: for 4 seconds every enemy that hits you takes thorn damage back.",
             set={"damage_percent": 130, "move_distance": 0, "sig_thorn_ticks": 240, "sig_thorn_percent": 70}, drop=["stop_in_range"], refs={}, files={}),
        dict(slot=2, name="Javelin", path="data/weapons/spear/elderthorn_spear_unique_volley.tres", stamina=35,
             purpose="mobility: a thrown spear that stays where it lands for 5 seconds; press Y again to leap to it for free",
             description="A thrown spear that stays where it lands for 5 seconds: press Y again in that time to leap to it for free.",
             set={"startup": 18, "active": 2, "recovery": 28, "damage_percent": 200, "reach": 0, "half_width": 12, "move_distance": 0, "push_distance": 0},
             drop=["stop_in_range"],
             refs={"projectile": W + "spear/elderthorn_javelin_projectile.tres", "sig_marker": W + "spear/elderthorn_javelin_stuck.tres",
                   "sig_follow": W + "spear/elderthorn_javelin_leap.tres"},
             files={"data/weapons/spear/elderthorn_javelin_projectile.tres": projectile(
                        ["speed = 600", "lifetime = 30", "radius = 12", "spawn_distance = 26", "max_hits = 1"]),
                    "data/weapons/spear/elderthorn_javelin_stuck_projectile.tres": projectile(
                        ["speed = 0", "lifetime = 300", "radius = 14", "spawn_distance = 0", "max_hits = 1", "marker = true"]),
                    "data/weapons/spear/elderthorn_javelin_stuck.tres": tile("elderthorn_javelin_stuck", "Stuck Spear", [], W + "spear/elderthorn_javelin_stuck_projectile.tres"),
                    "data/weapons/spear/elderthorn_javelin_leap.tres": _tres("ActionData", "action_data", [
                        'id = &"elderthorn_javelin_leap"', 'display_name = "Javelin Leap"', 'description = "Leaps to your stuck spear for free."',
                        "kind = 0", "startup = 12", "active = 1", "recovery = 10", "poise = 0", "no_hitbox = true", "cone_percent = -1", "stamina_cost = 0",
                        "sig_leap = true"])})],
    "gloamfrost_spellblade": [
        dict(slot=1, name="Frost Nova", path="data/weapons/gloamfrost_spellblade/gloamfrost_spellblade_unique_nova.tres", stamina=40,
             purpose="crowd: Chills every enemy around you; your next Combo hit on a Chilled enemy deals 60% more and ends the Chill",
             description="Chills every enemy around you: your next Combo hit on each Chilled enemy deals 60% more and ends its Chill.",
             set={"startup": 22, "active": 4, "recovery": 26, "damage_percent": 120, "area_radius": 100, "move_distance": 0, "push_distance": 0,
                  "sig_shatter_percent": 60}, drop=["stop_in_range", "hit_status"], refs={"hit_status": "res://data/statuses/chilled.tres"}, files={}),
        dict(slot=2, name="Gloam Dash", path="data/weapons/gloamfrost_spellblade/gloamfrost_spellblade_unique_lunge.tres", stamina=35,
             purpose="mobility: dashes through enemies; each one passed is cut again a moment later",
             description="A dash through enemies: each one you pass is cut again 1 second later.",
             set={"startup": 14, "active": 18, "recovery": 28, "damage_percent": 75, "move_distance": 220, "move_start": 14, "move_frames": 18,
                  "pass_through": "true", "reach": 70, "push_distance": 0, "sig_cut_ticks": 60, "sig_cut_percent": 100}, drop=["stop_in_range"], refs={}, files={})],
    "litany_scroll": [
        dict(slot=1, name="Verse of Binding", path="data/weapons/litany_scroll/litany_scroll_unique_volley.tres", stamina=40,
             purpose="control: binds the target and the nearest other enemy for 6 seconds: 40% of the damage to one also hurts the other",
             description="A ray that binds its target and the nearest other enemy for 6 seconds: 40% of the damage dealt to one also hurts the other.",
             set={"damage_percent": 160, "sig_bind_ticks": 360, "sig_bind_range": 260, "sig_bind_percent": 40}, drop=["hit_status"], refs={}, files={}),
        dict(slot=2, name="Holy Word", path="data/weapons/litany_scroll/litany_scroll_unique_impale.tres", stamina=35,
             purpose="crowd: removes Slowed, Rooted and Burning from the allies around you (you too) and heals each 4% for each",
             description="Removes Slowed, Rooted and Burning from the allies around you (you too) and heals each 4% of max Health for each effect removed; it also hurts the enemies around you.",
             set={"startup": 22, "active": 4, "recovery": 28, "damage_percent": 140, "area_radius": 130, "reach": 0, "half_width": 0, "move_distance": 0,
                  "push_distance": 0, "sig_cleanse_percent": 4}, drop=["stop_in_range"], refs={}, files={})],
    "dawnfist_wraps": [
        dict(slot=1, name="Sun Palm", path="data/weapons/dawnfist_wraps/dawnfist_wraps_unique_impale.tres", stamina=35,
             purpose="control: knocks the enemy back; if it hits a wall or another enemy, both take bonus damage",
             description="A palm that knocks the enemy back (never a boss): if it hits a wall or another enemy, they take bonus damage.",
             set={"damage_percent": 160, "shoves": "true", "push_distance": 160, "push_frames": 14, "sig_crash_percent": 100}, drop=[], refs={}, files={}),
        dict(slot=2, name="Dawn Step", path="data/weapons/dawnfist_wraps/dawnfist_wraps_unique_lunge.tres", stamina=12,
             purpose="mobility: a striking step; press Y again within 1.5 seconds to step again, up to three in a row, 12 Stamina each",
             description="A striking step: press Y again within 1.5 seconds to step again, up to three steps in a row, 12 Stamina each.",
             set={"damage_percent": 110, "sig_chain_max": 3, "sig_chain_ticks": 90}, drop=[], refs={}, files={})],
}

LOOKS = {}  # id -> (element, shape) of new zones (none yet)


def stamina_costs():
    """{path from the root: Stamina} of every signature pick."""
    return {p["path"]: p["stamina"] for picks in PICKS.values() for p in picks}
