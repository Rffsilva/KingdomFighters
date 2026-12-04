"""The picture of each Skill tree node (docs/design/skill-upgrades.md "Node icons").

A node has no art of its own: `icon_of` picks the glyph of what it does from
its effect keys, as "<folder>/<file>" under art/icons/ (nodes/ = the tree's own
glyphs, tools/lowpoly/node_glyphs.py; cards/ = the star chart axes; status/ =
the status it puts on; skills/ = an effect shape). A node may name its own with
`"icon"` in the hand data. `assign` gives a whole tree its icons and keeps the
three capstones of one tree apart: a capstone never shares its picture with a
sibling. tools/gen_skill_trees.py calls it; the game reads `icon` (TreeIcons).
"""
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
STATUS_KEYS = ("swap_status", "set_status", "line_status", "trail_status", "trap_status", "expire_status",
               "self_status", "companion_status", "buff_hit_status", "core_status", "first_status", "last_status")

# Capstones: the first rule whose pattern matches one of the node's effect keys wins; every later
# match is a fallback when a sibling already took the picture. Order = how much the mechanic
# changes the Skill (what it becomes first, what it costs last).
CAPSTONE_RULES = [
    ("nodes/instant", r"^(instant|snap_next|no_cooldown)$"),
    ("nodes/slow", r"^(cast_time|cast|startup|channel_|held_bonus|wind$)"),
    ("nodes/trap", r"^(trap_|net_|pit$|pen)"),
    ("nodes/summon", r"(shade|companion|familiar|wolves|legion|swarm|pack_size|chimera|asn_beast|asn_copy|mirror|clr_angel|"
                     r"mnk_dragon|giant|sch_twin|sch_nurse|sch_jury|games)"),
    ("nodes/wall", r"^(line_|wall|clr_wall|rift_ring|six_sides|ring$|banner|line_blocks|roots_trees|sch_shelter|mnk_gate)"),
    ("nodes/blink", r"^(asn_at|asn_tail_at|asn_links_at|leap_to|at_ally|cru_leap_ally|leap_ally|place|asn_swap|mnk_step|"
                    r"step_back|unseen|blur|asn_ride|hop|dive|mnk_vault)"),
    ("nodes/echo", r"^(echo_|again|twin|encore|reruns|rerun_|returns|returning|extra_hits|dance|mnk_twice|asn_rehit|"
                   r"rehit|mnk_rebirth|charges|bars|loop_mana|sch_canon|sch_verses|waves|wave$)"),
    ("nodes/many", r"^(shots|volley|count$|shot_ring|hail|mnk_rain|max_targets|spread_strikes|clr_feathers|juggle)"),
    ("nodes/split", r"^(shot_fan|shot_split|split|spread|flank|around|circle|along|dash_along|asn_cut|asn_tail_cut)"),
    ("nodes/pierce", r"^(pierce|pass_through|skewer|asn_pass|path_|trample|drift)"),
    ("skills/chain", r"^(chain_|heal_chain|bounce|mark_jump|mark_spread|glad_mark_spread|hunt_spread|splash|status_splash|"
                     r"echo_splash|mnk_chain|asn_links|tether|wall_bounce)"),
    ("nodes/pull", r"^(pull|drag|carry|trap_pull|mnk_ally_pull|lift|launch|shove)"),
    ("nodes/taunt", r"^(taunt|buff_taunt|trail_taunt|roar|thumbs|reckon|clr_verdict|opening)"),
    ("nodes/guard", r"(guard|shield|take_less|clr_ward|clr_seals|mnk_window|sch_vigil|martyr|clr_absolve|floor|mnk_lock|"
                    r"sch_unwritten|buff_health|mnk_nirvana)"),
    ("nodes/thorns", r"^(buff_thorns|venom|marked_dot|status_dot|bleed_mana|asn_blood|heal_burn|shield_burn|sch_book_burn|"
                     r"pyre|kindle|sand|mnk_flame|sch_fire_trail|sch_exorcism)"),
    ("nodes/ally", r"(ally_|heal_lowest|heal_others|share|mend|mercy|clr_gift|clr_life|mnk_life|pass_heal|kill_heal|"
                   r"blow_heal|crush_heal|low_heal|with_familiar|sch_rise|clr_carry|buff_ally|soften|haste|sch_war)"),
    ("nodes/zone", r"(zone|trail_|after_zone|mnk_dojo|mnk_tide|sch_tile|clr_daybreak|asn_focus|core_radius|mnk_orbit|"
                   r"sch_orbit|mnk_wheel|follow|walk$|sch_wander|mnk_carried)"),
    ("nodes/pulse", r"^(pulse|pulses|sch_pulse|heal_radius|area|buff_radius|mnk_grow|trail_grow|blow_more|sch_verse)"),
    ("nodes/burst", r"(burst|finish|finale|mnk_fall|mnk_full|stagger_bonus|asn_contract|asn_blade|mnk_karma|single|"
                    r"mark_single|focus_hits|asn_prey|hobble|fell|thumbs)"),
    ("nodes/mark", r"^(mark|hunt|ramp_marked|fell_marked|asn_focus|asn_look|judg)"),
    ("nodes/ramp", r"^(ramp|stalk|asn_hunt|rehit_ramp|kill_extend|lasting|trail_lasting|asn_lasting|duration|zone_long|mnk_zone_longer|"
                   r"part2_more|damage$|buff_power|blow_more|take_more|health_cost|self_root)"),
    ("nodes/carry", r"^(move|leap_percent|charge_back|chain_dash|again_back|asn_stay|self_status)"),
    ("cards/axis_knock", r"^(knock|land_burst)"),
    ("cards/axis_range", r"^(range|span)$"),
    ("nodes/form", r"^(no_|asn_no_|mnk_no_|sch_no_|clr_no_|trap_only|clr_unplant|asn_status|status$)"),
    ("nodes/cooldown", r"^(cooldown|cooldown_cut)$"),
    ("nodes/mana", r"^(mana_add|buff_spell_cost)$"),
]
# What stands in when every match is taken by a sibling.
CAPSTONE_SPARE = ["nodes/form", "nodes/burst", "nodes/ramp", "nodes/echo", "nodes/pulse"]

