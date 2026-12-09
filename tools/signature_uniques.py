"""The signature Uniques (decided 2026-12-09, numbers Proposed; docs/design/weapon-customization.md, "Signature Uniques"):
each of 16 weapon families has one default Unique with a rule of its own. This table is the one place their numbers live:
tools/gen_signature_uniques.py writes the files from it, tools/gen_weapon_moves.py leaves these families alone (their two
alternative Uniques stay as written) and tools/gen_stamina_costs.py takes the Stamina from here.

Each entry: path of the default Unique, `set` (fields to write), `drop` (fields to remove), `refs` (field -> resource path),
`stamina`, `purpose` (the Weapon Master line: "<job>: a plain sentence"), `files` (new data files: path -> text)."""

SLOWED = "res://data/statuses/slowed.tres"


def _tres(kind, script, lines, refs=()):
    head = '[gd_resource type="Resource" script_class="%s" format=3]\n\n[ext_resource type="Script" path="res://scripts/sim/%s.gd" id="1_script"]\n' % (kind, script)
    for rid, path in refs:
        head += '[ext_resource type="Resource" path="%s" id="%s"]\n' % (path, rid)
    return head + "\n[resource]\nscript = ExtResource(\"1_script\")\n" + "\n".join(lines) + "\n"


def projectile(lines, refs=()):
    return _tres("ProjectileData", "projectile_data", lines, refs)


def tile(tid, name, lines, proj_path):
    body = ['id = &"%s"' % tid, 'display_name = "%s"' % name, "kind = 0", "startup = 1", "active = 1", "recovery = 1",
            "poise = 0", "no_hitbox = true", 'projectile = ExtResource("2_projectile")'] + lines
    return _tres("ActionData", "action_data", body, [("2_projectile", proj_path)])


W = "res://data/weapons/"
SIGNATURES = {
    "greatmaul": dict(
        path="data/weapons/greatmaul/greatmaul_unique.tres", stamina=45,
        purpose="control: the crack Slows enemies standing on it for 4 seconds",
        description="The hit cracks the ground: for 4 seconds it Slows every enemy that stands on it.",
        set={"damage_percent": 300, "mnk_ahead_px": 40}, drop=[],
        refs={"after_zone": W + "greatmaul/greatmaul_crack.tres"},
        files={
            "data/weapons/greatmaul/greatmaul_crack.tres": tile("greatmaul_crack", "Crack", [], W + "greatmaul/greatmaul_crack_projectile.tres"),
            "data/weapons/greatmaul/greatmaul_crack_projectile.tres": projectile(
                ["speed = 0", "lifetime = 240", "radius = 70", "spawn_distance = 0", "max_hits = 2", "heal_interval = 30",
                 'pulse_status = ExtResource("3_status")', "pulse_who = 2"], [("3_status", SLOWED)]),
        }),
    "staff": dict(
        path="data/weapons/staff/staff_unique.tres", stamina=15,
        purpose="reach: a beam held as long as Y is held, pulsing damage for 25 Stamina a second",
        description="A beam held as long as you hold Y: it pulses damage, takes 25 Stamina a second and ends when you let go or run dry.",
        set={"startup": 22, "active": 4, "damage_percent": 34, "reach": 180, "half_width": 16, "hitstop": 2, "push_distance": 0,
             "sig_hold_stamina": 25, "sig_hold_beat": 20, "sig_hold_min": 60, "sig_hold_max": 300}, drop=["projectile", "area_radius"],
        refs={}, files={}),
    "wand": dict(
        path="data/weapons/wand/wand_unique.tres", stamina=35,
        purpose="crowd: the spark jumps to up to 4 more enemies",
        description="The spark jumps to up to 4 more enemies, a little weaker each time.",
        set={"damage_percent": 118, "chain_jump": 4, "chain_falloff": 15}, drop=[], refs={}, files={}),
    "galewing_recurve": dict(
        path="data/weapons/hunting_bow/galewing_recurve_unique.tres", stamina=40,
        purpose="reach: a long arrow that flies through every enemy in its line",
        description="A long arrow that flies through every enemy in its line.",
        set={"damage_percent": 260}, drop=[], refs={"projectile": W + "hunting_bow/galewing_piercing_arrow.tres"},
        files={"data/weapons/hunting_bow/galewing_piercing_arrow.tres": projectile(
            ["speed = 900", "lifetime = 55", "radius = 8", "spawn_distance = 24", "max_hits = 99", "pierce = true", "once_each = true"])}),
    "kestrel_knives": dict(
        path="data/weapons/kestrel_knives/kestrel_knives_unique.tres", stamina=30,
        purpose="damage over time: each hit leaves a knife in the target and every stuck knife adds 25% to the next Hurl",
        description="Each hit leaves a knife in the target (up to 3, for 8 seconds); every stuck knife adds 25% damage to the next Hurl on it.",
        set={"damage_percent": 140, "sig_knife_max": 3, "sig_knife_seconds": 8, "sig_knife_percent": 25}, drop=[], refs={}, files={}),
    "last_rite_sceptre": dict(
        path="data/weapons/last_rite_sceptre/last_rite_sceptre_unique.tres", stamina=45,
        purpose="crowd: a pillar of light for 3 seconds that hurts enemies and heals allies in it",
        description="A pillar of light stands for 3 seconds: it hurts the enemies and heals the allies who stand in it.",
        set={"damage_percent": 150, "reach": 90, "half_width": 30}, drop=["projectile", "area_radius"],
        refs={"after_zone": W + "last_rite_sceptre/last_rite_pillar.tres"},
        files={
            "data/weapons/last_rite_sceptre/last_rite_pillar.tres": tile("last_rite_pillar", "Pillar of Light", ["required_class = 3", "damage = 8"], W + "last_rite_sceptre/last_rite_pillar_projectile.tres"),
            "data/weapons/last_rite_sceptre/last_rite_pillar_projectile.tres": projectile(
                ["speed = 0", "lifetime = 180", "radius = 70", "spawn_distance = 90", "max_hits = 6", "hit_interval = 30", "heal_pulse = 10", "heal_interval = 30"]),
        }),
    "penitent_lash": dict(
        path="data/weapons/penitent_lash/penitent_lash_unique.tres", stamina=35,
        purpose="damage over time: half the damage dealt heals the most hurt ally in range",
        description="Half the damage it deals heals the most hurt ally within range (you, when nobody is hurt more).",
        set={"damage_percent": 225, "sig_scourge_percent": 50, "sig_scourge_range": 260}, drop=[], refs={}, files={}),
    "colosseum_halberd": dict(
        path="data/weapons/colosseum_halberd/colosseum_halberd_unique.tres", stamina=40,
        purpose="control: skewers the first enemy it hits and drags it along the sweep",
        description="Skewers the first enemy it hits and drags it along the sweep to its end (never a boss).",
        set={"startup": 20, "active": 16, "recovery": 30, "damage_percent": 240, "reach": 100, "half_width": 30, "move_distance": 120, "move_start": 20, "move_frames": 16,
             "carry_count": 1}, drop=["projectile"], refs={}, files={}),
    "dawnbreaker": dict(
        path="data/weapons/dawnbreaker/dawnbreaker_unique.tres", stamina=45,
        purpose="crowd: a cleave that leaves a line of holy fire on the ground for 4 seconds",
        description="A cleave that leaves a line of holy fire on the ground for 4 seconds: enemies on it burn.",
        set={"damage_percent": 290, "reach": 80, "half_width": 44, "cone_percent": 100, "line_zone_count": 4, "line_zone_spacing": 64},
        drop=["area_radius"], refs={"line_zone": W + "dawnbreaker/dawnbreaker_fire.tres"},
        files={
            "data/weapons/dawnbreaker/dawnbreaker_fire.tres": tile("dawnbreaker_fire", "Holy Fire", ["required_class = 3", "damage = 4"], W + "dawnbreaker/dawnbreaker_fire_projectile.tres"),
            "data/weapons/dawnbreaker/dawnbreaker_fire_projectile.tres": projectile(
                ["speed = 0", "lifetime = 240", "radius = 36", "spawn_distance = 0", "max_hits = 8", "hit_interval = 30"]),
        }),
    "elderthorn_spear": dict(
        path="data/weapons/spear/elderthorn_spear_unique.tres", stamina=40,
        purpose="mobility: charges through enemies and Roots the last one it reaches for 2 seconds",
        description="Charges through enemies and Roots the last one it reaches for 2 seconds (never a boss).",
        set={"startup": 14, "active": 18, "recovery": 30, "damage_percent": 240, "move_distance": 220, "move_start": 14, "move_frames": 18,
             "pass_through": "true"}, drop=["stop_in_range"],
        refs={"sig_root_last": "res://data/statuses/pinned.tres"},
        files={"data/statuses/pinned.tres": _tres("BuffData", "buff_data", ['id = &"pinned"', 'display_name = "Pinned"', "duration = 120", "rooted = true"])}),
    "gloamfrost_spellblade": dict(
        path="data/weapons/gloamfrost_spellblade/gloamfrost_spellblade_unique.tres", stamina=40,
        purpose="mobility: appears behind the nearest enemy in range and cuts",
        description="Appears behind the nearest enemy in range and cuts.",
        set={"display_name": '"Blink Slash"', "startup": 16, "active": 4, "recovery": 24, "damage_percent": 150, "reach": 100, "half_width": 24,
             "sig_blink_range": 220, "invulnerable_from": 0, "invulnerable_frames": 8, "area_radius": 0}, drop=["projectile"], refs={}, files={}),
    "rimeblood_kris": dict(
        path="data/weapons/rimeblood_kris/rimeblood_kris_unique.tres", stamina=35,
        purpose="single target: double damage when the target faces away from you",
        description="Double damage when the target faces away from you (a back hit, by facing).",
        set={"damage_percent": 230, "sig_back_percent": 100}, drop=[], refs={}, files={}),
    "codex_of_ages": dict(
        path="data/weapons/codex_of_ages/codex_of_ages_unique.tres", stamina=45,
        purpose="crowd: opens a circle of pages for 4 seconds that cuts the damage allies in it take by 30%",
        description="Opens a circle of pages on the ground for 4 seconds: allies inside take 30% less damage.",
        set={"damage_percent": 190}, drop=[], refs={"after_zone": W + "codex_of_ages/codex_pages.tres"},
        files={
            "data/weapons/codex_of_ages/codex_pages.tres": tile("codex_pages", "Circle of Pages", [], W + "codex_of_ages/codex_pages_projectile.tres"),
            "data/weapons/codex_of_ages/codex_pages_projectile.tres": projectile(
                ["speed = 0", "lifetime = 240", "radius = 100", "spawn_distance = 0", "max_hits = 2", "guard_percent = 30"]),
        }),
    "litany_scroll": dict(
        path="data/weapons/litany_scroll/litany_scroll_unique.tres", stamina=15,
        purpose="reach: hold Y to add a verse a second (up to 3, 15 Stamina each); the ray is 60% stronger per verse",
        description="Hold Y: every second adds a verse (up to 3, 15 Stamina each); let go and one ray flies, 60% stronger for each verse.",
        set={"startup": 24, "active": 6, "damage_percent": 70, "rehit_interval": 0, "sig_verse_ticks": 60, "sig_verse_max": 3,
             "sig_verse_stamina": 15, "sig_verse_percent": 60, "sig_hold_min": 120, "sig_hold_max": 180}, drop=["area_radius"], refs={}, files={}),
    "dawnfist_wraps": dict(
        path="data/weapons/dawnfist_wraps/dawnfist_wraps_unique.tres", stamina=10,
        purpose="single target: keeps punching as long as Y is held, for 25 Stamina a second",
        description="Keeps punching as long as you hold Y, for 25 Stamina a second.",
        set={"startup": 7, "active": 4, "damage_percent": 25, "reach": 24, "half_width": 24, "hitstop": 2, "push_distance": 0, "rehit_interval": 0,
             "sig_hold_stamina": 25, "sig_hold_beat": 9, "sig_hold_min": 60, "sig_hold_max": 300}, drop=["projectile"], refs={}, files={}),
    "windreaper": dict(
        path="data/weapons/windreaper/windreaper_unique.tres", stamina=40,
        purpose="control: pulls every enemy in a wide ring around you in to you",
        description="Pulls every enemy in a wide ring round you in to you (never a boss).",
        set={"damage_percent": 190, "area_radius": 130, "reach": 0, "half_width": 0, "cone_percent": -1, "drag_px": 160, "move_distance": 0, "move_start": 0, "move_frames": 1},
        drop=["projectile"], refs={}, files={}),
}