# Plain nodes: small steps, one star chart axis each.
PLAIN_RULES = [
    ("cards/axis_damage", r"^(damage|trail_damage|buff_power|mark_strength)$"),
    ("cards/axis_heal", r"^(heal|heal_range|heal_radius)$"),
    ("cards/axis_area", r"^(span|area|trail_span|trail_wider)$"),
    ("cards/axis_range", r"^(range)$"),
    ("cards/axis_cast", r"^(cast_time)$"),
    ("cards/axis_knock", r"^(knock)$"),
    ("nodes/carry", r"^(move)$"),
    ("nodes/cooldown", r"^(cooldown_cut)$"),
    ("nodes/mark", r"^(mark_time)$"),
    ("nodes/guard", r"^(hyperarmor|absorb|take_less|buff_poise)$"),
    ("cards/axis_duration", r"^(duration|status|buff|lasting|trail_seconds|zone_long|rift_time)$"),
    ("nodes/mana", r"^(refill)$"),
    ("cards/axis_cost", r"^(cost)$"),
]


def exists(icon):
    return os.path.exists(os.path.join(ROOT, "art/icons", icon + ".png"))


def _matches(node, rules):
    """Every icon whose rule fits `node`, best first."""
    fx = node.get("fx", {})
    out = []
    for key in STATUS_KEYS:
        icon = "status/%s" % fx.get(key, "")
        if key in fx and exists(icon):
            out.append(icon)
    for icon, pattern in rules:
        rx = re.compile(pattern)
        if icon not in out and any(rx.search(k) for k in fx):
            out.append(icon)
    return out


def icon_of(node):
    """The node's own first choice."""
    if node.get("icon"):
        return node["icon"]
    capstone = bool(node.get("capstone"))
    found = _matches(node, CAPSTONE_RULES if capstone else PLAIN_RULES)
    return found[0] if found else ("nodes/form" if capstone else "cards/axis_damage")


def assign(nodes):
    """{node id: icon} for one tree; the capstones get three different pictures."""
    out = {}
    taken = set(n["icon"] for n in nodes if n.get("capstone") and n.get("icon"))
    for n in nodes:
        if not n.get("capstone") or n.get("icon"):
            out[n["id"]] = icon_of(n)
            continue
        choices = _matches(n, CAPSTONE_RULES) + CAPSTONE_SPARE
        icon = next(c for c in choices if c not in taken)
        taken.add(icon)
        out[n["id"]] = icon
    return out