# The alternative Unique that was called Blink Slash is now the default's name: it keeps its rule and takes another name.
RENAMES = {"data/weapons/gloamfrost_spellblade/gloamfrost_spellblade_unique_lunge.tres": "Gloam Dash"}

# Effect looks of the new ground zones: id -> (element, projectile shape).
LOOKS = {
    "greatmaul_crack": ("blunt", "thorns"),
    "last_rite_pillar": ("holy", "pillar"),
    "dawnbreaker_fire": ("holy", "flames"),
    "codex_pages": ("arcane", "rune"),
}
# Reach looks of the held beam and flurry.
REACH_LOOKS = {"staff_unique": "wave"}
MELEE_LOOKS = {"dawnfist_wraps_unique": "fist"}

# The four shield families (Bundle S4, 2026-12-09): all three of their Uniques are in tools/signature_picks.py (slots 0 to 2).
SHIELD_FAMILIES = ["war_hammer", "bloodsand_axe", "censer_flail", "thornroot_cudgel"]
SIGNATURE_FAMILIES = list(SIGNATURES) + SHIELD_FAMILIES


def stamina_costs():
    """{path from the root: Stamina} of every default signature Unique."""
    from signature_picks import stamina_costs as picks  # the second and third Uniques (2026-12-09)
    return {**{s["path"]: s["stamina"] for s in SIGNATURES.values()}, **picks()}
