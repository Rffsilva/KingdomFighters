extends SceneTree
## Headless tests for the combat sim. Run with:
##   godot --headless --script res://tests/test_combat_sim.gd

const CONFIG: SimConfig = preload("res://data/sim_config.tres")
const PLAYER: FighterStats = preload("res://data/fighters/player.tres")
const DUMMY: FighterStats = preload("res://data/fighters/dummy.tres")
const FISTS: WeaponData = preload("res://data/weapons/fists/fists.tres")
const SPEAR: WeaponData = preload("res://data/weapons/spear/spear.tres")
const SHIELD: WeaponData = preload("res://data/weapons/round_shield/round_shield.tres")
const BRIGAND: FighterStats = preload("res://data/fighters/brigand.tres")
const LEATHER_CHEST: ArmorData = preload("res://data/armor/leather/chest.tres")
const LEATHER_HELM: ArmorData = preload("res://data/armor/leather/helm.tres")
const IRON_HELM: ArmorData = preload("res://data/armor/standalone/brigand_chief_iron_helm.tres")
const CATALOG: TrainingCatalog = preload("res://data/training_catalog.tres")
const ROOTED: BuffData = preload("res://data/statuses/rooted.tres")
const CHILLED: BuffData = preload("res://data/statuses/chilled.tres")
const BURNING: BuffData = preload("res://data/statuses/burning.tres")
const POISONED: BuffData = preload("res://data/statuses/poisoned.tres")
const FIREBALL: ActionData = preload("res://data/specials/fireball.tres")
const DASH: ActionData = preload("res://data/specials/lightning_dash.tres")
const DRAGON_PUNCH: ActionData = preload("res://data/specials/dragon_punch.tres")
const GROUND_SLAM: ActionData = preload("res://data/specials/ground_slam.tres")
const SUPER_FIREBALL: ActionData = preload("res://data/supers/super_fireball.tres")
const BARRAGE: ActionData = preload("res://data/supers/barrage.tres")
const RAGE_GRAB: ActionData = preload("res://data/supers/rage_grab.tres")
const WHIRLWIND: ActionData = preload("res://data/supers/whirlwind.tres")
const ENRAGED: BuffData = preload("res://data/supers/enraged.tres")
const THUNDER_GOD: ActionData = preload("res://data/supers/thunder_god.tres")
const BARBARIAN: FighterStats = preload("res://data/presets/barbarian.tres")
const WIZARD: FighterStats = preload("res://data/presets/wizard.tres")
const WAR_HAMMER: WeaponData = preload("res://data/weapons/war_hammer/war_hammer.tres")
const GREATMAUL: WeaponData = preload("res://data/weapons/greatmaul/greatmaul.tres")
const WAND: WeaponData = preload("res://data/weapons/wand/wand.tres")
const CATALYST: WeaponData = preload("res://data/weapons/catalyst/catalyst.tres")
const SEAL: WeaponData = preload("res://data/weapons/sunward_seal/sunward_seal.tres")
## The Throwing Weapons, one per kind: each has the improved parry.
const THROWING_WEAPONS: Array[WeaponData] = [
	preload("res://data/weapons/kestrel_knives/kestrel_knives.tres"),
	preload("res://data/weapons/ironleaf_shuriken/ironleaf_shuriken.tres"),
	preload("res://data/weapons/moonring_chakram/moonring_chakram.tres"),
	preload("res://data/weapons/nightfang_kunai/nightfang_kunai.tres"),
]
## The parry the improved and magic parries were made from (2026-10-21):
## the Throwing Weapons' 3 / 9 / 7 and the Catalyst's 3 / 9 / 6.
const THROWING_PARRY_BEFORE := [3, 9, 7]
const CATALYST_PARRY_BEFORE := [3, 9, 6]
const BLINK: ActionData = preload("res://data/specials/blink.tres")
const WAR_CRY: ActionData = preload("res://data/specials/war_cry.tres")
const BONE_CRUSHER: ActionData = preload("res://data/supers/bone_crusher.tres")
const ARCANE_BARRAGE: ActionData = preload("res://data/supers/arcane_barrage.tres")
const SINGULARITY: ActionData = preload("res://data/supers/singularity.tres")
const TITANS_WRATH: ActionData = preload("res://data/supers/titans_wrath.tres")

var _failures: Array[String] = []
var _current := ""

## Damage of one hit of `a` before stats and armor: an attack's percent of
## the weapon that has it (or of `w`, by default Fists for Melee Skills and
## the Bow for Ranged ones); a spell's or Neutral Skill's own damage.
## Damage over time dealt in these events.
func _dot(events: Array[Dictionary]) -> int:
	var total := 0
	for e in events:
		if e.type == "dot":
			total += e.damage
	return total


func _dmg(a: ActionData, w: WeaponData = null) -> int:
	if w == null:
		for weapon in [FISTS, SPEAR, SHIELD, WAR_HAMMER, GREATMAUL, WAND, CATALYST, STAFF, MACE, BOW,
				BRIGAND.weapon, DUMMY.weapon]:
			if weapon.has_move(a):
				return weapon.attack_damage(a)
	if a.required_class == ActionData.WeaponClass.MELEE:
		return (w if w else FISTS).attack_damage(a)
	if a.required_class == ActionData.WeaponClass.RANGED:
		return (w if w else BOW).attack_damage(a)
	return a.damage



func _init() -> void:
	var tests: Array[Callable] = [
		test_unarmed_fighter_uses_fists,
		test_light_attack_hits_on_first_active_frame,
		test_parry_negates_damage_and_causes_blockstun,
		test_dodge_active_frames_are_invulnerable,
		test_dodge_is_invulnerable_from_first_frame,
		test_action_needs_full_stamina_cost,
		test_skill_slots_show_what_can_be_used,
		test_stamina_regen_pauses_during_stamina_actions,
		test_dodge_cancel_on_hit,
		test_no_dodge_cancel_on_whiff,
		test_input_buffer_starts_action_when_free,
		test_dodge_has_longer_buffer,
		test_gatling_light_into_medium_on_hit,
		test_full_gatling_is_a_true_combo,
		test_hitstop_freezes_both_fighters,
		test_cancel_pressed_on_last_freeze_frame,
		test_no_freeze_for_defender_that_does_not_flinch,
		test_gatling_needs_contact,
		test_gatling_works_on_block,
		test_gatling_only_goes_up,
		test_gatling_only_during_active_frames,
		test_chain_continues_in_the_window_after_the_active_frames,
		test_a_light_cancels_into_a_special_on_hit,
		test_the_cone_reaches_off_axis_targets,
		test_gatling_keeps_first_hit_poise,
		test_elite_does_not_flinch_from_light_attack,
		test_simultaneous_hits_trade,
		test_same_inputs_give_same_result,
		test_parry_immunity_lets_you_counter,
		test_parry_immunity_lasts_set_frames_after_blockstun,
		test_no_parry_immunity_during_blockstun,
		test_parry_counter_in_the_window,
		test_parry_counter_window_closes,
		test_parry_counter_is_the_normal_only,
		test_repeated_light_climbs_the_gatling,
		test_repeated_medium_gives_heavy,
		test_repeated_light_on_whiff_stays_light,
		test_other_attack_button_does_not_cancel,
		test_other_attack_button_links_after_recovery,
		test_heavy_links_into_light_at_point_blank,
		test_combo_counter_counts_hits_in_hitstun,
		test_combo_counter_resets_when_hitstun_ends,
		test_hook_steps_forward,
		test_dodge_travels_its_distance,
		test_hit_pushes_back_flinching_target,
		test_heavy_pulls_target_in,
		test_no_push_on_parry,
		test_no_push_without_flinch,
		test_chain_and_link_combo_from_max_light_range,
		test_armor_defense_reduces_damage,
		test_leather_set_stats,
		test_brigand_chief_iron_helm_stats,
		test_iron_helm_reduces_damage,
		test_training_catalog_follows_design_rules,
		test_skill_review_crowd_control,
		test_special_buttons_start_specials_and_cost_mana,
		test_special_needs_mana,
		test_weapon_hits_restore_mana_special_hits_dont,
		test_fireball_flies_and_hits_with_light_poise,
		test_fireball_can_be_parried,
		test_fireball_passes_through_a_dodge,
		test_lightning_dash_passes_through_and_hits,
		test_lightning_dash_links_into_light_when_spaced,
		test_dragon_punch_invulnerable_during_startup,
		test_dragon_punch_knocks_back_hard_and_is_punishable,
		test_heavy_cancels_into_special_on_contact,
		test_no_special_cancel_on_whiff,
		test_projectile_heavy_cancels_into_skills_on_contact,
		test_no_projectile_heavy_cancel_on_whiff,
		test_ground_slam_costs_mana_only,
		test_ground_slam_leaps_forward_before_hitting,
		test_ground_slam_hits_hard_at_its_range,
		test_ground_slam_hits_wide,
		test_ground_slam_is_punishable_on_parry,
		test_heavy_cancels_into_ground_slam_combo,
		test_infinite_stamina_and_mana,
		test_super_gauge_fills_from_attacks_and_specials,
		test_average_round_builds_three_to_four_bars,
		test_low_levels_build_super_gauge_faster,
		test_super_needs_a_bar_and_costs_no_stamina,
		test_super_fireball_is_a_multi_hit_beam,
		test_supers_invulnerable_during_startup,
		test_barrage_ends_in_a_finisher_with_pushback,
		test_super_keeps_its_own_poise_in_a_chain,
		test_super_replaces_an_action_in_its_startup,
		test_dodge_cancels_into_super_at_any_point,
		test_whirlwind_needs_a_bar_and_costs_no_stamina,
		test_whirlwind_invulnerable_during_startup,
		test_whirlwind_spins_through_with_several_hits,
		test_whirlwind_is_not_minus_on_hit,
		test_whirlwind_combos_after_a_heavy,
		test_ultimate_needs_two_bars_and_cancels_anything,
		test_ultimate_grab_pulls_in_and_enrages_on_contact,
		test_ultimate_whiff_does_not_enrage,
		test_heavy_follows_up_after_the_grab,
		test_enraged_cuts_costs_and_adds_poise,
		test_every_buff_is_on_a_tier,
		test_a_refill_tier_refills_its_share,
		test_thunder_god_needs_two_bars_and_cancels_anything,
		test_thunder_god_hits_all_around_the_user,
		test_thunder_god_invulnerable_through_startup_and_active,
		test_thunder_god_makes_a_boss_flinch,
		test_thunder_god_buffs_the_user_hit_or_miss,
		test_thunder_buff_speeds_up_movement,
		test_thunder_buff_speeds_up_sf_and_rf_not_af,
		test_thunder_buff_keeps_movement_distance,
		test_thunder_buff_adds_lightning_damage_to_hits,
		test_ai_ends_a_heavy_with_a_super,
		test_ai_ultimate_then_heavy_follow_up,
		test_ai_super_reversal,
		test_ai_ranged_super,
		test_ai_no_supers_without_gauge,
		test_light_turns_to_a_close_opponent,
		test_light_keeps_its_direction_without_a_close_opponent,
		test_every_attack_and_skill_auto_faces,
		test_auto_face_picks_the_target_nearest_the_held_direction,
		test_defeated_fighter_cannot_act_or_be_hit,
		test_ai_closes_in_and_attacks_within_reach,
		test_ai_fires_a_projectile_attack_from_range,
		test_ai_uses_an_area_attack_within_its_circle,
		test_ai_waits_between_attacks,
		test_ai_parries_an_attack_it_can_react_to,
		test_ai_parries_a_projectile_it_sees_coming,
		test_root_stops_walking_then_immunity,
		test_slow_cuts_movement_and_attack_speed,
		test_damage_over_time_has_no_hitstun,
		test_damage_over_time_can_ko,
		test_status_effects_shorter_on_higher_ranks,
		test_ai_cancels_a_heavy_into_a_special,
		test_ai_links_after_a_heavy,
		test_ai_lines_up_before_shooting,
		test_ai_cannot_react_to_a_fast_attack,
		test_ai_dodges_an_attack_it_can_react_to,
		test_ai_punishes_a_whiff,
		test_ai_backs_off_when_low_on_stamina,
		test_ai_gatlings_on_contact,
		test_dash_attack_skips_the_medium_startup,
		test_dash_attack_only_in_the_dodge_end,
		test_dash_attack_is_buffered_into_the_window,
		test_dash_attack_skips_the_medium_step,
		test_dash_attack_starts_a_gatling,
		test_ai_dashes_in_with_a_dash_attack,
		test_ai_dash_attacks_out_of_a_sidestep,
		test_ai_follows_stamina_rules,
		test_ai_match_is_deterministic,
		test_spear_is_two_handed_with_long_reach,
		test_spear_hits_at_max_reach_and_misses_past_it,
		test_step_in_attack_closes_the_gap_only_as_far_as_needed,
		test_every_weapon_attack_reaches_its_range,
		test_projectile_ends_at_the_target_after_its_melee_hit,
		test_every_weapon_attack_follows_the_attack_design,
		test_spear_full_gatling_is_a_true_combo_from_max_light_range,
		test_off_hand_gives_medium_and_defense,
		test_off_hand_medium_comes_out,
		test_tapped_block_lasts_its_af_then_rf,
		test_held_block_stays_up_then_rf,
		test_block_drains_stamina_and_drops_at_zero,
		test_block_stops_hits_from_the_front,
		test_block_does_not_stop_hits_from_behind,
		test_shield_block_does_not_parry,
		test_improved_parry_frames,
		test_improved_parry_catches_earlier,
		test_magic_parry_frames,
		test_magic_parry_recovers_fast,
		test_parry_counter_out_of_improved_and_magic_parries,
		test_holy_block_is_the_shield_block,
		test_holy_counter_in_the_window,
		test_can_turn_but_not_move_while_blocking,
		test_block_resumes_after_blockstun_when_held,
		test_letting_go_in_blockstun_goes_to_rf,
		test_guard_counter_in_the_window,
		test_guard_counter_window_closes,
		test_block_dash_in_the_window,
		test_guard_counter_needs_a_blocked_hit,
		test_guard_counter_gatlings_into_the_heavy,
		test_sword_and_shield_gatling_is_a_true_combo,
		test_weapon_swap_switches_sets_on_its_first_af,
		test_weapon_swap_replaces_an_action_in_its_sf,
		test_weapon_swap_does_not_cancel_after_sf,
		test_class_skill_needs_a_weapon_of_its_class,
		test_fists_count_as_a_melee_weapon,
		test_either_hand_gives_its_class,
		test_two_handed_weapon_ignores_the_off_hand,
		test_weapon_swap_changes_the_usable_classes,
		test_neutral_skill_works_with_any_weapon,
		test_supers_and_ultimates_need_their_class,
		test_ai_only_uses_supers_its_weapons_allow,
		test_strength_scales_melee_damage,
		test_class_skill_scales_with_its_weapon,
		test_neutral_skill_uses_its_own_scaling,
		test_one_scaling_for_every_type,
		test_dual_wielded_spells_average_both_scalings,
		test_hands_combine_by_stat_weighted_average,
		test_two_handed_weapons_get_more_scaling,
		test_weapon_attacks_deal_a_percent_of_the_weapon_damage,
		test_attack_skills_take_the_weapon_damage,
		test_power_combines_both_hands_whatever_their_types,
		test_typed_skills_scale_with_power,
		test_weapon_attacks_scale_with_power,
		test_projectile_keeps_the_scaling_it_was_fired_with,
		test_staff_full_gatling_ends_in_a_bolt,
		test_bow_point_blank_gatling_hits_with_the_melee_hitbox,
		test_every_weapon_attack_has_a_melee_hitbox,
		test_point_blank_fireball_hits_with_the_fireball,
		test_bow_shoots_arrows_that_do_not_gatling,
		test_sacred_mace_smite_hits_all_around,
		test_lunge_closes_in_and_links_into_a_light,
		test_cyclone_slash_hits_all_around,
		test_arcane_orb_hits_three_times,
		test_arcane_nova_is_a_reversal,
		test_holy_pillar_strikes_a_spot_ahead,
		test_heal_restores_scaled_health,
		test_retreating_shot_backs_off_then_fires,
		test_pinning_shot_links_into_a_quick_shot,
		test_weapon_set_2_has_its_own_skills,
		test_empty_set_2_skill_slots_use_set_1,
		test_presets_can_use_all_their_skills,
		test_barbarian_is_the_first_preset,
		test_preset_weapons_full_gatling_is_a_true_combo,
		test_catalyst_is_fully_magical_and_slow,
		test_blink_passes_through_untouchable,
		test_war_cry_shrugs_off_lights,
		test_bone_crusher_three_blows_combo,
		test_arcane_barrage_fires_three_bolts,
		test_singularity_pulls_in_then_bursts,
		test_titans_wrath_buffs_the_user_hit_or_miss,
		test_diminishing_returns,
		test_levels_raise_resources,
		test_levels_stop_at_max_level,
		test_intelligence_and_endurance_raise_resources,
		test_strength_bonus_is_melee_only,
		test_precision_cuts_stamina_and_extends_dodge_iframes,
		test_spirit_raises_the_super_gauge,
		test_dexterity_speeds_up_moves_and_movement,
		test_armor_works_without_requirements,
		test_barrier_soaks_pokes_and_breaks,
		test_barrier_refills_after_a_delay,
		test_hybrid_armor_needs_both_stats,
		test_glancing_blows_stagger_part_of_a_hit,
		test_staggered_damage_ticks_ten_percent,
		test_staggered_ticks_deal_at_least_ten,
		test_staggered_ticks_hit_the_barrier_first,
		test_dealing_damage_reduces_staggered_damage,
		test_glancing_blows_skip_what_the_barrier_soaks,
		test_armor_health_and_regeneration,
		test_presets_are_level_30_builds,
		test_presets_learned_skills_work,
		test_body_skills_need_no_weapon_or_stats,
		test_body_skills_wind_and_daze,
		test_battle_cry_and_iron_body_buff_the_user,
		test_second_wind_heals,
		test_somersault_kick_is_invulnerable_as_it_starts,
		test_giant_swing_grabs_then_swings,
		test_inner_awakening_buffs_only_on_contact,
	]
	for t in tests:
		_current = t.get_method()
		t.call()
	if _failures.is_empty():
		print("All %d tests passed." % tests.size())
		quit(0)
	else:
		for f in _failures:
			printerr("FAIL ", f)
		print("%d of %d checks failed." % [_failures.size(), tests.size()])
		quit(1)


# --- Helpers ---

func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append("%s: %s" % [_current, message])


## Player at (0, 0) facing east, dummy (no AI) 50 px to the east facing west.
## The player fights with the Fists' moves, and can use Magic and Martial
## Skills (see _arm_with_fists).
func _make_sim(dummy_distance := 50, dummy_rank := FighterStats.Rank.NORMAL) -> CombatSim:
	var dummy: FighterStats = DUMMY.duplicate()
	dummy.ai_attack_interval = 0
	dummy.rank = dummy_rank
	var sim := CombatSim.new(CONFIG)
	var player: FighterStats = PLAYER.duplicate()
	_arm_with_fists(player, [ActionData.WeaponClass.MAGIC, ActionData.WeaponClass.MELEE])
	sim.add_fighter(player, Vector2i(0, 0), 0)
	sim.add_fighter(dummy, Vector2i(dummy_distance, 0), 4)
	return sim


## Player at (0, 0) facing east, Brigand `gap` px (body edge to body edge) to
## the east facing west. `setup` can change the Brigand's AI profile.
## `passive` makes it never attack or move on its own, to test its reactions.
func _make_ai_sim(gap := 40, setup := func(_p: AiProfile): pass, passive := false) -> CombatSim:
	var ai: AiProfile = BRIGAND.ai.duplicate()
	if passive:
		ai.attack_cooldown_min = 10000
		ai.attack_cooldown_max = 10000
		ai.spacing_tolerance = 1000
		ai.parry_percent = 0
		ai.dodge_percent = 0
		ai.punish_percent = 0
	setup.call(ai)
	var brigand: FighterStats = BRIGAND.duplicate()
	brigand.ai = ai
	# A Magic club as well, so it can use all its Supers (Super Fireball is Magic).
	var magic_club: WeaponData = BRIGAND.weapon.duplicate()
	magic_club.magic = true
	magic_club.melee = false
	brigand.off_hand = magic_club
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(PLAYER, Vector2i(0, 0), 0)
	sim.add_fighter(brigand, Vector2i(PLAYER.body_radius + BRIGAND.body_radius + gap, 0), 4)
	if passive:
		sim.fighters[1].ai_cooldown = ai.attack_cooldown_max
	return sim


## Fists that count as a weapon of type `cls` only: same moves and scaling.
func _fists_of_class(cls: ActionData.WeaponClass) -> WeaponData:
	var w: WeaponData = FISTS.duplicate()
	w.melee = cls == ActionData.WeaponClass.MELEE
	w.ranged = cls == ActionData.WeaponClass.RANGED
	w.magic = cls == ActionData.WeaponClass.MAGIC
	w.holy = cls == ActionData.WeaponClass.HOLY
	return w


## Puts Fists of the given classes (one or two) in the fighter's hands. Two
## Fists dual wielded give the same moves as the Fists alone, so tests of
## class Skills keep the Fists' moveset.
func _arm_with_fists(s: FighterStats, classes: Array) -> void:
	s.weapon = _fists_of_class(classes[0])
	s.off_hand = _fists_of_class(classes[1]) if classes.size() > 1 else null


func _input(button := "", dir := Facing.NONE) -> SimInput:
	var input := SimInput.new()
	input.move_dir = dir
	input.normal = button == "light"
	input.medium_attack = button == "medium"
	input.unique = button == "heavy"
	input.defense = button == "defense"
	input.dodge = button == "dodge"
	input.special_1 = button == "x"
	input.special_2 = button == "b"
	input.super_move = button == "s1"
	input.ultimate = button == "ult"
	input.weapon_swap = button == "swap"
	return input


## Steps the sim. `schedule` maps tick -> [player input, dummy input].
func _run(sim: CombatSim, ticks: int, schedule := {}) -> Array[Dictionary]:
	var all_events: Array[Dictionary] = []
	for _i in ticks:
		var inputs: Array[SimInput] = [SimInput.new(), SimInput.new()]
		if schedule.has(sim.tick):
			var entry: Array = schedule[sim.tick]
			for k in entry.size():
				if entry[k] != null:
					inputs[k] = entry[k]
		sim.step(inputs)
		all_events.append_array(sim.events)
	return all_events


func _has_event(events: Array[Dictionary], type: String) -> bool:
	return events.any(func(e): return e.type == type)


# --- Tests ---

func test_unarmed_fighter_uses_fists() -> void:
	var sim := _make_sim()
	_check(PLAYER.weapon == null, "player data has no weapon equipped")
	sim.fighters[0].stats.weapon = null
	sim.fighters[0].stats.off_hand = null
	_check(sim.weapon_of(sim.fighters[0]) == FISTS, "no weapon means Fists")
	_check(sim.weapon_of(sim.fighters[1]) == DUMMY.weapon, "an equipped weapon is used")
	_run(sim, 1, {0: [_input("light"), null]})
	_check(sim.fighters[0].action == FISTS.light_attack, "RB starts the Fists light")


func test_light_attack_hits_on_first_active_frame() -> void:
	var sim := _make_sim()
	var dummy := sim.fighters[1]
	var a := FISTS.light_attack
	_run(sim, a.startup, {0: [_input("light"), null]})
	_check(dummy.health() == dummy.stats.max_health, "no damage during SF")
	_run(sim, 1)
	_check(dummy.health() == dummy.stats.max_health - _dmg(a), "damage on first AF tick")
	_check(dummy.status == FighterState.Status.HITSTUN, "target is in hitstun")


func test_parry_negates_damage_and_causes_blockstun() -> void:
	var sim := _make_sim()
	var player := sim.fighters[0]
	var strike := DUMMY.weapon.light_attack
	# The strike's first AF tick is `strike.startup`; parry so its AF covers it.
	var parry_tick := strike.startup - FISTS.defense.startup - 1
	var events := _run(sim, strike.startup + 1, {
		0: [null, _input("light", 4)],
		parry_tick: [_input("defense"), null],
	})
	_check(_has_event(events, "parry"), "parry event")
	_check(player.health() == PLAYER.max_health, "no damage taken")
	_check(player.status == FighterState.Status.BLOCKSTUN, "defender is in blockstun")


func test_dodge_active_frames_are_invulnerable() -> void:
	var sim := _make_sim()
	var player := sim.fighters[0]
	var strike := DUMMY.weapon.light_attack
	var dodge_tick := strike.startup - PLAYER.dodge.startup
	var events := _run(sim, strike.startup + strike.active, {
		0: [null, _input("light", 4)],
		dodge_tick: [_input("dodge"), null],
	})
	_check(_has_event(events, "evade"), "evade event")
	_check(not _has_event(events, "hit"), "no hit")
	_check(player.health() == PLAYER.max_health, "no damage taken")


func test_dodge_is_invulnerable_from_first_frame() -> void:
	var sim := _make_sim()
	var player := sim.fighters[0]
	var strike := DUMMY.weapon.light_attack
	# Dodge on the very tick the strike becomes active.
	var events := _run(sim, strike.startup + 1, {
		0: [null, _input("light", 4)],
		strike.startup: [_input("dodge"), null],
	})
	_check(_has_event(events, "evade"), "evade event on the dodge's first frame")
	_check(player.health() == PLAYER.max_health, "no damage taken")


func test_action_needs_full_stamina_cost() -> void:
	var sim := _make_sim()
	var player := sim.fighters[0]
	player.stamina_milli = (FISTS.light_attack.stamina_cost - 1) * 1000
	_run(sim, 1, {0: [_input("light"), null]})
	_check(player.status == FighterState.Status.FREE, "attack did not start")
	player.stamina_milli = FISTS.light_attack.stamina_cost * 1000
	_run(sim, 1, {1: [_input("light"), null]})
	_check(player.status == FighterState.Status.ACTION, "attack started with exact cost")
	_check(player.stamina_milli < 1000, "whole cost paid on start")


func test_skill_slots_show_what_can_be_used() -> void:
	var sim := CombatSim.new(CONFIG)
	var stats: FighterStats = BARBARIAN.duplicate()
	sim.add_fighter(stats, Vector2i(0, 0), 0)
	sim.add_fighter(DUMMY.duplicate(), Vector2i(50, 0), 4)
	var f := sim.fighters[0]
	var slots := SkillSlots.slots(sim, f)
	_check(slots.size() == 4, "2 Specials, a Super and the Ultimate")
	_check(slots[0].action == "special_1" and slots[3].action == "ultimate", "slots follow the input order")
	f.mana_milli = 0
	f.super_milli = 0
	slots = SkillSlots.slots(sim, f)
	for slot in slots:
		if slot.skill != null and slot.state != SkillSlots.State.LOCKED:
			_check(slot.state == SkillSlots.State.SHORT, "%s is short with empty resources" % slot.skill.display_name)
	f.mana_milli = f.stats.max_mana * 1000
	f.stamina_milli = f.stats.max_stamina * 1000
	f.super_milli = sim.super_max_milli(f)
	slots = SkillSlots.slots(sim, f)
	for slot in slots:
		if slot.skill != null and slot.state != SkillSlots.State.LOCKED:
			_check(slot.state == SkillSlots.State.READY and is_equal_approx(slot.fill, 1.0),
				"%s is ready with full resources" % slot.skill.display_name)


func test_stamina_regen_pauses_during_stamina_actions() -> void:
	var sim := _make_sim(400)
	var player := sim.fighters[0]
	var a := FISTS.light_attack
	_run(sim, 1, {0: [_input("light"), null]})
	var after_start := player.stamina_milli
	_run(sim, a.total_frames() - 1)
	_check(player.status == FighterState.Status.FREE, "attack finished")
	_check(player.stamina_milli == after_start, "no regen during SF, AF or RF")
	_run(sim, 1)
	_check(player.stamina_milli > after_start, "regen resumes once free")
	var before_move := player.stamina_milli
	_run(sim, 1, {sim.tick: [_input("", 0), null]})
	_check(player.stamina_milli > before_move, "moving doesn't stop regen")


func test_dodge_cancel_on_hit() -> void:
	var sim := _make_sim()
	var player := sim.fighters[0]
	var a := FISTS.light_attack
	_run(sim, a.startup + 1, {0: [_input("light"), null]})
	_check(player.hit_landed, "attack hit")
	# Pressed during the hit freeze, the dodge comes out when it ends.
	_run(sim, a.hitstop, {sim.tick: [_input("dodge"), null]})
	_check(player.status == FighterState.Status.ACTION and player.action.kind == ActionData.Kind.DODGE,
		"dodge started during the attack")


func test_no_dodge_cancel_on_whiff() -> void:
	var sim := _make_sim(400)
	var player := sim.fighters[0]
	var a := FISTS.light_attack
	_run(sim, a.startup + 1, {0: [_input("light"), null]})
	_run(sim, 1, {sim.tick: [_input("dodge"), null]})
	_check(player.action == a, "still in the light attack")
	_run(sim, a.total_frames())
	_check(player.status == FighterState.Status.FREE, "buffered dodge expired, fighter is free")


func test_input_buffer_starts_action_when_free() -> void:
	var early := CONFIG.input_buffer_frames_early
	_check(_buffered_press_starts("light", early), "light pressed %d frames early comes out" % early)
	_check(not _buffered_press_starts("light", early + 1), "light pressed %d frames early is dropped" % (early + 1))


func test_dodge_has_longer_buffer() -> void:
	var early := CONFIG.dodge_buffer_frames_early
	_check(early > CONFIG.input_buffer_frames_early, "dodge buffer is longer")
	_check(_buffered_press_starts("dodge", early), "dodge pressed %d frames early comes out" % early)
	_check(not _buffered_press_starts("dodge", early + 1), "dodge pressed %d frames early is dropped" % (early + 1))


## Whiffs a light, presses `button` `frames_early` ticks before the light ends,
## and returns whether that action started on the first free tick.
func _buffered_press_starts(button: String, frames_early: int) -> bool:
	var sim := _make_sim(400)
	var player := sim.fighters[0]
	var first_free := FISTS.light_attack.total_frames()
	_run(sim, first_free + 1, {
		0: [_input("light"), null],
		first_free - frames_early: [_input(button), null],
	})
	return player.status == FighterState.Status.ACTION and player.action_tick == 1


func test_gatling_light_into_medium_on_hit() -> void:
	var sim := _make_sim()
	var player := sim.fighters[0]
	var light := FISTS.light_attack
	var medium := FISTS.medium_attack
	_run(sim, light.startup + 1, {0: [_input("light"), null]})
	var before := player.stamina_milli
	_run(sim, 1, {sim.tick: [_input("light"), null]})
	_check(player.action == light, "still frozen in the light right after the hit")
	_run(sim, light.hitstop - 1)
	_check(player.action == medium, "medium canceled the light when the freeze ended")
	_check(player.chain_length == 2, "chain length is 2")
	_check(before - player.stamina_milli == medium.stamina_cost * 1000 * 120 / 100,
		"gatling attack costs 20% more Stamina")


func test_full_gatling_is_a_true_combo() -> void:
	var sim := _make_sim()
	var dummy := sim.fighters[1]
	var light := FISTS.light_attack
	var medium := FISTS.medium_attack
	var heavy := FISTS.heavy_attack
	# Each cancel is pressed during the hit freeze and starts when it ends.
	var light_hit := light.startup
	var medium_hit := light_hit + light.hitstop + medium.startup
	var heavy_hit := medium_hit + medium.hitstop + heavy.startup
	var schedule := {
		0: [_input("light"), null],
		light_hit + 1: [_input("light"), null],
		medium_hit + 1: [_input("light"), null],
	}
	var escaped := false
	for _i in heavy_hit + 1:
		_run(sim, 1, schedule)
		if sim.tick > light_hit and sim.tick <= heavy_hit and dummy.status != FighterState.Status.HITSTUN:
			escaped = true
	_check(not escaped, "dummy stays in hitstun from the light to the heavy")
	_check(dummy.health() == dummy.stats.max_health - _dmg(light) - _dmg(medium) - _dmg(heavy),
		"all three attacks hit")
	_check(sim.fighters[0].chain_length == 3, "chain length is 3")


func test_hitstop_freezes_both_fighters() -> void:
	var sim := _make_sim()
	var player := sim.fighters[0]
	var dummy := sim.fighters[1]
	var light := FISTS.light_attack
	_run(sim, light.startup + 1, {0: [_input("light"), null]})
	var action_tick := player.action_tick
	var stun := dummy.stun_ticks
	_run(sim, light.hitstop - 2)
	_check(player.hitstop_ticks > 0 and dummy.hitstop_ticks > 0, "both fighters are frozen")
	_check(player.action_tick == action_tick, "attacker's action is frozen")
	_check(dummy.stun_ticks == stun, "target's hitstun is frozen")
	_run(sim, 2)
	_check(player.hitstop_ticks == 0 and dummy.hitstop_ticks == 0, "freeze is over")
	_check(player.action_tick > action_tick, "attacker's action resumed")
	_check(dummy.stun_ticks < stun, "target's hitstun resumed")


func test_no_freeze_for_defender_that_does_not_flinch() -> void:
	var sim := _make_sim(50, FighterStats.Rank.ELITE)
	var player := sim.fighters[0]
	var dummy := sim.fighters[1]
	_run(sim, FISTS.light_attack.startup + 1, {0: [_input("light"), null]})
	_check(player.hitstop_ticks > 0, "attacker still freezes")
	_check(dummy.hitstop_ticks == 0, "elite hit by a light doesn't freeze")

	var heavy_sim := _make_sim(50, FighterStats.Rank.ELITE)
	_run(heavy_sim, FISTS.heavy_attack.startup + 1, {0: [_input("heavy"), null]})
	_check(heavy_sim.fighters[1].hitstop_ticks > 0, "elite hit by a heavy freezes")


func test_cancel_pressed_on_last_freeze_frame() -> void:
	var sim := _make_sim()
	var player := sim.fighters[0]
	var light := FISTS.light_attack
	var last_frozen := light.startup + light.hitstop - 1
	_run(sim, last_frozen + 2, {
		0: [_input("light"), null],
		last_frozen: [_input("light"), null],
	})
	_check(player.action == FISTS.medium_attack and player.action_tick == 1,
		"light pressed again on the last freeze frame gatlings right after the freeze")


func test_gatling_needs_contact() -> void:
	var sim := _make_sim(400)
	var player := sim.fighters[0]
	var light := FISTS.light_attack
	_run(sim, light.startup + 1, {0: [_input("light"), null]})
	_run(sim, 1, {sim.tick: [_input("light"), null]})
	_check(player.action == light, "no gatling on whiff")


func test_gatling_works_on_block() -> void:
	var sim := _make_sim()
	var player := sim.fighters[0]
	var dummy := sim.fighters[1]
	dummy.stats.weapon = FISTS
	var light := FISTS.light_attack
	_run(sim, light.startup + 1, {
		0: [_input("light"), null],
		light.startup - FISTS.defense.startup - 1: [null, _input("defense")],
	})
	_check(dummy.status == FighterState.Status.BLOCKSTUN, "light was parried")
	_run(sim, light.hitstop, {sim.tick: [_input("light"), null]})
	_check(player.action == FISTS.medium_attack, "gatling allowed on block")


func test_gatling_only_goes_up() -> void:
	var sim := _make_sim()
	var player := sim.fighters[0]
	_run(sim, FISTS.light_attack.startup + 1, {0: [_input("light"), null]})
	_run(sim, 1, {sim.tick: [_input("heavy"), null]})
	_check(player.action == FISTS.light_attack, "light can't skip to heavy")


func test_gatling_only_during_active_frames() -> void:
	var sim := _make_sim()
	var player := sim.fighters[0]
	var light := FISTS.light_attack
	# Press again after the chain window that follows the AF: no gatling.
	_run(sim, light.startup + light.hitstop + light.active + CONFIG.chain_window_frames, {0: [_input("light"), null]})
	_run(sim, 1, {sim.tick: [_input("light"), null]})
	_check(player.action == light, "no gatling late in RF")


func test_chain_continues_in_the_window_after_the_active_frames() -> void:
	var sim := _make_sim()
	var player := sim.fighters[0]
	var light := FISTS.light_attack
	# On the first RF tick, after contact and the hit freeze, the chain goes on.
	_run(sim, light.startup + light.hitstop + light.active, {0: [_input("light"), null]})
	_run(sim, 1, {sim.tick: [_input("light"), null]})
	_check(player.action == FISTS.medium_attack and player.chain_length == 2, "the Normal chains during the window")


func test_gatling_keeps_first_hit_poise() -> void:
	# A Champion flinches from medium and above.
	var sim := _make_sim(50, FighterStats.Rank.CHAMPION)
	var dummy := sim.fighters[1]
	var light := FISTS.light_attack
	var medium := FISTS.medium_attack
	_run(sim, light.startup + 1, {0: [_input("light"), null]})
	_check(dummy.status == FighterState.Status.FREE, "champion ignores the light")
	_run(sim, light.hitstop + medium.startup, {sim.tick: [_input("light"), null]})
	_check(dummy.health() == dummy.stats.max_health - _dmg(light) - _dmg(medium), "medium hit")
	_check(dummy.status == FighterState.Status.FREE, "chained medium counts as light: no flinch")

	var fresh := _make_sim(50, FighterStats.Rank.CHAMPION)
	_run(fresh, medium.startup + 1, {0: [_input("medium"), null]})
	_check(fresh.fighters[1].status == FighterState.Status.HITSTUN, "a medium on its own makes a champion flinch")


func test_elite_does_not_flinch_from_light_attack() -> void:
	var sim := _make_sim(50, FighterStats.Rank.ELITE)
	var dummy := sim.fighters[1]
	var a := FISTS.light_attack
	_run(sim, a.startup + 1, {0: [_input("light"), null]})
	_check(dummy.health() == dummy.stats.max_health - _dmg(a), "elite takes damage")
	_check(dummy.status == FighterState.Status.FREE, "elite does not flinch")


func test_simultaneous_hits_trade() -> void:
	var sim := _make_sim()
	var player := sim.fighters[0]
	var dummy := sim.fighters[1]
	var a := FISTS.light_attack
	var strike := DUMMY.weapon.light_attack
	_run(sim, strike.startup + 1, {
		0: [null, _input("light", 4)],
		strike.startup - a.startup: [_input("light"), null],
	})
	_check(player.health() == PLAYER.max_health - _dmg(strike), "player took the strike")
	_check(dummy.health() == dummy.stats.max_health - _dmg(a), "dummy took the light attack")


func test_same_inputs_give_same_result() -> void:
	var results: Array[String] = []
	for _run_index in 2:
		var sim := CombatSim.new(CONFIG)
		sim.add_fighter(PLAYER, Vector2i(-120, 0), 0)
		sim.add_fighter(DUMMY, Vector2i(80, 0), 4)
		var rng := RandomNumberGenerator.new()
		rng.seed = 12345
		for _i in 3000:
			var input := SimInput.new()
			input.move_dir = rng.randi_range(-1, 7)
			var roll := rng.randi_range(0, 14)
			input.normal = roll == 0
			input.defense = roll == 1
			input.dodge = roll == 2
			input.unique = roll == 4
			var inputs: Array[SimInput] = [input]
			sim.step(inputs)
		results.append(sim.snapshot())
	_check(results[0] == results[1], "two runs with the same inputs end in the same state")


func test_defeated_fighter_cannot_act_or_be_hit() -> void:
	var sim := _make_sim()
	var dummy := sim.fighters[1]
	dummy.stats.refill_on_ko = false
	dummy.health_milli = 1000
	var a := FISTS.light_attack
	var events := _run(sim, a.startup + 1, {0: [_input("light"), null]})
	_check(_has_event(events, "ko"), "KO event")
	_check(dummy.status == FighterState.Status.KO, "fighter is defeated")
	events = _run(sim, 60, {
		sim.tick + 20: [_input("light"), _input("light", 4)],
	})
	_check(not _has_event(events, "hit"), "a defeated fighter isn't hit")
	_check(dummy.status == FighterState.Status.KO, "a defeated fighter doesn't act")


func test_ai_closes_in_and_attacks_within_reach() -> void:
	var sim := _make_ai_sim(300, func(p: AiProfile):
		p.medium_weight = 0
		p.heavy_weight = 0)
	var brigand := sim.fighters[1]
	var light := BRIGAND.weapon.light_attack
	var attack_gap := -1
	for _i in 300:
		_run(sim, 1)
		if brigand.status == FighterState.Status.ACTION:
			attack_gap = sim.gap_px(brigand, sim.fighters[0])
			break
	_check(attack_gap >= 0, "the AI attacked")
	_check(brigand.action == light, "with the attack it picked")
	_check(attack_gap <= EnemyAi.reach_of(light, BRIGAND.body_radius),
		"from within reach, step included (gap %d)" % attack_gap)


func test_ai_fires_a_projectile_attack_from_range() -> void:
	var sim := _make_ai_sim(200, func(p: AiProfile):
		p.light_weight = 0
		p.medium_weight = 0)
	var brigand := sim.fighters[1]
	var wand: WeaponData = load("res://data/weapons/wand/wand.tres")
	brigand.stats.weapon = wand
	brigand.stats.off_hand = null
	var fired := false
	for _i in 300:
		_run(sim, 1)
		if brigand.action == wand.heavy_attack:
			fired = true
			break
	_check(fired, "the AI fires its Wand's heavy instead of walking into the target")
	_check(sim.gap_px(brigand, sim.fighters[0]) <= EnemyAi.reach_of(wand.heavy_attack),
		"from within the projectile's range")


func test_ai_uses_an_area_attack_within_its_circle() -> void:
	var sim := _make_ai_sim(200, func(p: AiProfile):
		p.light_weight = 0
		p.heavy_weight = 0)
	var brigand := sim.fighters[1]
	var catalyst: WeaponData = load("res://data/weapons/catalyst/catalyst.tres")
	brigand.stats.weapon = catalyst
	brigand.stats.off_hand = null
	var burst := catalyst.medium_attack
	var used := _ai_used(sim, 300, burst)
	_check(used, "the AI uses the Catalyst's area medium instead of walking into the target")
	_check(sim.gap_px(brigand, sim.fighters[0]) <= burst.area_radius - brigand.stats.body_radius,
		"with the target inside its circle")


func test_ai_waits_between_attacks() -> void:
	var cooldown := 60
	var sim := _make_ai_sim(20, func(p: AiProfile):
		p.attack_cooldown_min = cooldown
		p.attack_cooldown_max = cooldown
		p.combo_percent = 0
		p.medium_weight = 0
		p.heavy_weight = 0)
	var brigand := sim.fighters[1]
	var starts: Array[int] = []
	var serial := 0
	for _i in 200:
		_run(sim, 1)
		if brigand.status == FighterState.Status.ACTION and brigand.action_serial != serial:
			serial = brigand.action_serial
			starts.append(sim.tick)
	_check(starts.size() >= 2, "the AI attacked more than once")
	if starts.size() >= 2:
		_check(starts[1] - starts[0] >= cooldown, "waited the cooldown between attacks")


func test_ai_parries_an_attack_it_can_react_to() -> void:
	var sim := _make_ai_sim(30, func(p: AiProfile): p.parry_percent = 100, true)
	var heavy := FISTS.heavy_attack
	_check(heavy.startup >= BRIGAND.ai.reaction_frames + BRIGAND.weapon.defense.startup,
		"the heavy is slow enough to react to")
	var events := _run(sim, heavy.startup + 1, {0: [_input("heavy"), null]})
	_check(_has_event(events, "parry"), "the AI parried the heavy")
	_check(sim.fighters[1].health() == BRIGAND.max_health, "no damage taken")


func test_ai_parries_a_projectile_it_sees_coming() -> void:
	var wand: WeaponData = load("res://data/weapons/wand/wand.tres")
	for warning in [0, 10]:
		var sim := _make_ai_sim(200, func(p: AiProfile):
			p.parry_percent = 100
			p.projectile_warning_ticks = warning, true)
		var shooter: FighterStats = PLAYER.duplicate()
		shooter.weapon = wand
		sim.fighters[0].stats = shooter
		var events := _run(sim, 90, {0: [_input("heavy"), null]})
		if warning == 0:
			_check(_has_event(events, "hit"), "with no warning ticks the AI ignores projectiles")
		else:
			_check(_has_event(events, "parry") and not _has_event(events, "hit"),
				"with %d warning ticks it parries the Wand's bolt" % warning)


func test_ai_lines_up_before_shooting() -> void:
	var sim := _make_ai_sim(200, func(p: AiProfile):
		p.light_weight = 0
		p.medium_weight = 0)
	var brigand := sim.fighters[1]
	var wand: WeaponData = load("res://data/weapons/wand/wand.tres")
	brigand.stats.weapon = wand
	brigand.stats.off_hand = null
	# Off every one of the 8 lines a bolt can fly along.
	brigand.pos = Vector2i(220, 90) * CombatSim.UNITS_PER_PX
	_check(EnemyAi._line_up(brigand, sim.fighters[0], wand.heavy_attack) != Facing.NONE, "starts off-line")
	var hit := false
	for _i in 400:
		var events := _run(sim, 1)
		if _has_event(events, "hit"):
			hit = true
			break
	_check(hit, "the AI lines up and its bolt hits")


# --- Status effects ---

## Gives the player Fists whose light puts `status` on whoever it hits.
func _status_jab(sim: CombatSim, status: BuffData) -> ActionData:
	var jab: ActionData = FISTS.light_attack.duplicate()
	jab.hit_status = status
	var fists: WeaponData = sim.fighters[0].stats.weapon.duplicate()
	fists.light_attack = jab
	sim.fighters[0].stats.weapon = fists
	return jab


## Holds `dir` on the dummy for `ticks` frames; returns how far it moved (px).
func _walk_dummy(sim: CombatSim, ticks: int, dir := 0) -> int:
	var dummy := sim.fighters[1]
	dummy.stats.move_speed = PLAYER.move_speed
	var x := dummy.pos.x
	for _i in ticks:
		_run(sim, 1, {sim.tick: [null, _input("", dir)]})
	return absi(dummy.pos.x - x) / CombatSim.UNITS_PER_PX


func test_root_stops_walking_then_immunity() -> void:
	var sim := _make_sim(30)
	var dummy := sim.fighters[1]
	var jab := _status_jab(sim, ROOTED)
	var events := _run(sim, jab.startup + jab.active + 1, {0: [_input("light"), null]})
	_check(_has_event(events, "status") and dummy.status_effect == ROOTED, "the jab roots the dummy")
	_run(sim, jab.hitstun + 20)
	_check(dummy.status == FighterState.Status.FREE, "out of hitstun")
	_check(_walk_dummy(sim, 10) == 0, "it can't walk while rooted")
	_run(sim, dummy.status_ticks)
	_check(dummy.status_effect == null and dummy.root_immunity_ticks > 0, "the root wears off, then immunity")
	sim.apply_status(dummy, ROOTED)
	_check(dummy.status_effect == null, "no new root during the immunity")
	_check(_walk_dummy(sim, 10) > 0, "it walks again")


func test_slow_cuts_movement_and_attack_speed() -> void:
	var normal := _make_sim(200)
	var slowed := _make_sim(200)
	slowed.apply_status(slowed.fighters[1], CHILLED)
	var free_walk := _walk_dummy(normal, 30)
	var slow_walk := _walk_dummy(slowed, 30)
	_check(free_walk > 0 and slow_walk * 100 <= free_walk * (CHILLED.move_speed_percent + 5), "walks at %d%% speed (%d vs %d px)"
		% [CHILLED.move_speed_percent, slow_walk, free_walk])
	slowed.apply_status(slowed.fighters[0], CHILLED)
	var lengths := []
	for sim in [_make_sim(200), slowed]:
		var player: FighterState = sim.fighters[0]
		_run(sim, 1, {sim.tick: [_input("light"), null]})
		var n := 1
		while player.status == FighterState.Status.ACTION and n < 200:
			_run(sim, 1)
			n += 1
		lengths.append(n)
	_check(lengths[1] > lengths[0], "a slowed light takes longer (%d vs %d frames)" % [lengths[1], lengths[0]])


func test_damage_over_time_has_no_hitstun() -> void:
	var sim := _make_sim(200)
	var dummy := sim.fighters[1]
	var before := dummy.health_milli + dummy.barrier_milli
	sim.apply_status(dummy, BURNING)
	var events := _run(sim, BURNING.duration)
	var ticks := events.filter(func(e): return e.type == "dot")
	_check(ticks.size() == BURNING.duration / BURNING.dot_interval, "%d burn ticks (got %d)"
		% [BURNING.duration / BURNING.dot_interval, ticks.size()])
	_check(before - dummy.health_milli - dummy.barrier_milli
		== ticks.size() * sim.damage_after_defense_milli(BURNING.dot_damage, dummy), "each after armor")
	_check(dummy.status == FighterState.Status.FREE and dummy.status_effect == null, "no hitstun, then it's gone")


func test_damage_over_time_can_ko() -> void:
	var sim := _make_sim(200)
	var dummy := sim.fighters[1]
	dummy.stats.refill_on_ko = false
	dummy.barrier_milli = 0
	dummy.health_milli = 1
	sim.apply_status(dummy, POISONED)
	var events := _run(sim, POISONED.dot_interval + 1)
	_check(_has_event(events, "ko") and dummy.status == FighterState.Status.KO, "the poison finishes it")


func test_status_effects_shorter_on_higher_ranks() -> void:
	var sim := _make_sim(200, FighterStats.Rank.ELITE)
	sim.apply_status(sim.fighters[1], ROOTED)
	var cut: int = CONFIG.status_rank_cut_percent
	_check(sim.fighters[1].status_ticks == ROOTED.duration * (100 - 2 * cut) / 100,
		"an Elite stays rooted %d%% as long" % (100 - 2 * cut))


func test_ai_cannot_react_to_a_fast_attack() -> void:
	var sim := _make_ai_sim(20, func(p: AiProfile): p.parry_percent = 100, true)
	var light := FISTS.light_attack
	_check(light.startup < BRIGAND.ai.reaction_frames, "the light is faster than the AI's reaction")
	var events := _run(sim, light.startup + 1, {0: [_input("light"), null]})
	_check(_has_event(events, "hit"), "the light hit")


func test_ai_dodges_an_attack_it_can_react_to() -> void:
	var sim := _make_ai_sim(30, func(p: AiProfile): p.dodge_percent = 100, true)
	var heavy := FISTS.heavy_attack
	var events := _run(sim, heavy.startup + heavy.active, {0: [_input("heavy"), null]})
	_check(not _has_event(events, "hit"), "the heavy didn't hit")
	_check(sim.fighters[1].action_serial != 0, "the AI dodged")


func test_ai_punishes_a_whiff() -> void:
	# Just outside the proximity lock, so the heavy doesn't turn to the Brigand.
	var sim := _make_ai_sim(FISTS.light_attack.auto_face_range + 1, func(p: AiProfile): p.punish_percent = 100, true)
	var player := sim.fighters[0]
	var heavy := FISTS.heavy_attack
	# Whiff the heavy facing away from the Brigand (its step-in carries the
	# player away), then give the punish time to land.
	var punish := BRIGAND.weapon.medium_attack
	var events := _run(sim, heavy.total_frames() + punish.startup + punish.active,
		{0: [_input("heavy", 4), null]})
	_check(_has_event(events, "hit"), "the AI punished the whiff")
	_check(player.health() < PLAYER.max_health, "the player took damage")


func test_ai_backs_off_when_low_on_stamina() -> void:
	var sim := _make_ai_sim(20)
	var brigand := sim.fighters[1]
	brigand.stamina_milli = (BRIGAND.ai.retreat_stamina - 1) * 1000
	_run(sim, 30)
	_check(brigand.ai_mode == EnemyAi.Mode.RETREAT, "the AI is retreating")
	_check(sim.gap_px(brigand, sim.fighters[0]) > 20, "and moved away")
	_check(brigand.action_serial == 0, "without attacking")


func test_ai_gatlings_on_contact() -> void:
	var sim := _make_ai_sim(20, func(p: AiProfile):
		p.combo_percent = 100
		p.super_combo_percent = 0
		p.medium_weight = 0
		p.heavy_weight = 0)
	var brigand := sim.fighters[1]
	var longest := 0
	for _i in 120:
		_run(sim, 1)
		if brigand.status == FighterState.Status.ACTION:
			longest = maxi(longest, brigand.chain_length)
	_check(longest == 3, "the AI chained light, medium and heavy (got %d)" % longest)


func test_ai_follows_stamina_rules() -> void:
	var sim := _make_ai_sim(20, func(p: AiProfile):
		p.retreat_stamina = 0
		p.medium_weight = 0
		p.heavy_weight = 0)
	var brigand := sim.fighters[1]
	brigand.stamina_milli = (BRIGAND.weapon.light_attack.stamina_cost - 1) * 1000
	brigand.stats.stamina_regen_per_second = 0
	_run(sim, 60)
	_check(brigand.action_serial == 0, "the AI can't attack without the Stamina")


func test_ai_match_is_deterministic() -> void:
	var results: Array[String] = []
	for _run_index in 2:
		var sim := CombatSim.new(CONFIG, 777)
		sim.add_fighter(BRIGAND, Vector2i(-120, 0), 0)
		sim.add_fighter(BRIGAND, Vector2i(80, 0), 4)
		var events := _run(sim, 3000)
		_check(_has_event(events, "hit"), "the two AIs fought")
		results.append(sim.snapshot())
	_check(results[0] == results[1], "the same seed gives the same match")


## Dummy with Fists attacks the player with a light; the player parries it.
func _parried_light_sim() -> CombatSim:
	var sim := _make_sim()
	sim.fighters[1].stats.weapon = FISTS
	_run(sim, FISTS.light_attack.startup + 1, {
		0: [_input("defense"), _input("light", 4)],
	})
	return sim


func test_parry_immunity_lets_you_counter() -> void:
	var sim := _parried_light_sim()
	var player := sim.fighters[0]
	var dummy := sim.fighters[1]
	_check(player.status == FighterState.Status.BLOCKSTUN, "the light was parried")
	# The dummy chains into a medium (allowed on block); the player counters
	# with a light as soon as the blockstun ends.
	var events: Array[Dictionary] = []
	_run(sim, 1, {sim.tick: [null, _input("light", 4)]})
	while player.status == FighterState.Status.BLOCKSTUN or player.hitstop_ticks > 0:
		events.append_array(_run(sim, 1))
	events.append_array(_run(sim, 30, {sim.tick: [_input("light"), null]}))
	_check(_has_event(events, "evade"), "the chained medium hit nothing")
	_check(player.health() == PLAYER.max_health, "the parrier took no damage")
	_check(dummy.health() == dummy.stats.max_health - _dmg(FISTS.light_attack), "the counter landed")


func test_parry_immunity_lasts_set_frames_after_blockstun() -> void:
	var sim := _parried_light_sim()
	var player := sim.fighters[0]
	var protected_free_frames := 0
	for _i in 60:
		_run(sim, 1)
		if player.status == FighterState.Status.FREE and player.is_invulnerable():
			protected_free_frames += 1
	_check(protected_free_frames == CONFIG.parry_immunity_frames,
		"immune for %d frames after blockstun (got %d)" % [CONFIG.parry_immunity_frames, protected_free_frames])
	_check(not player.is_invulnerable(), "immunity is over")


func test_repeated_light_climbs_the_gatling() -> void:
	var sim := _make_sim()
	var dummy := sim.fighters[1]
	var light := FISTS.light_attack
	var medium := FISTS.medium_attack
	var heavy := FISTS.heavy_attack
	var light_hit := light.startup
	var medium_hit := light_hit + light.hitstop + medium.startup
	var heavy_hit := medium_hit + medium.hitstop + heavy.startup
	var seen: Array[ActionData] = []
	var schedule := {
		0: [_input("light"), null],
		light_hit + 1: [_input("light"), null],
		medium_hit + 1: [_input("light"), null],
	}
	for _i in heavy_hit + 1:
		_run(sim, 1, schedule)
		var a := sim.fighters[0].action
		if a and (seen.is_empty() or seen[-1] != a):
			seen.append(a)
	var expected: Array[ActionData] = [light, medium, heavy]
	_check(seen == expected, "light, light, light gives light, medium, heavy")
	_check(dummy.health() == dummy.stats.max_health - _dmg(light) - _dmg(medium) - _dmg(heavy),
		"all three attacks hit")


func test_repeated_medium_gives_heavy() -> void:
	var sim := _make_sim()
	var player := sim.fighters[0]
	var medium := FISTS.medium_attack
	_run(sim, medium.startup + 1, {0: [_input("medium"), null]})
	_run(sim, medium.hitstop, {sim.tick: [_input("medium"), null]})
	_check(player.action == FISTS.heavy_attack, "medium, medium gives medium, heavy")
	_check(player.chain_length == 2, "it's a gatling")


func test_repeated_light_on_whiff_stays_light() -> void:
	var sim := _make_sim(400)
	var player := sim.fighters[0]
	var light := FISTS.light_attack
	_run(sim, light.startup + 1, {0: [_input("light"), null]})
	_run(sim, 1, {sim.tick: [_input("light"), null]})
	_check(player.action == light and player.chain_length == 1, "no gatling on whiff")
	# Pressed again just before the light ends, it's a new light.
	var first_free := light.total_frames()
	_run(sim, first_free - sim.tick + 1, {first_free - 2: [_input("light"), null]})
	_check(player.action == light and player.action_tick == 1 and player.chain_length == 1,
		"a fresh light, not a chain")


func test_no_parry_immunity_during_blockstun() -> void:
	var sim := _parried_light_sim()
	var player := sim.fighters[0]
	_check(player.status == FighterState.Status.BLOCKSTUN, "the light was parried")
	_check(not player.is_invulnerable(), "not immune during blockstun")
	while player.status == FighterState.Status.BLOCKSTUN:
		_run(sim, 1)
		if player.status == FighterState.Status.BLOCKSTUN:
			_check(not player.is_invulnerable(), "not immune during blockstun")
	_check(player.is_invulnerable(), "immune right after blockstun")


## A parried Fists light (or heavy), past the hit freeze, then `delay` more frames.
func _parried_after_freeze(delay := 0, heavy := false) -> CombatSim:
	var sim := _parried_light_sim()
	if heavy:
		sim = _make_sim()
		sim.fighters[1].stats.weapon = FISTS
		var strike := FISTS.heavy_attack
		var parry_tick := strike.startup - FISTS.defense.startup - 1
		_run(sim, strike.startup + 1, {0: [null, _input("heavy", 4)], parry_tick: [_input("defense"), null]})
	while sim.fighters[0].hitstop_ticks > 0:
		_run(sim, 1)
	_run(sim, delay)
	return sim


func test_parry_counter_in_the_window() -> void:
	for delay in [0, CONFIG.parry_counter_frames - 1]:
		var sim := _parried_after_freeze(delay)
		var player := sim.fighters[0]
		_check(player.status == FighterState.Status.BLOCKSTUN, "still in the parry's blockstun")
		_run(sim, 1, {sim.tick: [_input("medium"), null]})
		_check(player.action == FISTS.medium_attack, "medium %d frames after the freeze: the parry counter" % delay)
		# One frame of the counter already ran.
		var invulnerable_frames := 1
		while player.action == FISTS.medium_attack and player.phase() == FighterState.Phase.STARTUP:
			_check(player.is_invulnerable(), "invulnerable in its SF")
			_run(sim, 1)
			invulnerable_frames += 1
		_check(invulnerable_frames == FISTS.medium_attack.startup, "through its whole SF (%d frames, got %d)" % [FISTS.medium_attack.startup, invulnerable_frames])
		_check(not player.is_invulnerable(), "and no longer once it's active")


func test_parry_counter_window_closes() -> void:
	_check(FISTS.heavy_attack.blockstun > CONFIG.parry_counter_frames + 1, "test setup: long blockstun")
	var sim := _parried_after_freeze(CONFIG.parry_counter_frames, true)
	var player := sim.fighters[0]
	_check(player.status == FighterState.Status.BLOCKSTUN and player.block_resume == null, "the heavy was parried")
	_run(sim, 1, {sim.tick: [_input("medium"), null]})
	_check(player.status == FighterState.Status.BLOCKSTUN, "too late: still in blockstun, no counter")


func test_parry_counter_is_the_normal_only() -> void:
	var sim := _parried_after_freeze()
	_run(sim, 1, {sim.tick: [_input("heavy"), null]})
	_check(sim.fighters[0].status == FighterState.Status.BLOCKSTUN, "the Unique doesn't cancel the parry's blockstun")
	# A successful parry can be dash-cancelled (combat rework).
	sim = _parried_after_freeze()
	_run(sim, 1, {sim.tick: [_input("dodge"), null]})
	_check(sim.fighters[0].action == sim.fighters[0].stats.usable_dodge(), "the dash cancels the parry")
	sim = _parried_after_freeze()
	_run(sim, 1, {sim.tick: [_input("light"), null]})
	_check(sim.fighters[0].action == sim.weapon_of(sim.fighters[0]).medium_attack,
		"the Normal is the parry counter")


func test_other_attack_button_does_not_cancel() -> void:
	var sim := _make_sim()
	var player := sim.fighters[0]
	var light := FISTS.light_attack
	_run(sim, light.startup + 1, {0: [_input("light"), null]})
	_check(player.hit_landed, "the light hit")
	_run(sim, light.hitstop, {sim.tick: [_input("medium"), null]})
	_check(player.action == light, "medium during the light's cancel window doesn't cancel it")


func test_other_attack_button_links_after_recovery() -> void:
	var sim := _make_sim()
	var player := sim.fighters[0]
	var light := FISTS.light_attack
	# The light's last frame, counting its hit freeze.
	var light_end := light.total_frames() + light.hitstop
	_run(sim, light_end + 1, {
		0: [_input("light"), null],
		light_end - 2: [_input("medium"), null],
	})
	_check(player.action == FISTS.medium_attack and player.chain_length == 1,
		"medium pressed near the end of the light comes out after it, as a new attack")


func test_heavy_links_into_light_at_point_blank() -> void:
	var sim := _make_sim(34)
	var dummy := sim.fighters[1]
	var heavy := FISTS.heavy_attack
	var light := FISTS.light_attack
	# The heavy hits on its first AF; light pressed right as the heavy ends.
	var heavy_end := heavy.total_frames() + heavy.hitstop
	var escaped := false
	var schedule := {0: [_input("heavy"), null], heavy_end - 1: [_input("light"), null]}
	for _i in heavy_end + light.startup + 1:
		_run(sim, 1, schedule)
		if sim.tick > heavy.startup and dummy.status != FighterState.Status.HITSTUN:
			escaped = true
	_check(not escaped, "dummy stays in hitstun from the heavy to the light")
	_check(dummy.health() == dummy.stats.max_health - _dmg(heavy) - _dmg(light), "both hit")
	_check(dummy.combo_hits == 2, "it counts as a 2-hit combo")


func test_combo_counter_counts_hits_in_hitstun() -> void:
	var sim := _make_sim()
	var dummy := sim.fighters[1]
	var light := FISTS.light_attack
	var medium := FISTS.medium_attack
	var heavy := FISTS.heavy_attack
	var light_hit := light.startup
	var medium_hit := light_hit + light.hitstop + medium.startup
	var heavy_hit := medium_hit + medium.hitstop + heavy.startup
	_run(sim, light_hit + 1, {0: [_input("light"), null]})
	_check(dummy.combo_hits == 1, "first hit")
	_run(sim, heavy_hit + 1 - sim.tick, {
		light_hit + 1: [_input("light"), null],
		medium_hit + 1: [_input("light"), null],
	})
	_check(dummy.combo_hits == 3, "light, medium, heavy is a 3-hit combo (got %d)" % dummy.combo_hits)


func test_combo_counter_resets_when_hitstun_ends() -> void:
	var sim := _make_sim()
	var dummy := sim.fighters[1]
	var light := FISTS.light_attack
	_run(sim, light.startup + 1, {0: [_input("light"), null]})
	_check(dummy.combo_hits == 1, "hit")
	_run(sim, light.hitstop + light.hitstun + 5)
	_check(dummy.status == FighterState.Status.FREE and dummy.combo_hits == 0, "combo over when free")
	# A light pressed after the target recovered starts a new combo.
	_run(sim, light.startup + 1, {sim.tick: [_input("light"), null]})
	_check(dummy.combo_hits == 1, "a new combo starts at 1")


func test_hook_steps_forward() -> void:
	var sim := _make_sim(400)
	var player := sim.fighters[0]
	var medium := FISTS.medium_attack
	_check(medium.move_distance > 0, "the medium (hook) has a step")
	var x := player.pos.x
	_run(sim, medium.move_start + medium.move_frames, {0: [_input("medium"), null]})
	_check(player.pos.x - x == medium.move_distance * CombatSim.UNITS_PER_PX,
		"stepped %d px forward" % medium.move_distance)
	_run(sim, medium.total_frames())
	_check(player.pos.x - x == medium.move_distance * CombatSim.UNITS_PER_PX, "no more movement after the step")


func test_dodge_travels_its_distance() -> void:
	var sim := _make_sim(400)
	var player := sim.fighters[0]
	var dodge := PLAYER.dodge
	_run(sim, dodge.total_frames(), {0: [_input("dodge", 0)]})
	_check(player.pos.x == dodge.move_distance * CombatSim.UNITS_PER_PX, "dodged %d px" % dodge.move_distance)


## Runs `button` from the player at the dummy and returns how far the dummy
## moved along x, in pixels, once the push is over.
func _push_after(button: String, dummy_rank := FighterStats.Rank.NORMAL) -> int:
	# Body edges 16 px apart, so a pull-in has room.
	var sim := _make_sim(PLAYER.body_radius + DUMMY.body_radius + 16, dummy_rank)
	var dummy := sim.fighters[1]
	var x := dummy.pos.x
	_run(sim, 80, {0: [_input(button), null]})
	return (dummy.pos.x - x) / CombatSim.UNITS_PER_PX


func test_hit_pushes_back_flinching_target() -> void:
	var light := FISTS.light_attack
	_check(light.push_distance > 0, "the light pushes back")
	_check(_push_after("light") == light.push_distance, "pushed back %d px" % light.push_distance)


func test_heavy_pulls_target_in() -> void:
	var sim := _make_sim(80)
	var dummy := sim.fighters[1]
	var heavy := FISTS.heavy_attack
	_check(heavy.push_distance < 0, "the heavy pulls in")
	var x := dummy.pos.x
	_run(sim, 80, {0: [_input("heavy"), null]})
	_check(dummy.pos.x - x == heavy.push_distance * CombatSim.UNITS_PER_PX, "pulled in %d px" % -heavy.push_distance)


func test_no_push_on_parry() -> void:
	var sim := _make_sim()
	var dummy := sim.fighters[1]
	dummy.stats.weapon = FISTS
	var x := dummy.pos.x
	_run(sim, 60, {0: [_input("light"), _input("defense")]})
	_check(dummy.status != FighterState.Status.HITSTUN and dummy.health() == dummy.stats.max_health, "parried")
	_check(dummy.pos.x == x, "a parried attack doesn't push")


func test_no_push_without_flinch() -> void:
	_check(_push_after("light", FighterStats.Rank.ELITE) == 0, "an elite hit by a light isn't pushed")
	_check(_push_after("heavy", FighterStats.Rank.ELITE) == FISTS.heavy_attack.push_distance,
		"an elite hit by a heavy is")


func test_chain_and_link_combo_from_max_light_range() -> void:
	var light := FISTS.light_attack
	var medium := FISTS.medium_attack
	var heavy := FISTS.heavy_attack
	# Body edges exactly the light's reach apart.
	var sim := _make_sim(PLAYER.body_radius + DUMMY.body_radius + light.reach)
	var dummy := sim.fighters[1]
	var light_hit := light.startup
	var medium_hit := light_hit + light.hitstop + medium.startup
	var heavy_hit := medium_hit + medium.hitstop + heavy.startup
	var heavy_end := heavy_hit - heavy.startup + heavy.total_frames() + heavy.hitstop
	var schedule := {
		0: [_input("light"), null],
		light_hit + 1: [_input("light"), null],
		medium_hit + 1: [_input("light"), null],
		heavy_end - 1: [_input("light"), null],
	}
	var escaped := false
	for _i in heavy_end + light.startup + 1:
		_run(sim, 1, schedule)
		if sim.tick > light_hit and dummy.status != FighterState.Status.HITSTUN:
			escaped = true
	_check(not escaped, "light, medium, heavy, then the light link all combo")
	_check(dummy.combo_hits == 4, "4-hit combo (got %d)" % dummy.combo_hits)


func test_armor_defense_reduces_damage() -> void:
	var sim := _make_sim()
	var dummy := sim.fighters[1]
	dummy.stats.chest = LEATHER_CHEST
	var a := FISTS.light_attack
	var defense := dummy.stats.total_defense()
	_check(defense == LEATHER_CHEST.defense, "the chest's defense counts")
	_run(sim, a.startup + 1, {0: [_input("light"), null]})
	var expected := _dmg(a) * 1000 * CONFIG.defense_scale / (CONFIG.defense_scale + defense)
	_check(dummy.stats.max_health * 1000 - dummy.health_milli == expected, "damage reduced by defense")
	_check(expected < _dmg(a) * 1000, "and it is less than the raw damage")


func test_leather_set_stats() -> void:
	var worn := BRIGAND.armor()
	_check(worn.size() == 4, "the Brigand wears all 4 pieces")
	var slots: Array[int] = []
	for piece in worn:
		slots.append(piece.slot)
		_check(piece.rarity == ArmorData.Rarity.NORMAL, "%s is Normal rarity" % piece.display_name)
	_check(slots == [ArmorData.Slot.HELM, ArmorData.Slot.GLOVES, ArmorData.Slot.CHEST, ArmorData.Slot.PANTS],
		"one piece per slot, in the right slots")
	_check(BRIGAND.total_defense() == 10, "set defense 10")
	# Equip weight counts the armor (11) and the weapons (the Club).
	_check(BRIGAND.equip_weight() == 11 + BRIGAND.weapon.weight, "equip weight: armor 11 + the Club")


func test_brigand_chief_iron_helm_stats() -> void:
	_check(IRON_HELM.id == &"brigand_chief_iron_helm", "id matches its art folder")
	_check(IRON_HELM.slot == ArmorData.Slot.HELM, "a helm")
	_check(IRON_HELM.rarity == ArmorData.Rarity.RARE, "Rare")
	# Heavy (iron) tier: 3x the Leather Cap's defense for 4x its weight.
	_check(IRON_HELM.defense == 3 * LEATHER_HELM.defense and IRON_HELM.defense == 6, "defense 6")
	_check(IRON_HELM.weight == 4 * LEATHER_HELM.weight and IRON_HELM.weight == 8, "weight 8")


func test_iron_helm_reduces_damage() -> void:
	var sim := _make_sim()
	var dummy := sim.fighters[1]
	# The iron helm with the rest of the leather set: 6 + 1 + 4 + 3 = 14.
	dummy.stats.helm = IRON_HELM
	dummy.stats.gloves = preload("res://data/armor/leather/gloves.tres")
	dummy.stats.chest = LEATHER_CHEST
	dummy.stats.pants = preload("res://data/armor/leather/pants.tres")
	_check(dummy.stats.total_defense() == 14, "total defense 14")
	_check(dummy.stats.equip_weight() == 17 + dummy.stats.weapon.weight, "armor weight 17, plus the weapon")
	var a := FISTS.light_attack
	_run(sim, a.startup + 1, {0: [_input("light"), null]})
	var taken := dummy.stats.max_health * 1000 - dummy.health_milli
	_check(taken == _dmg(a) * 1000 * CONFIG.defense_scale / (CONFIG.defense_scale + 14),
		"damage x 100 / 114")
	_check(taken < _dmg(a) * 1000 * 90 / 100, "about 12% less damage")


## Every entry of the Training Room's Character tab catalog follows the design rules
## in docs/content/balance.md.
## The 2026-10-16 Skill review gave crowd control to archetypes and categories
## that had none (see docs/content/skill-charts.md).
## The star chart redo (2026-10-16): crowd control in every archetype's Specials,
## Supers and Ultimates, not just a few Skills.
func test_skill_review_crowd_control() -> void:
	for p in CATALOG.presets:
		var lists := {"Specials": [p.learned_specials, 3], "Supers": [p.learned_supers, 4],
			"Ultimates": [p.learned_ultimates, 2]}
		for cat in lists:
			var with_cc := 0
			for a in lists[cat][0]:
				var stage: ActionData = a
				while stage:
					if stage.hit_status:
						with_cc += 1
						break
					stage = stage.next_action
			_check(with_cc >= lists[cat][1], "%s: %d %s with crowd control (want %d)"
				% [p.display_name, with_cc, cat, lists[cat][1]])


func test_training_catalog_follows_design_rules() -> void:
	for w in CATALOG.weapons:
		var moves := [w.light_attack, w.medium_attack, w.heavy_attack, w.defense]
		_check(not moves.has(null), "%s has all 4 moves" % w.display_name)
		if moves.has(null):
			continue
		var slots := [ActionData.GatlingSlot.LIGHT, ActionData.GatlingSlot.MEDIUM, ActionData.GatlingSlot.HEAVY]
		var poises := [ActionData.Poise.LIGHT, ActionData.Poise.MEDIUM, ActionData.Poise.HEAVY]
		for k in 3:
			var a: ActionData = moves[k]
			_check(a.kind == ActionData.Kind.ATTACK, "%s is an attack" % a.display_name)
			_check(a.gatling_slot == slots[k] and a.poise == poises[k], "%s gatling slot and poise" % a.display_name)
			_check(a.dodge_cancel_on_hit, "%s dodge-cancels on hit" % a.display_name)
			_check((a.auto_face_range > 0) == (k == 0), "%s: only lights set their own proximity lock range" % a.display_name)
		# Seals share the Sunward Seal's holy block.
		var blocks := w.is_shield or w.defense == SEAL.defense
		var defense_kind := ActionData.Kind.BLOCK if blocks else ActionData.Kind.PARRY
		_check(w.defense.kind == defense_kind, "%s: shields and Seals block, weapons parry" % w.display_name)
		if w.is_shield:
			var counter := w.defense.guard_counter
			_check(counter != null and counter.is_guard_counter and w.defense.guard_cancel_frames > 0,
				"%s has a guard counter and a cancel window" % w.display_name)
			if counter:
				_check(counter.invulnerable_from == 0 and counter.invulnerable_frames == counter.startup,
					"%s: the counter is invulnerable through its SF" % w.display_name)
		_check(not (w.is_shield and w.two_handed), "%s: shields are one-handed" % w.display_name)
		# A shield's bash combos inside every one-handed main hand's gatling.
		if w.is_shield:
			for main in CATALOG.weapons:
				if main.is_shield or main.two_handed:
					continue
				_check(main.light_attack.hitstun >= w.medium_attack.startup + 2
					and w.medium_attack.hitstun >= main.heavy_attack.startup + 2,
					"%s + %s gatling combos" % [main.display_name, w.display_name])
		_check(moves[0].hitstun >= moves[1].startup + 2 and moves[1].hitstun >= moves[2].startup + 2,
			"%s gatlings combo (hitstun >= next SF + 2)" % w.display_name)
	for w in CATALOG.weapons:
		_check(not w.types().is_empty(), "%s has a type (and its scaling)" % w.display_name)
		# Held weapons have a weapon.png; wraps worn like gloves have an arm.png.
		_check(ResourceLoader.exists("res://art/weapons/%s/weapon.png" % w.id)
			or ResourceLoader.exists("res://art/weapons/%s/arm.png" % w.id), "%s has art" % w.display_name)
	var ids := {}
	for piece in CATALOG.armor:
		_check(not ids.has(piece.id), "armor id %s is unique" % piece.id)
		ids[piece.id] = true
		var file: String = ["head_S.png", "arm.png", "body_S.png", "legs_S_0.png"][piece.slot]
		_check(ResourceLoader.exists("res://art/armor/%s/%s" % [piece.art_folder(), file]),
			"%s has art for its slot" % piece.display_name)
	for a in CATALOG.specials:
		_check(a.is_special and a.mana_cost > 0 and a.stamina_cost > 0, "%s costs Mana and Stamina" % a.display_name)
		_check(a.gatling_slot == ActionData.GatlingSlot.NONE, "%s has no gatling slot" % a.display_name)
		_check(a.poise <= ActionData.Poise.HEAVY, "%s has light, medium or heavy poise" % a.display_name)
	for a in CATALOG.supers:
		_check(a.super_cost == 1 and a.stamina_cost == 0, "%s costs 1 bar, no Stamina" % a.display_name)
		_check(a.poise == ActionData.Poise.SUPER and a.is_gauge_move, "%s has SUPER poise" % a.display_name)
		_check(a.invulnerable_from == 0 and a.invulnerable_frames == a.startup,
			"%s is invulnerable during SF" % a.display_name)
		_check_follow_ups(a)
	for a in CATALOG.ultimates:
		_check(a.super_cost == 2 and a.stamina_cost == 0, "%s costs 2 bars, no Stamina" % a.display_name)
		_check(a.poise == ActionData.Poise.ULTIMATE and a.is_gauge_move and a.cancels_anything,
			"%s has ULTIMATE poise and cancels anything" % a.display_name)
		_check(a.invulnerable_from == 0 and a.invulnerable_frames == a.startup + a.active,
			"%s is invulnerable during SF and AF" % a.display_name)
		_check_follow_ups(a)


func _check_follow_ups(a: ActionData) -> void:
	var next := a.next_action
	while next:
		_check(next.is_gauge_move and next.poise == a.poise,
			"%s's follow-up %s is a gauge move with the same poise" % [a.display_name, next.display_name])
		_check(next.required_class == a.required_class,
			"%s's follow-up %s has the same class" % [a.display_name, next.display_name])
		next = next.next_action


## Player center-to-center `distance` from the dummy; the dummy can't act.
func _special_sim(distance: int, dummy_rank := FighterStats.Rank.NORMAL) -> CombatSim:
	return _make_sim(distance, dummy_rank)


func test_special_buttons_start_specials_and_cost_mana() -> void:
	for pair in [["x", FIREBALL], ["b", DASH], ["y", DRAGON_PUNCH]]:
		var sim := _special_sim(400)
		var player := sim.fighters[0]
		var special: ActionData = pair[1]
		_run(sim, 1, {0: [_input(_promote(sim, pair[0])), null]})
		_check(player.action == special, "%s starts %s" % [pair[0], special.display_name])
		# One tick of Mana regen comes back on the same tick.
		var regen := player.stats.mana_regen_per_second * 1000 / CombatSim.TICKS_PER_SECOND
		_check(player.stats.max_mana * 1000 - player.mana_milli == special.mana_cost * 1000 - regen,
			"%s costs %d Mana" % [special.display_name, special.mana_cost])


func test_special_needs_mana() -> void:
	var sim := _special_sim(400)
	var player := sim.fighters[0]
	player.mana_milli = (FIREBALL.mana_cost - 1) * 1000
	_run(sim, 1, {0: [_input("x"), null]})
	_check(player.status == FighterState.Status.FREE, "no fireball without enough Mana")


func test_weapon_hits_restore_mana_special_hits_dont() -> void:
	var sim := _special_sim(50)
	var player := sim.fighters[0]
	player.mana_milli = 0
	_run(sim, FISTS.light_attack.startup + 1, {0: [_input("light"), null]})
	var gained := player.mana_milli
	_check(gained >= _dmg(FISTS.light_attack) * 1000 * CONFIG.mana_gain_percent / 100 - 100,
		"a light hit restores Mana (got %d)" % gained)
	var sim2 := _special_sim(50)
	var p2 := sim2.fighters[0]
	_run(sim2, 60, {0: [_input(_promote(sim2, "y")), null]})
	_check(sim2.fighters[1].health() < sim2.fighters[1].stats.max_health, "the dragon punch hit")
	_check(p2.mana_milli <= (p2.stats.max_mana - DRAGON_PUNCH.mana_cost) * 1000 + 60 * 3 * 1000 / 60,
		"a special hit restores no Mana beyond regen")


func test_fireball_flies_and_hits_with_light_poise() -> void:
	var sim := _special_sim(300)
	var player := sim.fighters[0]
	var dummy := sim.fighters[1]
	_run(sim, FIREBALL.startup, {0: [_input("x"), null]})
	_check(sim.projectiles.is_empty(), "nothing during SF")
	_run(sim, 1)
	_check(sim.projectiles.size() == 1, "fired on the first AF")
	var events := _run(sim, 80)
	_check(_has_event(events, "hit"), "the fireball hit the dummy 300 px away")
	_check(sim.projectiles.is_empty(), "and is gone")
	_check(dummy.health() == dummy.stats.max_health - _dmg(FIREBALL), "special damage")
	_check(player.hitstop_ticks == 0, "the shooter doesn't freeze")
	_check(FIREBALL.poise == ActionData.Poise.LIGHT, "light poise")
	# An elite ignores light poise: no flinch.
	var elite := _special_sim(300, FighterStats.Rank.ELITE)
	var hit_elite := false
	for _i in 100:
		_run(elite, 1, {0: [_input("x"), null]})
		hit_elite = hit_elite or elite.fighters[1].health() < elite.fighters[1].stats.max_health
		_check(elite.fighters[1].status != FighterState.Status.HITSTUN, "an elite doesn't flinch from it")
	_check(hit_elite, "the fireball hit the elite")


func test_fireball_can_be_parried() -> void:
	var sim := _special_sim(200)
	var dummy := sim.fighters[1]
	dummy.stats.weapon = FISTS
	var parry_pressed := false
	var events: Array[Dictionary] = []
	events.append_array(_run(sim, 1, {0: [_input("x"), null]}))
	for _i in 80:
		# Early enough for the parry's SF to pass before the fireball arrives.
		var close := not sim.projectiles.is_empty() and absi(sim.projectiles[0].pos.x - dummy.pos.x) < 5500
		if close and not parry_pressed:
			parry_pressed = true
			events.append_array(_run(sim, 1, {sim.tick: [null, _input("defense")]}))
		else:
			events.append_array(_run(sim, 1))
	_check(_has_event(events, "parry"), "parried")
	_check(dummy.health() == dummy.stats.max_health, "no damage")
	_check(sim.projectiles.is_empty(), "the parried fireball is gone")


func test_fireball_passes_through_a_dodge() -> void:
	var sim := _special_sim(200)
	var dummy := sim.fighters[1]
	dummy.stats.dodge = PLAYER.dodge
	var dodged := false
	var events: Array[Dictionary] = []
	events.append_array(_run(sim, 1, {0: [_input("x"), null]}))
	for _i in 80:
		# Dodge just before the fireball would touch the dummy's body.
		var touch := (FIREBALL.projectile.radius + dummy.stats.body_radius + 10) * CombatSim.UNITS_PER_PX
		var close := not sim.projectiles.is_empty() and absi(sim.projectiles[0].pos.x - dummy.pos.x) < touch
		if close and not dodged:
			dodged = true
			# Dodge forward, through the fireball.
			events.append_array(_run(sim, 1, {sim.tick: [null, _input("dodge")]}))
		else:
			events.append_array(_run(sim, 1))
	_check(_has_event(events, "evade"), "the fireball passed through the dodge")
	_check(dummy.health() == dummy.stats.max_health, "no damage")


func test_lightning_dash_passes_through_and_hits() -> void:
	var sim := _special_sim(70)
	var player := sim.fighters[0]
	var dummy := sim.fighters[1]
	var events := _run(sim, DASH.total_frames() + DASH.hitstop + 2, {0: [_input("b"), null]})
	_check(_has_event(events, "hit"), "the dash hit")
	_check(player.pos.x > dummy.pos.x, "the dasher ended up past the dummy")
	# Movement frozen by the hit freeze must not be applied twice.
	_check(player.pos.x == DASH.move_distance * CombatSim.UNITS_PER_PX,
		"travelled the fixed distance (%d)" % player.pos.x)
	_check(dummy.health() == dummy.stats.max_health - _dmg(DASH), "hit once")


func test_lightning_dash_links_into_light_when_spaced() -> void:
	var sim := _special_sim(100)
	var dummy := sim.fighters[1]
	var dash_end := DASH.total_frames() + DASH.hitstop
	# Light pressed as the dash ends, holding the stick back toward the dummy.
	var schedule := {0: [_input("b"), null], dash_end - 1: [_input("light", 4), null]}
	for k in range(dash_end, dash_end + 4):
		schedule[k] = [_input("", 4), null]
	var hit_at := -1
	var escaped := false
	for _i in dash_end + FISTS.light_attack.startup + 2:
		_run(sim, 1, schedule)
		if hit_at < 0 and dummy.status == FighterState.Status.HITSTUN:
			hit_at = sim.tick
		elif hit_at >= 0 and dummy.status != FighterState.Status.HITSTUN:
			escaped = true
	_check(hit_at >= 0, "the dash hit")
	_check(not escaped, "the dummy stays in hitstun until the turn-around light")
	_check(dummy.combo_hits == 2, "dash, light: a 2-hit combo (got %d)" % dummy.combo_hits)


func test_dragon_punch_invulnerable_during_startup() -> void:
	_check(DRAGON_PUNCH.invulnerable_from == 0 and DRAGON_PUNCH.invulnerable_frames == DRAGON_PUNCH.startup,
		"invulnerable for exactly its SF")
	var sim := _special_sim(50)
	var player := sim.fighters[0]
	var strike := DUMMY.weapon.light_attack
	# The dummy's strike becomes active on the dragon punch's first frame.
	var events := _run(sim, strike.startup + 1, {
		0: [null, _input("light", 4)],
		strike.startup: [_input(_promote(sim, "y")), null],
	})
	_check(_has_event(events, "evade"), "the strike went through the dragon punch's SF")
	_check(player.health() == PLAYER.max_health, "no damage taken")
	_run(sim, DRAGON_PUNCH.startup)
	_check(not player.is_invulnerable(), "no longer invulnerable once active")


func test_dragon_punch_knocks_back_hard_and_is_punishable() -> void:
	var sim := _special_sim(50)
	var player := sim.fighters[0]
	var dummy := sim.fighters[1]
	var x := dummy.pos.x
	_run(sim, 60, {0: [_input(_promote(sim, "y")), null]})
	_check(dummy.health() == dummy.stats.max_health - _dmg(DRAGON_PUNCH), "high damage")
	_check(dummy.pos.x - x >= DRAGON_PUNCH.push_distance * CombatSim.UNITS_PER_PX, "knocked back far")
	_check(DRAGON_PUNCH.startup <= 3, "low startup")
	_check(DRAGON_PUNCH.recovery > DRAGON_PUNCH.hitstun, "recovery outlasts the hitstun: punishable even on hit")
	_check(player.status == FighterState.Status.ACTION, "still recovering after the target is free")


func test_heavy_cancels_into_special_on_contact() -> void:
	var sim := _special_sim(50)
	var player := sim.fighters[0]
	var heavy := FISTS.heavy_attack
	_run(sim, heavy.startup + 1, {0: [_input("heavy"), null]})
	_check(player.hit_landed, "the heavy hit")
	_run(sim, heavy.hitstop, {sim.tick: [_input(_promote(sim, "y")), null]})
	_check(player.action == DRAGON_PUNCH, "the heavy canceled into the dragon punch")
	_check(player.chain_length == 2, "it continues the chain")


func test_a_light_cancels_into_a_special_on_hit() -> void:
	var sim := _special_sim(50)
	var player := sim.fighters[0]
	var light := FISTS.light_attack
	_run(sim, light.startup + 1, {0: [_input("light"), null]})
	_check(player.hit_landed, "the light hit")
	_run(sim, light.hitstop, {sim.tick: [_input("x"), null]})
	_check(player.action != null and player.action.is_special, "the Normal canceled into a Special")


## The cone: a target off to the side, out of the box, is still in reach
## of a Normal, and a Skill's hitbox stays the box.
func test_the_cone_reaches_off_axis_targets() -> void:
	var sim := _make_sim(200)
	var light := FISTS.light_attack
	var reach := (sim.fighters[0].stats.radius() + light.reach) * CombatSim.UNITS_PER_PX
	var t := sim.fighters[1]
	t.pos = Vector2i(reach * 3 / 4, light.half_width * CombatSim.UNITS_PER_PX + t.stats.radius() * CombatSim.UNITS_PER_PX + reach / 4)
	sim.fighters[0].action = light
	sim.fighters[0].facing = 0
	_check(sim.cone_percent_of(light) > 0, "a Normal has a cone")
	_check(sim.hitbox_contains(sim.fighters[0], t), "the cone reaches a target off the box")
	t.pos.y *= 4
	_check(not sim.hitbox_contains(sim.fighters[0], t), "but not one far outside it")


func test_no_special_cancel_on_whiff() -> void:
	var sim := _special_sim(400)
	var player := sim.fighters[0]
	var heavy := FISTS.heavy_attack
	_run(sim, heavy.startup + 1, {0: [_input("heavy"), null]})
	_run(sim, 1, {sim.tick: [_input(_promote(sim, "y")), null]})
	_check(player.action == heavy, "no cancel on whiff")


## The Wizard's heavies fire a bolt with a 2-frame AF, over before the bolt
## lands: its contact opens the Skill cancel for the rest of the heavy.
func test_projectile_heavy_cancels_into_skills_on_contact() -> void:
	var staff: WeaponData = load("res://data/weapons/staff/staff.tres")
	for weapon in [WAND, staff]:
		for button in ["x", "s1"]:
			# Past the heavy's melee hitbox (2 body lengths), so the bolt lands.
			var sim := _preset_sim(WIZARD, 250)
			var player := sim.fighters[0]
			player.stats.weapon = weapon
			player.stats.off_hand = CATALYST if weapon == WAND else null
			player.super_milli = sim.super_max_milli()
			var heavy: ActionData = weapon.heavy_attack
			_run(sim, 1, {0: [_input("heavy"), null]})
			while player.action == heavy and not player.projectile_contact:
				_run(sim, 1)
			_check(player.action == heavy and player.phase() == FighterState.Phase.RECOVERY,
				"%s: the bolt lands during the heavy's RF" % heavy.display_name)
			_run(sim, 1, {sim.tick: [_input(button), null]})
			var skill: ActionData = player.specials()[0] if button == "x" else player.supers()[0]
			_check(player.action == skill, "%s cancels into %s" % [heavy.display_name, skill.display_name])
			_check(player.chain_length == 2, "%s: it continues the chain" % heavy.display_name)


func test_no_projectile_heavy_cancel_on_whiff() -> void:
	var sim := _preset_sim(WIZARD, 1000)
	var player := sim.fighters[0]
	player.super_milli = sim.super_max_milli()
	var heavy: ActionData = WAND.heavy_attack
	_run(sim, heavy.startup + heavy.active + 2, {0: [_input("heavy"), null]})
	_run(sim, 1, {sim.tick: [_input("x"), null]})
	_check(player.action == heavy, "no Special cancel on whiff")
	_run(sim, 1, {sim.tick: [_input("s1"), null]})
	_check(player.action == heavy, "no Super cancel on whiff")


## Player with Ground Slam on X (and `weapon`, Fists if null); the dummy at
## (`x`, `y`) can't act.
func _slam_sim(x: int, y := 0, weapon: WeaponData = null) -> CombatSim:
	var sim := _make_sim(x)
	sim.fighters[1].pos = Vector2i(x, y) * CombatSim.UNITS_PER_PX
	var stats: FighterStats = PLAYER.duplicate()
	var specials: Array[ActionData] = [GROUND_SLAM, null, null]
	stats.specials = specials
	stats.weapon = weapon
	sim.fighters[0].stats = stats
	return sim


## Center-to-center distance for a body-edge gap between player and dummy.
func _gap_to_x(gap: int) -> int:
	return PLAYER.body_radius + DUMMY.body_radius + gap


func test_ground_slam_costs_mana_only() -> void:
	var sim := _slam_sim(400)
	var player := sim.fighters[0]
	_run(sim, 1, {0: [_input("x"), null]})
	_check(player.action == GROUND_SLAM, "x starts the ground slam")
	var mana_regen := player.stats.mana_regen_per_second * 1000 / CombatSim.TICKS_PER_SECOND
	_check(player.stats.max_mana * 1000 - player.mana_milli == GROUND_SLAM.mana_cost * 1000 - mana_regen,
		"costs %d Mana" % GROUND_SLAM.mana_cost)
	_check(player.stats.max_stamina * 1000 - player.stamina_milli == 0, "costs no Stamina")
	var no_mana := _slam_sim(400)
	no_mana.fighters[0].mana_milli = (GROUND_SLAM.mana_cost - 1) * 1000
	_run(no_mana, 1, {0: [_input("x"), null]})
	_check(no_mana.fighters[0].status == FighterState.Status.FREE, "no slam without enough Mana")
	var no_stamina := _slam_sim(400)
	no_stamina.fighters[0].stamina_milli = 0
	_run(no_stamina, 1, {0: [_input("x"), null]})
	_check(no_stamina.fighters[0].action == GROUND_SLAM, "the slam needs no Stamina")


func test_ground_slam_leaps_forward_before_hitting() -> void:
	var sim := _slam_sim(400)
	var player := sim.fighters[0]
	_run(sim, GROUND_SLAM.startup, {0: [_input("x"), null]})
	_check(player.pos.x == GROUND_SLAM.move_distance * CombatSim.UNITS_PER_PX,
		"the whole leap happens during SF (%d)" % player.pos.x)
	_run(sim, GROUND_SLAM.active + GROUND_SLAM.recovery)
	_check(player.pos.x == GROUND_SLAM.move_distance * CombatSim.UNITS_PER_PX, "and no further")
	_check(player.status == FighterState.Status.FREE, "over after SF + AF + RF")


func test_ground_slam_hits_hard_at_its_range() -> void:
	var max_gap := GROUND_SLAM.move_distance + GROUND_SLAM.reach
	var sim := _slam_sim(_gap_to_x(max_gap))
	var dummy := sim.fighters[1]
	var events := _run(sim, GROUND_SLAM.startup + 1, {0: [_input("x"), null]})
	_check(_has_event(events, "hit"), "hits on its first AF at %d px" % max_gap)
	_check(dummy.health() == dummy.stats.max_health - _dmg(GROUND_SLAM), "special damage")
	_check(dummy.status == FighterState.Status.HITSTUN, "the dummy flinches")
	var x := dummy.pos.x
	_run(sim, GROUND_SLAM.hitstop + GROUND_SLAM.push_frames)
	_check(dummy.pos.x - x == GROUND_SLAM.push_distance * CombatSim.UNITS_PER_PX, "pushed back")
	# One pixel further: out of range.
	var far := _slam_sim(_gap_to_x(max_gap + 1))
	_check(not _has_event(_run(far, GROUND_SLAM.total_frames(), {0: [_input("x"), null]}), "hit"),
		"whiffs past its range")
	# Heavy poise: a Champion flinches, an Elite doesn't.
	var champ := _slam_sim(_gap_to_x(40))
	champ.fighters[1].stats.rank = FighterStats.Rank.CHAMPION
	_run(champ, GROUND_SLAM.startup + 1, {0: [_input("x"), null]})
	_check(champ.fighters[1].status == FighterState.Status.HITSTUN, "a Champion flinches")
	var boss := _slam_sim(_gap_to_x(40))
	boss.fighters[1].stats.rank = FighterStats.Rank.BOSS
	_run(boss, GROUND_SLAM.startup + 1, {0: [_input("x"), null]})
	_check(boss.fighters[1].status != FighterState.Status.HITSTUN, "a Boss doesn't")


func test_ground_slam_hits_wide() -> void:
	# Off to the side: outside the Fists heavy's width, inside the slam's.
	var side := DUMMY.body_radius + GROUND_SLAM.half_width - 2
	_check(side > DUMMY.body_radius + FISTS.heavy_attack.half_width, "wider than the Fists heavy")
	var sim := _slam_sim(GROUND_SLAM.move_distance + 40, side)
	var events := _run(sim, GROUND_SLAM.startup + 1, {0: [_input("x"), null]})
	_check(_has_event(events, "hit"), "hits a target %d px to the side" % side)


func test_ground_slam_is_punishable_on_parry() -> void:
	var sim := _slam_sim(_gap_to_x(80))
	var player := sim.fighters[0]
	var dummy := sim.fighters[1]
	dummy.stats.weapon = FISTS
	var parry := FISTS.defense
	var schedule := {0: [_input("x"), null],
		GROUND_SLAM.startup - parry.startup: [null, _input("defense", 4)]}
	var events := _run(sim, GROUND_SLAM.startup + 1, schedule)
	_check(_has_event(events, "parry"), "parried")
	_check(dummy.health() == dummy.stats.max_health, "no damage")
	# The parrier hits back with a heavy as soon as its blockstun ends.
	var punished := false
	for _i in 60:
		var press := dummy.status == FighterState.Status.FREE and dummy.action == null
		var e := _run(sim, 1, {sim.tick: [null, _input("heavy", 4) if press else null]})
		for ev in e:
			if ev.type == "hit" and ev.target == 0:
				punished = true
	_check(punished, "a heavy punishes it after the parry")
	_check(player.health() < PLAYER.max_health, "the slammer took damage")


func test_heavy_cancels_into_ground_slam_combo() -> void:
	# Fists heavy (pulls in) and Club heavy (pushes back 30) at max reach.
	var club: WeaponData = BRIGAND.weapon
	for weapon in [FISTS, club]:
		var heavy: ActionData = weapon.heavy_attack
		var sim := _slam_sim(_gap_to_x(heavy.reach), 0, weapon)
		var player := sim.fighters[0]
		var dummy := sim.fighters[1]
		_run(sim, heavy.startup + 1, {0: [_input("heavy"), null]})
		_check(player.hit_landed, "%s heavy hit" % weapon.display_name)
		var escaped := false
		for _i in GROUND_SLAM.startup + heavy.hitstop + 4:
			_run(sim, 1, {sim.tick: [_input("x"), null]})
			if dummy.status != FighterState.Status.HITSTUN:
				escaped = true
		_check(player.action == GROUND_SLAM, "%s heavy canceled into the slam" % weapon.display_name)
		_check(not escaped, "%s: the dummy stays in hitstun until the slam" % weapon.display_name)
		_check(dummy.combo_hits == 2, "%s heavy, slam: a 2-hit combo (got %d)" % [weapon.display_name, dummy.combo_hits])


func test_infinite_stamina_and_mana() -> void:
	var sim := _make_sim(400)
	var player := sim.fighters[0]
	player.stats.infinite_stamina = true
	player.stats.infinite_mana = true
	_run(sim, 1, {0: [_input("x"), null]})
	_check(player.stamina_milli == PLAYER.max_stamina * 1000, "Stamina refilled the same tick")
	_check(player.mana_milli == PLAYER.max_mana * 1000, "Mana refilled the same tick")
	_check(player.action == FIREBALL, "the special still started")
	var normal := _make_sim(400)
	_run(normal, 1, {0: [_input("x"), null]})
	_check(normal.fighters[0].mana_milli < PLAYER.max_mana * 1000, "without the option, Mana is spent")


const BAR := 100 * 1000


func _gauge_sim(distance: int, bars: int, dummy_rank := FighterStats.Rank.NORMAL) -> CombatSim:
	var sim := _make_sim(distance, dummy_rank)
	sim.fighters[0].super_milli = bars * BAR
	return sim


## Gauge (milli) for `damage` taken by a fighter of `health` max Health, at
## `per_damage_milli` thousandths of a gauge point per point of `damage`, for
## a fighter at `level` (the test fighters are level 1).
func _gauge_for(damage: int, per_damage_milli: int, level := 1) -> int:
	var stats := FighterStats.new()
	stats.level = level
	return damage * per_damage_milli * _rules().super_gain_level_percent(stats) / 100


## The balance target (2026-10-18): the average duel round of the level 30
## presets without Supers and Ultimates (942 dealt and 942 taken per fighter,
## measured with tools/balance_sim.gd gauge=0) builds 3 to 4 bars at 0 Spirit,
## and dealing damage fills twice as fast as taking it.
const AVERAGE_ROUND_DAMAGE := 942


func test_average_round_builds_three_to_four_bars() -> void:
	var dealt := _gauge_for(AVERAGE_ROUND_DAMAGE, CONFIG.super_gain_milli_per_damage, 30)
	var taken := _gauge_for(AVERAGE_ROUND_DAMAGE, CONFIG.super_taken_milli_per_damage, 30)
	_check(dealt + taken >= 3 * BAR and dealt + taken <= 4 * BAR,
		"an average round: 3 to 4 bars (got %d)" % (dealt + taken))
	_check(CONFIG.super_gain_milli_per_damage == 2 * CONFIG.super_taken_milli_per_damage,
		"dealing fills twice as much as taking")
	# In the sim: per point of damage, not in percent of the target's Health.
	var a := _make_sim(300)
	_run(a, 80, {0: [_input("x"), null]})
	var hit := a.fighters[1].stats.max_health * 1000 - a.fighters[1].health_milli
	_check(a.fighters[0].super_milli == hit * CONFIG.super_gain_milli_per_damage / 1000
		* _rules().super_gain_level_percent(a.fighters[0].stats) / 100, "counted per point of damage")


## Low levels deal and take less damage, so their gauge gain gets a level
## factor (2026-10-18): ×1.75 at level 1, sliding down to ×1.0 at level 30.
func test_low_levels_build_super_gauge_faster() -> void:
	var r := _rules()
	var stats := FighterStats.new()
	var percents := []
	for level in [1, 15, 30, 40]:
		stats.level = level
		percents.append(r.super_gain_level_percent(stats))
	_check(percents[0] == r.super_gain_percent_at_first_level, "level 1: the full factor (%d%%)" % percents[0])
	_check(percents[0] > percents[1] and percents[1] > percents[2], "it slides down with level (%s)" % [percents])
	_check(percents[2] == 100 and percents[3] == 100, "level 30 and past it: no bonus")
	# In the sim: the same hit fills a level 1 fighter's gauge more.
	var gains := []
	for level in [1, 30]:
		var sim := _make_sim()
		sim.fighters[0].stats.level = level
		_run(sim, FISTS.light_attack.startup + 1, {0: [_input("light"), null]})
		gains.append(sim.fighters[0].super_milli)
	_check(gains[0] == gains[1] * percents[0] / 100, "a level 1 hit: %d, level 30: %d" % gains)


func test_super_gauge_fills_from_attacks_and_specials() -> void:
	var sim := _make_sim()
	var player := sim.fighters[0]
	_run(sim, FISTS.light_attack.startup + 1, {0: [_input("light"), null]})
	_check(player.super_milli == _gauge_for(_dmg(FISTS.light_attack),
		CONFIG.super_gain_milli_per_damage), "a light hit fills the gauge (%d)" % player.super_milli)
	_check(sim.fighters[1].super_milli == _gauge_for(_dmg(FISTS.light_attack),
		CONFIG.super_taken_milli_per_damage), "and the target's, for the damage taken")
	_check(sim.fighters[1].super_milli < player.super_milli, "less than the attacker's")
	var special := _make_sim(300)
	_run(special, 80, {0: [_input("x"), null]})
	_check(special.fighters[0].super_milli == _gauge_for(_dmg(FIREBALL),
		CONFIG.super_gain_milli_per_damage), "special damage fills it too")
	var sup := _gauge_sim(200, 1)
	_run(sup, 90, {0: [_input("s1"), null]})
	_check(sup.fighters[1].health() < sup.fighters[1].stats.max_health, "the super hit")
	_check(sup.fighters[0].super_milli == 0, "super damage doesn't fill the gauge")
	_check(sup.fighters[1].super_milli == 0, "not even the target's")
	_check(sup.super_max_milli() == 3 * BAR, "3 bars")


func test_super_needs_a_bar_and_costs_no_stamina() -> void:
	var sim := _gauge_sim(400, 0)
	var player := sim.fighters[0]
	player.super_milli = BAR - 1
	_run(sim, 1, {0: [_input("s1"), null]})
	_check(player.status == FighterState.Status.FREE, "no super without a full bar")
	player.super_milli = BAR
	var stamina := player.stamina_milli
	_run(sim, 1, {sim.tick: [_input("s1"), null]})
	_check(player.action == SUPER_FIREBALL, "Super 1 with a bar")
	_check(player.super_milli == 0, "one bar spent")
	_check(player.stamina_milli >= stamina, "no Stamina spent")


func test_super_fireball_is_a_multi_hit_beam() -> void:
	var sim := _gauge_sim(220, 1)
	var dummy := sim.fighters[1]
	var events := _run(sim, 100, {0: [_input("s1"), null]})
	var hits := events.filter(func(e): return e.type == "hit").size()
	_check(hits == SUPER_FIREBALL.projectile.max_hits, "the beam hit %d times (got %d)" % [SUPER_FIREBALL.projectile.max_hits, hits])
	_check(dummy.health() == dummy.stats.max_health - _dmg(SUPER_FIREBALL) * hits, "damage per hit")
	_check(sim.projectiles.is_empty(), "gone after its last hit")


func test_supers_invulnerable_during_startup() -> void:
	for sup in [["s1", SUPER_FIREBALL], ["s2", BARRAGE]]:
		var sim := _gauge_sim(50, 1)
		var strike := DUMMY.weapon.light_attack
		var events := _run(sim, strike.startup + 1, {
			0: [null, _input("light", 4)],
			strike.startup - 1: [_input(_promote(sim, sup[0])), null],
		})
		_check(_has_event(events, "evade"), "%s is invulnerable during its SF" % sup[1].display_name)
		_check(sim.fighters[0].health() == PLAYER.max_health, "no damage taken")


func test_barrage_ends_in_a_finisher_with_pushback() -> void:
	var sim := _gauge_sim(60, 1)
	var dummy := sim.fighters[1]
	var x := dummy.pos.x
	var events := _run(sim, 150, {0: [_input(_promote(sim, "s2")), null]})
	var hits := events.filter(func(e): return e.type == "hit").size()
	var barrage_hits := BARRAGE.active / BARRAGE.rehit_interval
	_check(hits == barrage_hits + 1, "%d barrage hits and the finisher (got %d)" % [barrage_hits, hits])
	var finisher := BARRAGE.next_action
	# The barrage hits pull in a little first; the finisher sends the target flying.
	var pushed := finisher.push_distance + BARRAGE.push_distance * barrage_hits
	_check(dummy.pos.x - x >= pushed * CombatSim.UNITS_PER_PX,
		"pushed back hard (%d px)" % ((dummy.pos.x - x) / CombatSim.UNITS_PER_PX))
	_check(dummy.health() == dummy.stats.max_health - _dmg(BARRAGE) * barrage_hits - _dmg(finisher), "all damage")


func test_super_keeps_its_own_poise_in_a_chain() -> void:
	# A chain started with a light counts as light: an elite ignores it.
	var sim := _gauge_sim(50, 1, FighterStats.Rank.ELITE)
	var dummy := sim.fighters[1]
	var light := FISTS.light_attack
	var medium := FISTS.medium_attack
	var heavy := FISTS.heavy_attack
	var medium_hit := light.startup + light.hitstop + medium.startup
	var heavy_hit := medium_hit + medium.hitstop + heavy.startup
	_run(sim, heavy_hit + 1, {
		0: [_input("light"), null],
		light.startup + 1: [_input("light"), null],
		medium_hit + 1: [_input("light"), null],
	})
	_check(sim.fighters[0].action == heavy and sim.fighters[0].contact, "the heavy landed")
	_check(dummy.status != FighterState.Status.HITSTUN, "the light-poise chain didn't make the elite flinch")
	var flinched := false
	for _i in 30:
		_run(sim, 1, {heavy_hit + 1: [_input(_promote(sim, "s2")), null]})
		flinched = flinched or dummy.status == FighterState.Status.HITSTUN
	_check(sim.fighters[0].chain_length >= 4, "the super continued the chain")
	_check(flinched, "the super's own poise made the elite flinch")


func test_super_replaces_an_action_in_its_startup() -> void:
	var sim := _gauge_sim(400, 1)
	var player := sim.fighters[0]
	_run(sim, 1, {0: [_input("x"), null]})
	_check(player.action == FIREBALL, "fireball started")
	_run(sim, 1, {1: [_input("s1"), null]})
	_check(player.action == SUPER_FIREBALL, "the super replaced the fireball during its SF")
	_check(player.mana_milli >= (PLAYER.max_mana - 1) * 1000, "the fireball's Mana came back")
	# Not once the action is past its SF.
	var late := _gauge_sim(400, 1)
	_run(late, FIREBALL.startup + 1, {0: [_input("x"), null]})
	_run(late, 1, {late.tick: [_input("s1"), null]})
	_check(late.fighters[0].action == FIREBALL, "no replacement after the SF")


func test_dodge_cancels_into_super_at_any_point() -> void:
	var sim := _gauge_sim(400, 1)
	var player := sim.fighters[0]
	_run(sim, 15, {0: [_input("dodge"), null]})
	_check(player.action == PLAYER.dodge, "still dodging, well past its first frame")
	_run(sim, 1, {sim.tick: [_input("s1"), null]})
	_check(player.action == SUPER_FIREBALL, "the dodge canceled into Super 1")


## A dummy `distance` px away (center to center), the player with Whirlwind
## on Super 2 and `bars` bars.
func _whirlwind_sim(distance: int, bars: int) -> CombatSim:
	var sim := _gauge_sim(distance, bars)
	var stats: FighterStats = PLAYER.duplicate()
	var supers: Array[ActionData] = [SUPER_FIREBALL, WHIRLWIND]
	stats.supers = supers
	sim.fighters[0].stats = stats
	return sim


func test_whirlwind_needs_a_bar_and_costs_no_stamina() -> void:
	var sim := _whirlwind_sim(400, 0)
	var player := sim.fighters[0]
	player.super_milli = BAR - 1
	_run(sim, 1, {0: [_input(_promote(sim, "s2")), null]})
	_check(player.status == FighterState.Status.FREE, "no Whirlwind without a full bar")
	player.super_milli = 2 * BAR
	var stamina := player.stamina_milli
	_run(sim, 1, {sim.tick: [_input(_promote(sim, "s2")), null]})
	_check(player.action == WHIRLWIND, "Super 2 starts the Whirlwind")
	_check(player.super_milli == BAR, "exactly one bar spent")
	_check(player.stamina_milli >= stamina, "no Stamina spent")


func test_whirlwind_invulnerable_during_startup() -> void:
	var sim := _whirlwind_sim(50, 1)
	var player := sim.fighters[0]
	var strike := DUMMY.weapon.light_attack
	# The dummy's strike becomes active on the Whirlwind's last SF frame.
	var events := _run(sim, strike.startup + 1, {
		0: [null, _input("light", 4)],
		strike.startup - WHIRLWIND.startup + 1: [_input(_promote(sim, "s2")), null],
	})
	_check(_has_event(events, "evade"), "the strike went through the Whirlwind's SF")
	_check(player.health() == PLAYER.max_health, "no damage taken")
	# Exactly its SF: still invulnerable on the last SF frame, hittable on the first AF frame.
	var alone := _whirlwind_sim(400, 1)
	_run(alone, WHIRLWIND.startup, {0: [_input(_promote(alone, "s2")), null]})
	_check(alone.fighters[0].action_tick == WHIRLWIND.startup and not alone.fighters[0].is_invulnerable(),
		"hittable once its AF starts")
	var last_sf := _whirlwind_sim(400, 1)
	_run(last_sf, WHIRLWIND.startup - 1, {0: [_input(_promote(last_sf, "s2")), null]})
	_check(last_sf.fighters[0].is_invulnerable(), "invulnerable on its last SF frame")


func test_whirlwind_spins_through_with_several_hits() -> void:
	var sim := _whirlwind_sim(60, 1)
	var player := sim.fighters[0]
	var dummy := sim.fighters[1]
	var max_hits := WHIRLWIND.active / WHIRLWIND.rehit_interval
	var hits := 0
	var combo := 0
	for _i in 120:
		var events := _run(sim, 1, {0: [_input(_promote(sim, "s2")), null]})
		hits += events.filter(func(e): return e.type == "hit").size()
		combo = maxi(combo, dummy.combo_hits)
	_check(hits == max_hits, "%d hits (got %d)" % [max_hits, hits])
	_check(combo == max_hits, "all in one combo (got %d)" % combo)
	_check(dummy.health() == dummy.stats.max_health - _dmg(WHIRLWIND) * max_hits,
		"total damage %d" % (_dmg(WHIRLWIND) * max_hits))
	_check(player.pos.x > dummy.pos.x, "the spin ended on the far side of the dummy")
	_check(player.status == FighterState.Status.FREE, "recovered")


func test_whirlwind_is_not_minus_on_hit() -> void:
	var sim := _whirlwind_sim(60, 1)
	var player := sim.fighters[0]
	var dummy := sim.fighters[1]
	var hit := false
	var dummy_free := -1
	var player_free := -1
	for _i in 120:
		var events := _run(sim, 1, {0: [_input(_promote(sim, "s2")), null]})
		hit = hit or _has_event(events, "hit")
		if hit and dummy_free < 0 and dummy.status == FighterState.Status.FREE:
			dummy_free = sim.tick
		if hit and player_free < 0 and player.status == FighterState.Status.FREE:
			player_free = sim.tick
	_check(player_free >= 0 and dummy_free >= 0, "both recovered")
	_check(player_free <= dummy_free, "the player recovers first on hit (%d vs %d)" % [player_free, dummy_free])


func test_whirlwind_combos_after_a_heavy() -> void:
	_check(WHIRLWIND.startup < FISTS.heavy_attack.hitstun, "SF under the Fists heavy's hitstun")
	var sim := _whirlwind_sim(80, 1)
	var dummy := sim.fighters[1]
	var heavy := FISTS.heavy_attack
	var schedule := {0: [_input("heavy"), null]}
	for t in range(heavy.startup + 1, heavy.startup + heavy.hitstop + 2):
		schedule[t] = [_input(_promote(sim, "s2")), null]
	var hit_at := -1
	var escaped := false
	var combo := 0
	for _i in 150:
		_run(sim, 1, schedule)
		if hit_at < 0 and dummy.status == FighterState.Status.HITSTUN:
			hit_at = sim.tick
		elif hit_at >= 0 and combo < 2 and dummy.status != FighterState.Status.HITSTUN:
			escaped = true
		combo = maxi(combo, dummy.combo_hits)
	_check(sim.fighters[0].chain_length >= 2, "the Whirlwind canceled the heavy")
	_check(not escaped, "the dummy stays in hitstun until the Whirlwind connects")
	_check(combo == 1 + WHIRLWIND.active / WHIRLWIND.rehit_interval,
		"heavy and every Whirlwind hit in one combo (got %d)" % combo)


func test_ultimate_needs_two_bars_and_cancels_anything() -> void:
	var sim := _gauge_sim(400, 1)
	var player := sim.fighters[0]
	_run(sim, 1, {0: [_input("ult"), null]})
	_check(player.status == FighterState.Status.FREE, "no Ultimate with 1 bar")
	player.super_milli = 2 * BAR
	# Whiff a light and cancel its recovery.
	var light := FISTS.light_attack
	_run(sim, light.startup + light.active + 1, {sim.tick: [_input("light"), null]})
	_check(player.phase() == FighterState.Phase.RECOVERY and not player.contact, "in a whiffed light's RF")
	_run(sim, 1, {sim.tick: [_input("ult"), null]})
	_check(player.action == RAGE_GRAB, "the Ultimate canceled the whiff")
	_check(player.super_milli == 0, "2 bars spent")


func test_ultimate_grab_pulls_in_and_enrages_on_contact() -> void:
	var sim := _gauge_sim(150, 3)
	var player := sim.fighters[0]
	var dummy := sim.fighters[1]
	player.stamina_milli = 0
	player.mana_milli = 0
	var hit_tick := -1
	for _i in 60:
		_run(sim, 1, {0: [_input("ult"), null]})
		if hit_tick < 0 and dummy.status == FighterState.Status.HITSTUN:
			hit_tick = sim.tick
	_check(hit_tick >= 0, "the grab connected from 150 px away")
	_check(player.buff == ENRAGED, "enraged")
	_check(player.stamina_milli >= (PLAYER.max_stamina - 5) * 1000 and player.mana_milli >= (PLAYER.max_mana - 5) * 1000,
		"Stamina and Mana refilled on contact")
	_check(sim.gap_px(player, dummy) <= 10, "the target is pulled in close (gap %d)" % sim.gap_px(player, dummy))
	_check(player.pos.x < (RAGE_GRAB.move_distance - 30) * CombatSim.UNITS_PER_PX, "the dash stopped on contact")


func test_ultimate_whiff_does_not_enrage() -> void:
	var sim := _gauge_sim(700, 3)
	_run(sim, RAGE_GRAB.total_frames() + 2, {0: [_input("ult"), null]})
	_check(sim.fighters[0].buff == null, "no Enraged without contact")


func test_heavy_follows_up_after_the_grab() -> void:
	var sim := _gauge_sim(150, 3)
	var player := sim.fighters[0]
	var dummy := sim.fighters[1]
	var grabbed := false
	var escaped := false
	var heavy_pressed := false
	var most_hits := 0
	for _i in 120:
		var schedule := {0: [_input("ult"), null]}
		# Heavy pressed on the grab's last frame, the earliest the buffer keeps it.
		if (grabbed and not heavy_pressed and player.action == RAGE_GRAB
				and player.action_tick == RAGE_GRAB.total_frames() - 1):
			schedule[sim.tick] = [_input("heavy"), null]
			heavy_pressed = true
		_run(sim, 1, schedule)
		most_hits = maxi(most_hits, dummy.combo_hits)
		if dummy.status == FighterState.Status.HITSTUN:
			grabbed = true
		elif grabbed and most_hits < 2:
			escaped = true
	_check(grabbed, "grabbed")
	_check(not escaped, "the dummy stays in hitstun until the heavy")
	_check(most_hits >= 2, "grab, heavy: a 2-hit combo (got %d)" % most_hits)


## Every buff's effects are BuffTiers steps (decided 2026-10-18), so each
## shows as an icon with 1 to 3 arrows.
func test_every_buff_is_on_a_tier() -> void:
	var tiers: BuffTiers = preload("res://data/buff_tiers.tres")
	var count := 0
	for dir in ["res://data/specials/", "res://data/supers/"]:
		for file in DirAccess.get_files_at(dir):
			if not file.ends_with(".tres"):
				continue
			var b = load(dir + file)
			if not b is BuffData:
				continue
			count += 1
			for e in BuffTiers.Effect.values():
				_check(BuffTiers.amount(b, e) == 0 or tiers.tier(b, e) != 0,
					"%s: %s %d is a tier" % [b.id, BuffTiers.Effect.keys()[e], BuffTiers.amount(b, e)])
			_check(not tiers.tiers(b).is_empty(), "%s gives an effect" % b.id)
	_check(count > 100, "found the buffs (%d)" % count)


func test_a_refill_tier_refills_its_share() -> void:
	var sim := _make_sim()
	var player := sim.fighters[0]
	var b := BuffData.new()
	b.refill_stamina_percent = 33
	b.refill_mana_percent = 66
	player.stamina_milli = 0
	player.mana_milli = 0
	sim.apply_buff(player, b)
	_check(player.stamina_milli == player.max_stamina() * 330, "33%% of the Stamina bar (%d)" % player.stamina_milli)
	_check(player.mana_milli == player.max_mana() * 660, "66%% of the Mana bar (%d)" % player.mana_milli)
	sim.apply_buff(player, b)
	sim.apply_buff(player, b)
	_check(player.mana_milli == player.max_mana() * 1000, "never past a full bar")


func test_enraged_cuts_costs_and_adds_poise() -> void:
	var sim := _make_sim(50)
	var player := sim.fighters[0]
	var dummy := sim.fighters[1]
	dummy.stats.weapon = FISTS
	sim.apply_buff(player, ENRAGED)
	_check(sim.mana_cost_milli(player, FIREBALL) == FIREBALL.mana_cost * 1000 * ENRAGED.cost_percent / 100,
		"Mana costs 50% less")
	_check(sim.stamina_cost_milli(player, FISTS.light_attack) == FISTS.light_attack.stamina_cost * 1000 / 2,
		"Stamina costs 50% less")
	_run(sim, FISTS.light_attack.startup + 1, {0: [null, _input("light", 4)]})
	_check(player.health() < PLAYER.max_health, "the light hit")
	_check(player.status != FighterState.Status.HITSTUN, "but a light no longer makes the enraged player flinch")
	_run(sim, ENRAGED.duration + 20)
	_check(player.buff == null, "Enraged wears off after %d frames" % ENRAGED.duration)


## Player at (0, 0) facing east with Thunder God as its Ultimate and `bars`
## bars; dummy (no AI) at `offset` px, facing `dummy_facing`.
func _thunder_sim(offset: Vector2i, bars := 3, dummy_rank := FighterStats.Rank.NORMAL,
		dummy_facing := 4) -> CombatSim:
	var player: FighterStats = PLAYER.duplicate()
	player.ultimate = THUNDER_GOD
	_arm_with_fists(player, [ActionData.WeaponClass.HOLY])
	var dummy: FighterStats = DUMMY.duplicate()
	dummy.ai_attack_interval = 0
	dummy.rank = dummy_rank
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(player, Vector2i(0, 0), 0)
	sim.add_fighter(dummy, offset, dummy_facing)
	sim.fighters[0].super_milli = bars * BAR
	return sim


func test_thunder_god_needs_two_bars_and_cancels_anything() -> void:
	var sim := _thunder_sim(Vector2i(400, 0), 1)
	var player := sim.fighters[0]
	_run(sim, 1, {0: [_input("ult"), null]})
	_check(player.status == FighterState.Status.FREE, "no Ultimate with 1 bar")
	player.super_milli = 2 * BAR
	var light := FISTS.light_attack
	_run(sim, light.startup + light.active + 1, {sim.tick: [_input("light"), null]})
	_check(player.phase() == FighterState.Phase.RECOVERY and not player.contact, "in a whiffed light's RF")
	var stamina := player.stamina_milli
	_run(sim, 1, {sim.tick: [_input("ult"), null]})
	_check(player.action == THUNDER_GOD, "Thunder God canceled the whiff")
	_check(player.super_milli == 0, "2 bars spent")
	_check(player.stamina_milli >= stamina, "no Stamina spent")


func test_thunder_god_hits_all_around_the_user() -> void:
	var reach := THUNDER_GOD.area_radius + DUMMY.body_radius
	# In front, behind, to the side, and just inside the edge: all hit and
	# pushed away from the user.
	for offset in [Vector2i(60, 0), Vector2i(-60, 0), Vector2i(0, 70), Vector2i(reach - 2, 0)]:
		var sim := _thunder_sim(offset)
		var dummy := sim.fighters[1]
		_run(sim, THUNDER_GOD.startup, {0: [_input("ult"), null]})
		_check(dummy.status != FighterState.Status.HITSTUN, "nothing before the first AF frame (%s)" % offset)
		_run(sim, 1)
		_check(dummy.status == FighterState.Status.HITSTUN, "hit on the first AF frame at %s" % offset)
		_check(dummy.health() == DUMMY.max_health - _dmg(THUNDER_GOD), "%d damage at %s" % [_dmg(THUNDER_GOD), offset])
		var before := dummy.pos
		_run(sim, THUNDER_GOD.hitstop + THUNDER_GOD.push_frames + 2)
		var moved := dummy.pos - before
		_check(moved.x * offset.x + moved.y * offset.y > 0, "pushed away from the user (%s)" % offset)
	var miss := _thunder_sim(Vector2i(reach + 10, 0))
	_run(miss, THUNDER_GOD.total_frames() + 2, {0: [_input("ult"), null]})
	_check(miss.fighters[1].health() == DUMMY.max_health, "no hit past the area")


func test_thunder_god_invulnerable_through_startup_and_active() -> void:
	_check(THUNDER_GOD.invulnerable_from == 0
		and THUNDER_GOD.invulnerable_frames == THUNDER_GOD.startup + THUNDER_GOD.active,
		"invulnerable for exactly its SF and AF")
	var sim := _thunder_sim(Vector2i(400, 0))
	var player := sim.fighters[0]
	_run(sim, 1, {0: [_input("ult"), null]})
	var always := true
	# One frame already ran: check frames 1 to the last AF frame.
	for _k in THUNDER_GOD.startup + THUNDER_GOD.active - 2:
		always = always and player.is_invulnerable()
		_run(sim, 1)
	_check(always and player.is_invulnerable(), "invulnerable through SF and AF")
	_run(sim, 1)
	_check(player.phase() == FighterState.Phase.RECOVERY and not player.is_invulnerable(), "hittable in RF")


func test_thunder_god_makes_a_boss_flinch() -> void:
	var sim := _thunder_sim(Vector2i(60, 0), 3, FighterStats.Rank.BOSS)
	_run(sim, THUNDER_GOD.startup + 1, {0: [_input("ult"), null]})
	_check(sim.fighters[1].status == FighterState.Status.HITSTUN, "a Boss flinches from the Ultimate")


func test_thunder_god_buffs_the_user_hit_or_miss() -> void:
	var sim := _thunder_sim(Vector2i(400, 0))
	var player := sim.fighters[0]
	var buff := THUNDER_GOD.self_buff
	_run(sim, THUNDER_GOD.startup, {0: [_input("ult"), null]})
	_check(player.buff == null, "no buff during SF")
	_run(sim, 1)
	# The buff's own timer already ran for that frame.
	_check(player.buff == buff and player.buff_ticks == buff.duration - 1, "buffed on the first AF frame, even on a whiff")
	_check(buff.duration > 0, "%d seconds" % (buff.duration / 60))


## The player with the Thunder God buff on; dummy (no AI) `distance` px away.
func _thunder_buffed_sim(distance := 50) -> CombatSim:
	var sim := _make_sim(distance)
	sim.apply_buff(sim.fighters[0], THUNDER_GOD.self_buff)
	return sim


func test_thunder_buff_speeds_up_movement() -> void:
	var plain := _make_sim(400)
	var fast := _thunder_buffed_sim(400)
	var walk := {}
	for t in 60:
		walk[t] = [_input("", 4), null]
	_run(plain, 60, walk)
	_run(fast, 60, walk)
	var slow_d := -plain.fighters[0].pos.x
	var fast_d := -fast.fighters[0].pos.x
	_check(fast_d == slow_d * THUNDER_GOD.self_buff.move_speed_percent / 100,
		"%d%% movement speed (%d vs %d)" % [THUNDER_GOD.self_buff.move_speed_percent, fast_d, slow_d])


## Ticks the heavy spends in each phase: [SF, AF, RF].
func _phase_ticks(sim: CombatSim) -> Array:
	var player := sim.fighters[0]
	var counts := [0, 0, 0]
	_run(sim, 1, {sim.tick: [_input("heavy"), null]})
	for _i in 100:
		match player.phase():
			FighterState.Phase.STARTUP:
				counts[0] += 1
			FighterState.Phase.ACTIVE:
				counts[1] += 1
			FighterState.Phase.RECOVERY:
				counts[2] += 1
		if player.status != FighterState.Status.ACTION:
			break
		_run(sim, 1)
	return counts


func test_thunder_buff_speeds_up_sf_and_rf_not_af() -> void:
	var plain := _phase_ticks(_make_sim(400))
	var fast := _phase_ticks(_thunder_buffed_sim(400))
	_check(fast[1] == plain[1], "AF unchanged (%d)" % fast[1])
	_check(fast[0] < plain[0] and fast[2] < plain[2], "SF and RF shorter (%s vs %s)" % [fast, plain])
	var heavy := FISTS.heavy_attack
	var expected := (heavy.startup + heavy.recovery) * 100 / THUNDER_GOD.self_buff.action_speed_percent
	_check(absi(fast[0] + fast[2] - expected) <= 2, "about %d%% faster (%d SF + RF frames)" % [
		THUNDER_GOD.self_buff.action_speed_percent - 100, fast[0] + fast[2]])


func test_thunder_buff_keeps_movement_distance() -> void:
	var sim := _thunder_buffed_sim(400)
	var player := sim.fighters[0]
	var hook := FISTS.medium_attack
	_run(sim, hook.total_frames(), {0: [_input("medium"), null]})
	_check(player.pos.x == hook.move_distance * CombatSim.UNITS_PER_PX,
		"the hook still steps its full %d px" % hook.move_distance)


func test_thunder_buff_adds_lightning_damage_to_hits() -> void:
	var sim := _thunder_buffed_sim()
	var dummy := sim.fighters[1]
	var light := FISTS.light_attack
	var bonus := THUNDER_GOD.self_buff.hit_bonus_damage
	var events := _run(sim, light.startup + 1, {0: [_input("light"), null]})
	_check(dummy.health() == DUMMY.max_health - _dmg(light) - bonus, "light + %d lightning damage" % bonus)
	_check(events.any(func(e): return e.type == "hit" and e.lightning), "the hit shows a lightning strike")
	# The Ultimate itself gets no bonus.
	var ult := _thunder_sim(Vector2i(60, 0))
	ult.apply_buff(ult.fighters[0], THUNDER_GOD.self_buff)
	_run(ult, THUNDER_GOD.startup + 1, {0: [_input("ult"), null]})
	_check(ult.fighters[1].health() == DUMMY.max_health - _dmg(THUNDER_GOD), "no bonus on the Ultimate's own hit")


## An AI that only uses the supers rules being tested: no other chances.
func _supers_only(p: AiProfile) -> void:
	p.super_combo_percent = 0
	p.super_reversal_percent = 0
	p.super_ranged_percent = 0
	p.ultimate_percent = 0
	p.followup_percent = 0


func _ai_used(sim: CombatSim, ticks: int, a: ActionData, schedule := {}) -> bool:
	for _i in ticks:
		_run(sim, 1, schedule)
		if sim.fighters[1].action == a:
			return true
	return false


func test_ai_ends_a_heavy_with_a_super() -> void:
	var sim := _make_ai_sim(20, func(p: AiProfile):
		_supers_only(p)
		p.light_weight = 0
		p.medium_weight = 0
		p.heavy_weight = 100
		p.super_combo_percent = 100)
	_give_barrage(sim.fighters[1])
	_check(_ai_used(sim, 120, BARRAGE), "the AI canceled its heavy into the Barrage")


func test_ai_cancels_a_heavy_into_a_special() -> void:
	var sim := _make_ai_sim(20, func(p: AiProfile):
		_supers_only(p)
		p.light_weight = 0
		p.medium_weight = 0
		p.special_combo_percent = 100)
	var brigand := sim.fighters[1]
	var specials: Array[ActionData] = [LUNGE]
	brigand.stats.specials = specials
	brigand.mana_milli = brigand.max_mana() * 1000
	_check(_ai_used(sim, 120, LUNGE), "the AI canceled its heavy into the Lunge")
	_run(sim, LUNGE.startup + LUNGE.active + 1)
	_check(sim.fighters[0].combo_hits >= 2, "as one combo (%d hits)" % sim.fighters[0].combo_hits)


func test_ai_links_after_a_heavy() -> void:
	var sim := _make_ai_sim(10, func(p: AiProfile):
		_supers_only(p)
		p.light_weight = 0
		p.medium_weight = 0
		p.combo_percent = 0
		p.followup_percent = 100)
	# Fists: their heavy leaves time for a light (the Club's doesn't).
	sim.fighters[1].stats.weapon = FISTS
	sim.fighters[1].stats.off_hand = null
	var link := EnemyAi._hardest_link(sim, sim.fighters[1], sim.fighters[0], FISTS, 10)
	var most_hits := 0
	for _i in 150:
		_run(sim, 1)
		most_hits = maxi(most_hits, sim.fighters[0].combo_hits)
	_check(link == null, "nothing links while the target isn't in hitstun")
	_check(most_hits >= 2, "the AI linked an attack after its heavy hit (%d hits)" % most_hits)


func test_ai_ultimate_then_heavy_follow_up() -> void:
	var sim := _make_ai_sim(120, func(p: AiProfile):
		_supers_only(p)
		p.ultimate_percent = 100
		p.followup_percent = 100)
	var brigand := sim.fighters[1]
	brigand.super_milli = 3 * BAR
	_check(_ai_used(sim, 30, RAGE_GRAB), "the AI used the Ultimate in range")
	var most_hits := 0
	for _i in 90:
		_run(sim, 1)
		most_hits = maxi(most_hits, sim.fighters[0].combo_hits)
	_check(brigand.buff == ENRAGED, "the grab connected and enraged the AI")
	_check(most_hits >= 2, "and it followed up with a combo (%d hits)" % most_hits)


func test_ai_super_reversal() -> void:
	var sim := _make_ai_sim(30, func(p: AiProfile): p.super_reversal_percent = 100, true)
	_give_barrage(sim.fighters[1])
	var heavy := FISTS.heavy_attack
	var used := _ai_used(sim, heavy.startup + 2, BARRAGE, {0: [_input("heavy"), null]})
	_check(used, "the AI answered the heavy with the Barrage")
	_check(sim.fighters[1].health() == BRIGAND.max_health, "and went through it untouched")


func test_ai_ranged_super() -> void:
	var sim := _make_ai_sim(250, func(p: AiProfile):
		_supers_only(p)
		p.super_ranged_percent = 100)
	sim.fighters[1].super_milli = BAR
	_check(_ai_used(sim, 10, SUPER_FIREBALL), "the AI fired the beam from range")


func test_ai_no_supers_without_gauge() -> void:
	var sim := _make_ai_sim(150, func(p: AiProfile):
		p.super_combo_percent = 100
		p.super_reversal_percent = 100
		p.super_ranged_percent = 100
		p.ultimate_percent = 100)
	var used := false
	for _i in 300:
		_run(sim, 1)
		var a := sim.fighters[1].action
		used = used or (a != null and a.is_gauge_move and sim.fighters[1].super_milli < BAR)
		sim.fighters[1].super_milli = 0
	_check(not used, "no Supers or Ultimate with an empty gauge")


## Player at (0, 0) facing east; dummy placed at an offset (in px).
func _offset_sim(offset: Vector2i) -> CombatSim:
	var dummy: FighterStats = DUMMY.duplicate()
	dummy.ai_attack_interval = 0
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(PLAYER, Vector2i(0, 0), 0)
	sim.add_fighter(dummy, offset, 4)
	return sim


func test_light_turns_to_a_close_opponent() -> void:
	# Dummy close, down and to the right (south-east); the stick points north.
	var sim := _offset_sim(Vector2i(32, 32))
	var player := sim.fighters[0]
	var light := FISTS.light_attack
	_check(light.auto_face_range > 0, "the light has a proximity lock")
	var events := _run(sim, light.startup + 1, {0: [_input("light", 6), null]})
	_check(player.facing == 1, "turned south-east to face the dummy (facing %d)" % player.facing)
	_check(_has_event(events, "hit"), "and the light hit")


func test_light_keeps_its_direction_without_a_close_opponent() -> void:
	var sim := _offset_sim(Vector2i(150, 150))
	var player := sim.fighters[0]
	_run(sim, 1, {0: [_input("light", 6), null]})
	_check(player.facing == 6, "no one close: the light goes where the stick points (facing %d)" % player.facing)


func test_every_attack_and_skill_auto_faces() -> void:
	var sim := _offset_sim(Vector2i(32, 32))
	var player := sim.fighters[0]
	_check(FISTS.heavy_attack.auto_face_range == 0, "the heavy has no lock range of its own")
	_check(sim.auto_face_range_of(player, FISTS.heavy_attack) == FISTS.light_attack.auto_face_range,
		"so it borrows the light's")
	_run(sim, 1, {0: [_input("heavy", 6), null]})
	_check(player.facing == 1, "the heavy turns south-east to the dummy (facing %d)" % player.facing)
	sim = _offset_sim(Vector2i(32, 32))
	player = sim.fighters[0]
	_run(sim, 1, {0: [_input("b", 6), null]})
	_check(player.action == DASH and player.facing == 1,
		"a Special turns to the dummy too (facing %d)" % player.facing)
	sim = _offset_sim(Vector2i(32, 32))
	player = sim.fighters[0]
	_run(sim, 1, {0: [_input("dodge", 6), null]})
	_check(player.facing == 6, "a dodge still goes where the stick points")


func test_auto_face_picks_the_target_nearest_the_held_direction() -> void:
	# Two dummies in range: one close to the east, one a bit farther south.
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(PLAYER, Vector2i(0, 0), 0)
	for offset in [Vector2i(52, 0), Vector2i(0, 60)]:
		var dummy: FighterStats = DUMMY.duplicate()
		dummy.ai_attack_interval = 0
		sim.add_fighter(dummy, offset, 4)
	var player := sim.fighters[0]
	var press := func(dir: int) -> void:
		var inputs: Array[SimInput] = [_input("heavy", dir), SimInput.new(), SimInput.new()]
		sim.step(inputs)
	press.call(3)
	_check(player.facing == 2, "holding south-west locks onto the southern dummy (facing %d)" % player.facing)
	sim.fighters[0].clear_action()
	sim.fighters[0].status = FighterState.Status.FREE
	sim.fighters[0].facing = 4
	press.call(Facing.NONE)
	_check(player.facing == 0, "no direction held: the nearest one (facing %d)" % player.facing)


# --- Spear ---

## Player with the Spear at (0, 0) facing east; dummy `gap` px away (body
## edge to body edge) facing west.
func _spear_sim(gap: int) -> CombatSim:
	var player: FighterStats = PLAYER.duplicate()
	player.weapon = SPEAR
	var dummy: FighterStats = DUMMY.duplicate()
	dummy.ai_attack_interval = 0
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(player, Vector2i(0, 0), 0)
	sim.add_fighter(dummy, Vector2i(player.body_radius + dummy.body_radius + gap, 0), 4)
	return sim


func test_spear_is_two_handed_with_long_reach() -> void:
	var club := BRIGAND.weapon
	_check(SPEAR.two_handed, "the Spear is two-handed")
	_check(not club.two_handed, "the Club is one-handed")
	_check(SPEAR.light_attack.reach > club.light_attack.reach
		and SPEAR.medium_attack.reach > club.medium_attack.reach
		and SPEAR.heavy_attack.reach > club.heavy_attack.reach, "the Spear outreaches the Club")


func test_spear_hits_at_max_reach_and_misses_past_it() -> void:
	for button in ["light", "medium", "heavy"]:
		var a: ActionData = SPEAR.get(button + "_attack")
		# The reach plus the step-in, if any.
		var max_gap := EnemyAi.reach_of(a)
		for gap in [max_gap, max_gap + 1]:
			var sim := _spear_sim(gap)
			var dummy := sim.fighters[1]
			_run(sim, a.startup + a.active, {0: [_input(button), null]})
			var hit := dummy.health() < dummy.stats.max_health
			_check(hit == (gap == max_gap),
				"%s at gap %d %s" % [a.id, gap, "should hit" if gap == max_gap else "should miss"])


## A step-in attack (stop_in_range) moves the attacker forward until the
## target is inside its hitbox, so it reaches its full range, and doesn't move
## at all when the target already is.
func test_step_in_attack_closes_the_gap_only_as_far_as_needed() -> void:
	var light := FISTS.light_attack
	_check(light.stop_in_range and light.move_distance > 0, "the fists light steps in")
	for gap in [light.reach + light.move_distance, light.reach / 2]:
		var player: FighterStats = PLAYER.duplicate()
		player.weapon = FISTS
		var dummy: FighterStats = DUMMY.duplicate()
		dummy.ai_attack_interval = 0
		var sim := CombatSim.new(CONFIG)
		sim.add_fighter(player, Vector2i(0, 0), 0)
		sim.add_fighter(dummy, Vector2i(player.body_radius + dummy.body_radius + gap, 0), 4)
		var start := sim.fighters[0].pos
		_run(sim, light.startup + light.active, {0: [_input("light"), null]})
		var moved := (sim.fighters[0].pos - start).x / CombatSim.UNITS_PER_PX
		_check(sim.fighters[1].health() < dummy.max_health, "the light hits at gap %d" % gap)
		if gap > light.reach:
			_check(moved > 0 and moved <= light.move_distance, "it stepped in (%d px)" % moved)
		else:
			_check(moved == 0, "already in range: no step (%d px)" % moved)


## Every weapon's light, medium and heavy reach 1, 1.5 and 2 body lengths
## (90, 135, 180 px) past the body: hitbox plus step-in, an area's radius past
## the body, or the melee hitbox of an attack that fires a projectile.
func test_every_weapon_attack_reaches_its_range() -> void:
	var ranges := {"light_attack": 90, "medium_attack": 135, "heavy_attack": 180}
	for dir in DirAccess.get_directories_at("res://data/weapons"):
		var path := "res://data/weapons/%s/%s.tres" % [dir, dir]
		if dir == "training_dummy" or not ResourceLoader.exists(path):
			continue
		var w: WeaponData = load(path)
		for slot in ranges:
			var a: ActionData = w.get(slot)
			if a == null:
				continue
			_check_attack_range(dir, slot, a, ranges[slot])
		# A shield's guard counter is its medium attack, so it reaches as far.
		if w.defense and w.defense.guard_counter:
			_check_attack_range(dir, "guard_counter", w.defense.guard_counter, ranges["medium_attack"])


## A projectile attack's melee hitbox and projectile hit a target once between
## them: when the melee hit lands, the projectile still flies to the target (so
## a point-blank shot is seen for a few frames) but ends there, instead of flying on through it
## and replaying the hit. It is also fired only once.
func test_projectile_ends_at_the_target_after_its_melee_hit() -> void:
	for dir in DirAccess.get_directories_at("res://data/weapons"):
		var path := "res://data/weapons/%s/%s.tres" % [dir, dir]
		if dir == "training_dummy" or not ResourceLoader.exists(path):
			continue
		var w: WeaponData = load(path)
		for button in ["light", "medium", "heavy"]:
			var a: ActionData = w.get(button + "_attack")
			if a == null or a.projectile == null or a.projectile.speed == 0:
				continue
			for distance in range(40, 300, 10):
				var sim := _make_sim(distance)
				sim.fighters[0].stats.weapon = w
				sim.fighters[0].stats.off_hand = null
				var target := sim.fighters[1]
				var hits := 0
				var seen_ticks := 0
				var overshoot := 0
				var fired := {}
				for t in 90:
					_run(sim, 1, {0: [_input(button), null]})
					for e in sim.events:
						if e.type == "hit" and e.target == 1:
							hits += 1
					for p in sim.projectiles:
						fired[p.get_instance_id()] = true
						seen_ticks += 1
						overshoot = maxi(overshoot, p.pos.x - target.pos.x)
				var step := sim._units_per_tick(a.projectile.speed)
				_check(hits <= 1, "%s %s at %d: one hit (got %d)" % [dir, button, distance, hits])
				# The hit freeze after a melee hit on the first active frame doesn't fire it again.
				_check(fired.size() <= 1, "%s %s at %d: fired once (got %d)" % [dir, button, distance, fired.size()])
				_check(seen_ticks > 0, "%s %s at %d: the projectile is seen" % [dir, button, distance])
				_check(overshoot <= step, "%s %s at %d: the projectile doesn't fly on through the target (%d past)" % [dir, button, distance, overshoot])


## The weapon attack design (docs/design/weapon-attack-design.md): one hit
## per target, no attack really slow (SF caps, Proposed: tools/weapon_chart.py)
## and each button more committal than the one before (SF and RF go up, at
## least one of them strictly).
func test_every_weapon_attack_follows_the_attack_design() -> void:
	var max_startup := {"light_attack": 10, "medium_attack": 16, "heavy_attack": 24}
	for dir in DirAccess.get_directories_at("res://data/weapons"):
		var path := "res://data/weapons/%s/%s.tres" % [dir, dir]
		if dir == "training_dummy" or not ResourceLoader.exists(path):
			continue
		var w: WeaponData = load(path)
		var before: ActionData = null
		for slot in max_startup:
			var a: ActionData = w.get(slot)
			_check(a.rehit_interval == 0 and (a.projectile == null or a.projectile.max_hits == 1),
				"%s %s hits a target once" % [dir, slot])
			_check(a.startup <= max_startup[slot], "%s %s: SF %d, at most %d" % [dir, slot, a.startup, max_startup[slot]])
			if before:
				_check(a.startup >= before.startup and a.recovery >= before.recovery
					and a.startup + a.recovery > before.startup + before.recovery,
					"%s %s is more committal than the button before" % [dir, slot])
			before = a


func _check_attack_range(dir: String, slot: String, a: ActionData, attack_range: int) -> void:
	if a.area_radius > 0:
		# An area hits all around, so it reaches 1 body length whatever the button.
		_check(a.area_radius - PLAYER.body_radius == 90,
			"%s %s area reaches 90 (got %d)" % [dir, slot, a.area_radius - PLAYER.body_radius])
		return
	var reach := a.reach
	if a.move_distance > 0 and a.move_start < a.startup:
		reach += a.move_distance
	_check(reach == attack_range, "%s %s reaches %d (got %d)" % [dir, slot, attack_range, reach])


func test_spear_full_gatling_is_a_true_combo_from_max_light_range() -> void:
	var light := SPEAR.light_attack
	var medium := SPEAR.medium_attack
	var heavy := SPEAR.heavy_attack
	var sim := _spear_sim(light.reach)
	var dummy := sim.fighters[1]
	# Each cancel is pressed during the hit freeze and starts when it ends.
	var light_hit := light.startup
	var medium_hit := light_hit + light.hitstop + medium.startup
	var heavy_hit := medium_hit + medium.hitstop + heavy.startup
	var schedule := {
		0: [_input("light"), null],
		light_hit + 1: [_input("light"), null],
		medium_hit + 1: [_input("light"), null],
	}
	var escaped := false
	for _i in heavy_hit + 1:
		_run(sim, 1, schedule)
		if sim.tick > light_hit and sim.tick <= heavy_hit and dummy.status != FighterState.Status.HITSTUN:
			escaped = true
	_check(not escaped, "dummy stays in hitstun from the light to the heavy")
	_check(dummy.health() == dummy.stats.max_health - _dmg(light) - _dmg(medium) - _dmg(heavy),
		"all three attacks hit")
	_check(sim.fighters[0].chain_length == 3, "chain length is 3")


# --- Dual wielding, the Arming Sword and the Round Shield's block ---

## Player holding `main` and `off` at (0, 0) facing east; dummy (no AI) `gap`
## px away (body edge to body edge) to the east, facing west, with Fists.
func _hands_sim(main: WeaponData, off: WeaponData, gap := 20) -> CombatSim:
	var player: FighterStats = PLAYER.duplicate()
	player.weapon = main
	player.off_hand = off
	var dummy: FighterStats = DUMMY.duplicate()
	dummy.ai_attack_interval = 0
	dummy.weapon = null
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(player, Vector2i(0, 0), 0)
	sim.add_fighter(dummy, Vector2i(player.body_radius + dummy.body_radius + gap, 0), 4)
	return sim


func _moves(main: WeaponData, off: WeaponData) -> WeaponData:
	var sim := _hands_sim(main, off)
	return sim.weapon_of(sim.fighters[0])


## Player inputs: defense pressed on tick `start`, held for `ticks` ticks.
func _hold_defense(start: int, ticks: int, dir := Facing.NONE) -> Dictionary:
	var schedule := {}
	for k in ticks:
		var input := _input("defense" if k == 0 else "", dir)
		input.defense_held = true
		schedule[start + k] = [input, null]
	return schedule


## Player blocking (holding for `ticks`, facing `dir`); the dummy throws
## `attack` (light by default) on tick `attack_at`.
func _block_schedule(ticks: int, attack_at: int, dir := Facing.NONE, attack := "light") -> Dictionary:
	var schedule := _hold_defense(0, ticks, dir)
	if schedule.has(attack_at):
		schedule[attack_at][1] = _input(attack)
	else:
		schedule[attack_at] = [null, _input(attack)]
	return schedule


func test_off_hand_gives_medium_and_defense() -> void:
	var both := _moves(WAR_HAMMER, SHIELD)
	_check(both.light_attack == WAR_HAMMER.light_attack and both.heavy_attack == WAR_HAMMER.heavy_attack,
		"light and heavy from the main hand")
	_check(both.medium_attack == SHIELD.medium_attack and both.defense == SHIELD.defense,
		"medium and defense from the off hand")
	_check(_moves(WAR_HAMMER, null) == WAR_HAMMER, "a one-handed weapon alone gives all 4 moves")
	_check(_moves(null, SHIELD) == SHIELD, "a shield alone gives all 4 moves")
	_check(_moves(SPEAR, SHIELD) == SPEAR, "nothing in the off hand next to a two-handed weapon")
	_check(_moves(null, null) == FISTS, "both hands empty: Fists")


func test_off_hand_medium_comes_out() -> void:
	var sim := _hands_sim(WAR_HAMMER, SHIELD, 200)
	_run(sim, 1, {0: [_input("medium"), null]})
	_check(sim.fighters[0].action == SHIELD.medium_attack, "LB throws the Shield Bash")
	sim = _hands_sim(WAR_HAMMER, SHIELD, 200)
	_run(sim, 1, {0: [_input("light"), null]})
	_check(sim.fighters[0].action == WAR_HAMMER.light_attack, "RB throws the sword's light")


func test_tapped_block_lasts_its_af_then_rf() -> void:
	var sim := _hands_sim(WAR_HAMMER, SHIELD, 200)
	var player := sim.fighters[0]
	var g := SHIELD.defense
	var held := false
	for k in g.total_frames() - 1:
		_run(sim, 1, {0: [_input("defense"), null]})
		held = held or player.holding_block
	_check(not held, "not held past the AF without holding")
	_check(player.status == FighterState.Status.ACTION, "still in its RF")
	_run(sim, 1)
	_check(player.status == FighterState.Status.FREE, "free after SF + AF + RF")


func test_held_block_stays_up_then_rf() -> void:
	var sim := _hands_sim(WAR_HAMMER, SHIELD, 200)
	var player := sim.fighters[0]
	var g := SHIELD.defense
	_run(sim, g.startup + g.active + 30, _hold_defense(0, g.startup + g.active + 30))
	_check(player.phase() == FighterState.Phase.ACTIVE and player.holding_block, "held past the AF")
	_check(player.action_tick == g.startup + g.active - 1, "the timer waits on the last AF frame")
	# Let go: the RF follows.
	_run(sim, g.recovery + 1)
	_check(player.phase() == FighterState.Phase.RECOVERY, "in its RF after letting go")
	_run(sim, 1)
	_check(player.status == FighterState.Status.FREE, "free after the RF")


func test_block_drains_stamina_and_drops_at_zero() -> void:
	var sim := _hands_sim(WAR_HAMMER, SHIELD, 200)
	var player := sim.fighters[0]
	var g := SHIELD.defense
	var drain := g.block_stamina_drain_per_second * 1000 / CombatSim.TICKS_PER_SECOND
	player.stamina_milli = g.stamina_cost * 1000 + 5 * drain
	var hold := g.startup + g.active + 40
	_run(sim, g.startup + g.active + 2, _hold_defense(0, hold))
	_check(player.holding_block, "held")
	_check(player.stamina_milli < 5 * drain, "Stamina drains while held")
	_run(sim, 6, _hold_defense(0, hold))
	_check(not player.holding_block and player.stamina_milli == 0, "the block drops at 0 Stamina")
	_check(player.phase() == FighterState.Phase.RECOVERY, "into its RF, though still held")


func test_block_stops_hits_from_the_front() -> void:
	var sim := _hands_sim(WAR_HAMMER, SHIELD)
	var player := sim.fighters[0]
	var dummy := sim.fighters[1]
	var g := SHIELD.defense
	var light := FISTS.light_attack
	var attack_at := g.startup + g.active + 5
	var schedule := _block_schedule(attack_at + 60, attack_at)
	var events := _run(sim, attack_at + light.startup + 1, schedule)
	_check(_has_event(events, "block") and not _has_event(events, "hit"), "blocked")
	_check(player.health() == player.stats.max_health, "no damage")
	_check(player.status == FighterState.Status.BLOCKSTUN and player.stun_ticks == light.blockstun,
		"the attack's blockstun")
	_check(dummy.contact and not dummy.hit_landed, "contact for the attacker (gatlings), not a hit")
	_check(player.parry_immunity_ticks == 0, "no parry immunity from a block")
	_run(sim, 20, schedule)
	_check(player.pos.x < 0, "pushed back: the light would have made the player flinch")


func test_block_does_not_stop_hits_from_behind() -> void:
	var sim := _hands_sim(WAR_HAMMER, SHIELD)
	var player := sim.fighters[0]
	var g := SHIELD.defense
	var attack_at := g.startup + g.active + 5
	# Facing west, away from the dummy.
	var events := _run(sim, attack_at + FISTS.light_attack.startup + 1,
		_block_schedule(attack_at + 60, attack_at, 4))
	_check(_has_event(events, "hit") and not _has_event(events, "block"), "hit in the back")
	_check(player.health() < player.stats.max_health, "took damage")


func test_shield_block_does_not_parry() -> void:
	var sim := _hands_sim(WAR_HAMMER, SHIELD)
	var g := SHIELD.defense
	var light := FISTS.light_attack
	# Facing away; the light lands inside the block's minimum AF.
	var schedule := {0: [_input("defense", 4), null]}
	schedule[g.startup + 1] = [null, _input("light")]
	var events := _run(sim, g.startup + 1 + light.startup + 1, schedule)
	_check(_has_event(events, "hit") and not _has_event(events, "parry"), "no parry: hit from behind")


## The ticks before the Fists light lands at which pressing `w`'s parry
## parries it, nearest first.
func _parry_leads(w: WeaponData) -> Array[int]:
	var leads: Array[int] = []
	var light := FISTS.light_attack
	for lead in range(1, 30):
		var sim := _hands_sim(w, null)
		sim.fighters[1].stats.weapon = FISTS
		# Pushed on tick 0, the light lands on tick light.startup.
		var press_at := light.startup - lead
		if press_at < 0:
			# Press the parry first and the light later.
			var schedule := {0: [_input("defense"), null], -press_at: [null, _input("light")]}
			if _has_event(_run(sim, -press_at + light.startup + 1, schedule), "parry"):
				leads.append(lead)
		else:
			var schedule := {0: [null, _input("light")]}
			schedule[press_at] = [_input("defense"), null] if press_at > 0 else [_input("defense"), _input("light")]
			if _has_event(_run(sim, light.startup + 1, schedule), "parry"):
				leads.append(lead)
	return leads


func test_improved_parry_frames() -> void:
	var before: int = THROWING_PARRY_BEFORE.reduce(func(x, y): return x + y)
	for w in THROWING_WEAPONS:
		var p := w.defense
		_check(p.kind == ActionData.Kind.PARRY and p.startup == 1, "%s: improved parry, 1 SF" % w.id)
		_check(p.recovery == THROWING_PARRY_BEFORE[2], "%s: same RF" % w.id)
		_check(p.startup + p.active + p.recovery == before, "%s: the saved SF became AF (%d frames)" % [w.id, before])


func test_improved_parry_catches_earlier() -> void:
	# The window opens later after the press for a normal parry: the improved
	# parry catches a hit pressed 1 frame before it lands, for the AF.
	for w in [THROWING_WEAPONS[0], FISTS]:
		var leads := _parry_leads(w)
		_check(leads.size() == w.defense.active, "%s: catches for its %d AF (%s)" % [w.id, w.defense.active, leads])
		_check(not leads.is_empty() and leads[0] == w.defense.startup,
			"%s: its first catch is %d frames after the press (%s)" % [w.id, w.defense.startup, leads])


func test_magic_parry_frames() -> void:
	var p := CATALYST.defense
	var before: int = CATALYST_PARRY_BEFORE.reduce(func(x, y): return x + y)
	_check(p.kind == ActionData.Kind.PARRY and p.startup == CATALYST_PARRY_BEFORE[0], "magic parry: the same SF")
	_check(p.recovery == 2, "only 2 RF")
	_check(p.startup + p.active + p.recovery == before, "the saved RF became AF (%d frames)" % before)
	_check(_parry_leads(CATALYST).size() == p.active, "catches for its whole AF")


func test_magic_parry_recovers_fast() -> void:
	var sim := _hands_sim(CATALYST, null)
	var player := sim.fighters[0]
	var p := CATALYST.defense
	_run(sim, p.startup + p.active, {0: [_input("defense"), null]})
	_check(player.phase() == FighterState.Phase.RECOVERY, "a whiffed magic parry: in RF after its AF")
	_run(sim, p.recovery)
	_check(player.status == FighterState.Status.FREE, "free %d frames later" % p.recovery)


func test_parry_counter_out_of_improved_and_magic_parries() -> void:
	for w in [THROWING_WEAPONS[0], CATALYST]:
		var sim := _hands_sim(w, null)
		sim.fighters[1].stats.weapon = FISTS
		var player := sim.fighters[0]
		var light := FISTS.light_attack
		_run(sim, light.startup + 1, {0: [null, _input("light")], light.startup - w.defense.startup: [_input("defense"), null]})
		_check(player.status == FighterState.Status.BLOCKSTUN, "%s: parried" % w.id)
		while player.hitstop_ticks > 0:
			_run(sim, 1)
		_run(sim, 1, {sim.tick: [_input("medium"), null]})
		_check(player.action == w.medium_attack and player.is_invulnerable(),
			"%s: the medium is the parry counter, invulnerable at startup" % w.id)


func test_holy_block_is_the_shield_block() -> void:
	var g := SEAL.defense
	var s := SHIELD.defense
	_check(g.kind == ActionData.Kind.BLOCK, "the Seal blocks")
	for key in ["startup", "active", "recovery", "stamina_cost", "block_stamina_drain_per_second", "block_arc",
			"guard_cancel_frames"]:
		_check(g.get(key) == s.get(key), "holy block: same %s as the shield's" % key)
	var c := g.guard_counter
	_check(c != null and c.is_guard_counter and c.invulnerable_frames == c.startup, "a guard counter, invulnerable in SF")
	_check(SEAL.has_move(c), "the Seal gives its counter")
	# It blocks a hit from the front, like the shield.
	var sim := _hands_sim(WAR_HAMMER, SEAL)
	var events := _run(sim, g.startup + g.active + 5 + FISTS.heavy_attack.startup + 1,
		_block_schedule(g.startup + g.active + 5 + FISTS.heavy_attack.startup + 1, g.startup + g.active + 5, Facing.NONE, "heavy"))
	_check(_has_event(events, "block") and not _has_event(events, "hit"), "the holy block stops a hit")


func test_holy_counter_in_the_window() -> void:
	var counter := SEAL.defense.guard_counter
	var sim := _press_after_block("medium", 0, SEAL)
	_check(sim.fighters[0].action == counter and sim.fighters[0].is_invulnerable(), "the Holy Counter, invulnerable")
	var late := _press_after_block("medium", SEAL.defense.guard_cancel_frames, SEAL)
	_check(late.fighters[0].action != counter, "not after the window")


func test_can_turn_but_not_move_while_blocking() -> void:
	var sim := _hands_sim(WAR_HAMMER, SHIELD, 200)
	var player := sim.fighters[0]
	var g := SHIELD.defense
	_run(sim, g.startup + g.active + 2, _hold_defense(0, 100))
	var pos := player.pos
	_run(sim, 10, _hold_defense(g.startup + g.active + 2, 10, 2))
	_check(player.holding_block and player.facing == 2, "turned while blocking")
	_check(player.pos == pos, "didn't move")


func test_block_resumes_after_blockstun_when_held() -> void:
	var sim := _hands_sim(WAR_HAMMER, SHIELD)
	var player := sim.fighters[0]
	var g := SHIELD.defense
	var light := FISTS.light_attack
	var attack_at := g.startup + g.active + 5
	_run(sim, attack_at + light.startup + light.hitstop + light.blockstun + 2,
		_block_schedule(attack_at + 200, attack_at))
	_check(player.action == g and player.holding_block, "blocking again after the blockstun")


func test_letting_go_in_blockstun_goes_to_rf() -> void:
	var sim := _hands_sim(WAR_HAMMER, SHIELD)
	var player := sim.fighters[0]
	var g := SHIELD.defense
	var light := FISTS.light_attack
	var attack_at := g.startup + g.active + 5
	var hit_at := attack_at + light.startup
	# Held until the block, then let go.
	_run(sim, hit_at + light.hitstop + light.blockstun + 2, _block_schedule(hit_at + 1, attack_at))
	_check(player.action == g and player.phase() == FighterState.Phase.RECOVERY,
		"into the block's RF after the blockstun")


## Blocks the dummy's heavy (a blockstun longer than the window) while
## holding; the player presses `button` `delay` frames after the hit freeze
## ends. Returns the sim after that press.
func _press_after_block(button: String, delay: int, off := SHIELD) -> CombatSim:
	var sim := _hands_sim(WAR_HAMMER, off)
	var g := off.defense
	var heavy := FISTS.heavy_attack
	var attack_at := g.startup + g.active + 5
	var free_at := attack_at + heavy.startup + heavy.hitstop
	var schedule := _block_schedule(free_at + delay + 1, attack_at, Facing.NONE, "heavy")
	var press := _input(button)
	press.defense_held = true
	schedule[free_at + delay] = [press, null]
	_run(sim, free_at + delay + 1, schedule)
	return sim


func test_guard_counter_in_the_window() -> void:
	var counter := SHIELD.defense.guard_counter
	var first := _press_after_block("medium", 0)
	_check(first.fighters[0].action == counter, "medium on the first frame after the freeze: the counter")
	_check(first.fighters[0].is_invulnerable(), "invulnerable")
	var last := _press_after_block("medium", SHIELD.defense.guard_cancel_frames - 1)
	_check(last.fighters[0].action == counter, "still in the window on its last frame")
	var player := last.fighters[0]
	var sim := last
	# One frame of the counter already ran.
	_run(sim, counter.invulnerable_frames - 2)
	_check(player.is_invulnerable(), "invulnerable through its SF")
	_run(sim, 1)
	_check(not player.is_invulnerable(), "and no longer once it's active")


func test_guard_counter_window_closes() -> void:
	var sim := _press_after_block("medium", SHIELD.defense.guard_cancel_frames)
	var player := sim.fighters[0]
	_check(FISTS.heavy_attack.blockstun > SHIELD.defense.guard_cancel_frames + 1, "test setup: long blockstun")
	_check(player.status == FighterState.Status.BLOCKSTUN, "too late: still in blockstun, no counter")


func test_block_dash_in_the_window() -> void:
	var sim := _press_after_block("dodge", 0)
	_check(sim.fighters[0].action == PLAYER.dodge, "dodged out of the blockstun")
	sim = _press_after_block("dodge", SHIELD.defense.guard_cancel_frames)
	_check(sim.fighters[0].status == FighterState.Status.BLOCKSTUN, "too late to dash out")


func test_guard_counter_needs_a_blocked_hit() -> void:
	var sim := _hands_sim(WAR_HAMMER, SHIELD, 200)
	var player := sim.fighters[0]
	_check(not sim.can_start(player, SHIELD.defense.guard_counter), "no counter from neutral")
	_run(sim, 1, {0: [_input("medium"), null]})
	_check(player.action == SHIELD.medium_attack, "medium is the plain Shield Bash")


func test_guard_counter_gatlings_into_the_heavy() -> void:
	var counter := SHIELD.defense.guard_counter
	var sim := _press_after_block("medium", 0)
	var player := sim.fighters[0]
	var dummy := sim.fighters[1]
	# Press LB again during the counter's hit freeze.
	var hit_tick := -1
	for _i in 40:
		var press := _input("medium") if hit_tick >= 0 and sim.tick == hit_tick + 1 else SimInput.new()
		_run(sim, 1, {sim.tick: [press, null]})
		if hit_tick < 0 and player.hit_landed:
			hit_tick = sim.tick - 1
	_check(hit_tick >= 0, "the counter hits")
	_check(player.chain_length == 2 and player.action == WAR_HAMMER.heavy_attack, "LB again: the sword heavy")
	_check(dummy.health() == dummy.stats.max_health - _dmg(counter) - _dmg(WAR_HAMMER.heavy_attack),
		"counter and heavy both hit")


func test_sword_and_shield_gatling_is_a_true_combo() -> void:
	var light := WAR_HAMMER.light_attack
	var medium := SHIELD.medium_attack
	var heavy := WAR_HAMMER.heavy_attack
	var sim := _hands_sim(WAR_HAMMER, SHIELD, light.reach - 5)
	var dummy := sim.fighters[1]
	var light_hit := light.startup
	var medium_hit := light_hit + light.hitstop + medium.startup
	var heavy_hit := medium_hit + medium.hitstop + heavy.startup
	var schedule := {
		0: [_input("light"), null],
		light_hit + 1: [_input("light"), null],
		medium_hit + 1: [_input("light"), null],
	}
	var escaped := false
	for _i in heavy_hit + 1:
		_run(sim, 1, schedule)
		if sim.tick > light_hit and sim.tick <= heavy_hit and dummy.status != FighterState.Status.HITSTUN:
			escaped = true
	_check(not escaped, "sword light, Shield Bash, sword heavy: no gap")
	_check(dummy.health() == dummy.stats.max_health - _dmg(light) - _dmg(medium) - _dmg(heavy),
		"all three hit")
	_check(sim.fighters[0].chain_length == 3, "chain length is 3")


# --- Weapon sets ---

## Player with the sword and shield in set 1 and the Spear in set 2.
func _two_sets_sim() -> CombatSim:
	var sim := _hands_sim(WAR_HAMMER, SHIELD, 200)
	sim.fighters[0].stats.weapon_2 = SPEAR
	return sim


func test_weapon_swap_switches_sets_on_its_first_af() -> void:
	var sim := _two_sets_sim()
	var player := sim.fighters[0]
	var swap := CONFIG.weapon_swap
	_run(sim, swap.startup, {0: [_input("swap"), null]})
	_check(player.action == swap and player.weapon_set == 0, "still set 1 during SF")
	_run(sim, 1)
	_check(player.weapon_set == 1 and sim.weapon_of(player) == SPEAR, "set 2 from the first AF frame")
	_run(sim, swap.total_frames())
	_check(player.status == FighterState.Status.FREE, "free after the swap's RF")
	_run(sim, 1, {sim.tick: [_input("heavy"), null]})
	_check(player.action == SPEAR.heavy_attack, "attacks come from set 2")
	_run(sim, 80)
	_run(sim, swap.startup + 1, {sim.tick: [_input("swap"), null]})
	_check(player.weapon_set == 0 and sim.weapon_of(player).light_attack == WAR_HAMMER.light_attack, "and back")


func test_weapon_swap_replaces_an_action_in_its_sf() -> void:
	var sim := _two_sets_sim()
	var player := sim.fighters[0]
	var stamina := player.stamina_milli
	_run(sim, 1, {0: [_input("heavy"), null]})
	_check(player.action == WAR_HAMMER.heavy_attack, "heavy started")
	_run(sim, 1, {1: [_input("swap"), null]})
	_check(player.action == CONFIG.weapon_swap, "RT then LT: the swap replaces the heavy in its SF")
	_check(player.stamina_milli == stamina, "the heavy's Stamina is given back")


func test_weapon_swap_does_not_cancel_after_sf() -> void:
	var sim := _two_sets_sim()
	var player := sim.fighters[0]
	var light := WAR_HAMMER.light_attack
	_run(sim, light.startup + 1, {0: [_input("light"), null], light.startup: [_input("swap"), null]})
	_check(player.action == light and player.weapon_set == 0, "no swap out of an attack's AF")


# --- Weapon classes and stat scaling ---

const STAFF: WeaponData = preload("res://data/weapons/staff/staff.tres")
const MACE: WeaponData = preload("res://data/weapons/sacred_mace/sacred_mace.tres")
const BOW: WeaponData = preload("res://data/weapons/hunting_bow/hunting_bow.tres")
const LUNGE: ActionData = preload("res://data/specials/lunge.tres")
const CYCLONE_SLASH: ActionData = preload("res://data/specials/cyclone_slash.tres")
const ARCANE_ORB: ActionData = preload("res://data/specials/arcane_orb.tres")
const ARCANE_NOVA: ActionData = preload("res://data/specials/arcane_nova.tres")
const HOLY_PILLAR: ActionData = preload("res://data/specials/holy_pillar.tres")
const HEAL: ActionData = preload("res://data/specials/heal.tres")
const RETREATING_SHOT: ActionData = preload("res://data/specials/retreating_shot.tres")
const PINNING_SHOT: ActionData = preload("res://data/specials/pinning_shot.tres")


## Player holding `main` and `off` at (0, 0) facing east, with `specials` on X,
## B and Y and the given stats ({"strength": 50, ...}); dummy (no AI, no
## armor) `gap` px away (body edge to body edge) to the east, facing west.
func _class_sim(main: WeaponData, off: WeaponData = null, gap := 20, specials: Array[ActionData] = [],
		stats := {}) -> CombatSim:
	var player: FighterStats = PLAYER.duplicate()
	player.weapon = main
	player.off_hand = off
	player.weapon_2 = null
	player.off_hand_2 = null
	if not specials.is_empty():
		player.specials = specials
	for key in stats:
		player.set(key, stats[key])
	var dummy: FighterStats = DUMMY.duplicate()
	dummy.ai_attack_interval = 0
	var sim := CombatSim.new(CONFIG)
	sim.add_fighter(player, Vector2i(0, 0), 0)
	sim.add_fighter(dummy, Vector2i(player.body_radius + dummy.body_radius + gap, 0), 4)
	return sim


## Whether pressing `button` on the next tick starts action `a`.
func _starts(sim: CombatSim, button: String, a: ActionData) -> bool:
	_run(sim, 1, {sim.tick: [_input(button), null]})
	return sim.fighters[0].action == a


## Damage (×1000) the dummy took.
func _damage_taken_milli(sim: CombatSim) -> int:
	var dummy := sim.fighters[1]
	return dummy.stats.max_health * 1000 - dummy.health_milli


func test_class_skill_needs_a_weapon_of_its_class() -> void:
	var sim := _class_sim(SPEAR, null, 300, [FIREBALL])
	_check(not _starts(sim, "x", FIREBALL), "no Fireball (Magic) with a Spear (Melee)")
	_check(sim.fighters[0].mana_milli == PLAYER.max_mana * 1000, "and no Mana spent")
	_check(_starts(_class_sim(STAFF, null, 300, [FIREBALL]), "x", FIREBALL), "Fireball with a Staff (Magic)")


func test_fists_count_as_a_melee_weapon() -> void:
	_check(_starts(_class_sim(null, null, 300, [DRAGON_PUNCH]), "x", DRAGON_PUNCH), "Dragon Punch with Fists")
	_check(not _starts(_class_sim(null, null, 300, [FIREBALL]), "x", FIREBALL), "no Fireball with Fists")


func test_either_hand_gives_its_class() -> void:
	var specials: Array[ActionData] = [HOLY_PILLAR, DRAGON_PUNCH]
	_check(_starts(_class_sim(WAR_HAMMER, MACE, 300, specials), "x", HOLY_PILLAR), "Incantation from the off-hand Mace")
	_check(_starts(_class_sim(WAR_HAMMER, MACE, 300, specials), "b", DRAGON_PUNCH), "Martial from the main-hand Sword")
	_check(_starts(_class_sim(MACE, null, 300, specials), "x", HOLY_PILLAR), "the Mace alone too")


func test_two_handed_weapon_ignores_the_off_hand() -> void:
	var specials: Array[ActionData] = [HOLY_PILLAR, FIREBALL]
	_check(not _starts(_class_sim(STAFF, MACE, 300, specials), "x", HOLY_PILLAR),
		"no Incantation from an off hand next to a two-handed Staff")
	_check(_starts(_class_sim(STAFF, MACE, 300, specials), "b", FIREBALL), "the Staff's Magic works")


func test_weapon_swap_changes_the_usable_classes() -> void:
	var sim := _class_sim(SPEAR, null, 300, [FIREBALL])
	sim.fighters[0].stats.weapon_2 = STAFF
	_check(not _starts(sim, "x", FIREBALL), "no Fireball in the Spear set")
	var swap := CONFIG.weapon_swap
	_run(sim, swap.total_frames() + 1, {sim.tick: [_input("swap"), null]})
	_check(sim.fighters[0].weapon_set == 1, "swapped to the Staff set")
	_check(_starts(sim, "x", FIREBALL), "Fireball in the Staff set")


func test_neutral_skill_works_with_any_weapon() -> void:
	for w in [null, SPEAR, STAFF, MACE, BOW]:
		var name: String = "Fists" if w == null else w.display_name
		_check(_starts(_class_sim(w, null, 300, [DASH]), "x", DASH), "Lightning Dash with %s" % name)


func test_supers_and_ultimates_need_their_class() -> void:
	for pair in [[SPEAR, false], [STAFF, true]]:
		var sim := _class_sim(pair[0], null, 300)
		sim.fighters[0].stats.supers = [SUPER_FIREBALL, BARRAGE]
		sim.fighters[0].super_milli = 3 * BAR
		_check(_starts(sim, "s1", SUPER_FIREBALL) == pair[1],
			"Super Fireball (Magic) with the %s: %s" % [pair[0].display_name, pair[1]])
	for pair in [[SPEAR, false], [MACE, true]]:
		var sim := _class_sim(pair[0], null, 300)
		sim.fighters[0].stats.ultimate = THUNDER_GOD
		sim.fighters[0].super_milli = 3 * BAR
		_check(_starts(sim, "ult", THUNDER_GOD) == pair[1],
			"Thunder God (Incantation) with the %s: %s" % [pair[0].display_name, pair[1]])
	var neutral := _class_sim(BOW, null, 300)
	neutral.fighters[0].super_milli = 3 * BAR
	_check(_starts(neutral, "ult", RAGE_GRAB), "Rage Grab (Neutral) with a Bow")


func test_ai_only_uses_supers_its_weapons_allow() -> void:
	var sim := _make_ai_sim(250, func(p: AiProfile):
		_supers_only(p)
		p.super_ranged_percent = 100)
	# The Brigand's own loadout: a Club (Melee) only.
	sim.fighters[1].stats.off_hand = null
	sim.fighters[1].super_milli = BAR
	_check(not _ai_used(sim, 60, SUPER_FIREBALL), "no Super Fireball (Magic) with only a Club")


## Damage ×1000 of `damage` with a scaling bonus (hundredths of a percent).
func _scaled(damage: int, bonus: int) -> int:
	return damage * 1000 * (10000 + bonus) / 10000


func test_strength_scales_melee_damage() -> void:
	# Fists: Strength 100. 50 Strength counts as 54 (diminishing returns): +54%.
	# The flat melee bonus joins the base damage, at the light's percent.
	var light := FISTS.light_attack
	var flat := 54 * _rules().melee_bonus_milli_per_point * light.damage_percent / 100
	for entry in [[{}, _scaled(_dmg(light), 0)],
			[{"strength": 50}, (_dmg(light) * 1000 + flat) * 15400 / 10000],
			[{"intelligence": 50}, _scaled(_dmg(light), 0)]]:
		var sim := _class_sim(null, null, 20, [], entry[0])
		_run(sim, light.startup + 1, {0: [_input("light"), null]})
		_check(_damage_taken_milli(sim) == entry[1],
			"Fists light with %s: %d (got %d)" % [entry[0], entry[1], _damage_taken_milli(sim)])


func test_class_skill_scales_with_its_weapon() -> void:
	# Staff: Magic scaling Intelligence 100, Precision 20, +20% for being
	# two-handed. The Fireball is a projectile, so Strength adds nothing.
	for entry in [[{"intelligence": 50}, 6480], [{"precision": 50}, 1296], [{"strength": 50}, 0]]:
		var sim := _class_sim(STAFF, null, 100, [FIREBALL], entry[0])
		_run(sim, 60, {0: [_input("x"), null]})
		_check(_damage_taken_milli(sim) == _scaled(_dmg(FIREBALL), entry[1]),
			"Fireball with %s (got %d)" % [entry[0], _damage_taken_milli(sim)])


func test_neutral_skill_uses_its_own_scaling() -> void:
	# No own scaling: the weapon in hand changes nothing.
	for w in [STAFF, SPEAR]:
		var sim := _class_sim(w, null, 40, [DASH], {"intelligence": 50})
		_run(sim, DASH.total_frames(), {0: [_input("x"), null]})
		_check(_damage_taken_milli(sim) == _dmg(DASH) * 1000, "Lightning Dash with the %s: base damage" % w.display_name)
	var scaled: ActionData = DASH.duplicate()
	scaled.own_scaling = StatScaling.new()
	scaled.own_scaling.precision = 100
	var sim := _class_sim(STAFF, null, 40, [scaled], {"precision": 50})
	_run(sim, DASH.total_frames(), {0: [_input("x"), null]})
	_check(_damage_taken_milli(sim) == _scaled(_dmg(DASH), 5400), "with its own Precision scaling: +54%")


func test_one_scaling_for_every_type() -> void:
	# Sacred Mace: Melee and Holy, one scaling (Strength 50 + Spirit 50). Its
	# attacks and its Holy Skills get the same Power: +27% at Spirit 50.
	_check(MACE.has_type(ActionData.WeaponClass.MELEE) and MACE.has_type(ActionData.WeaponClass.HOLY),
		"the Mace is Melee and Holy")
	var light := MACE.light_attack
	var sim := _class_sim(MACE, null, 20, [], {"spirit": 50})
	_run(sim, light.startup + 1, {0: [_input("light"), null]})
	_check(_damage_taken_milli(sim) == _scaled(_dmg(light), 2700), "Mace light with Spirit 50: Power +27%")
	var pillar := _class_sim(MACE, null, 0, [HOLY_PILLAR], {"spirit": 50})
	pillar.fighters[1].pos = Vector2i(100, 0) * CombatSim.UNITS_PER_PX
	_run(pillar, HOLY_PILLAR.startup + HOLY_PILLAR.projectile.lifetime + 1, {0: [_input("x"), null]})
	_check(_damage_taken_milli(pillar) == _scaled(_dmg(HOLY_PILLAR), 2700), "Holy Pillar with Spirit 50: +27%")


func test_dual_wielded_spells_average_both_scalings() -> void:
	# Wand and Catalyst both scale with Intelligence and Precision, so the
	# stat-weighted average is a plain one.
	var sim := _class_sim(WAND, CATALYST, 100, [ARCANE_ORB], {"intelligence": 50})
	_run(sim, 90, {0: [_input("x"), null]})
	var one := _class_sim(WAND, null, 100, [ARCANE_ORB], {"intelligence": 50})
	_run(one, 90, {0: [_input("x"), null]})
	var s := sim.fighters[0].stats
	var wand := WAND.scaling_bonus(s, _rules())
	var catalyst := CATALYST.scaling_bonus(s, _rules())
	var orb_hits := _damage_taken_milli(one) / _scaled(_dmg(ARCANE_ORB), wand)
	_check(orb_hits > 0 and _damage_taken_milli(one) == orb_hits * _scaled(_dmg(ARCANE_ORB), wand),
		"the Wand alone: its own scaling per hit")
	_check(_damage_taken_milli(sim) == orb_hits * _scaled(_dmg(ARCANE_ORB), (wand + catalyst) / 2),
		"Wand + Catalyst: the average of both per hit (got %d)" % _damage_taken_milli(sim))


func test_hands_combine_by_stat_weighted_average() -> void:
	var rules := _rules()
	_check(rules.combine_hands([100], [0]) == 100, "one hand: its own value")
	_check(rules.combine_hands([100, 40], [3, 1]) == 85, "(100 × 3 + 40 × 1) / 4")
	_check(rules.combine_hands([100, 40], [0, 0]) == 70, "no points in either: a plain average")
	# A Spirit catalyst next to the Wand: 50 Intelligence and 25 Spirit, so the
	# Wand counts twice as much.
	var spirit_catalyst: WeaponData = CATALYST.duplicate()
	spirit_catalyst.scaling = StatScaling.new()
	spirit_catalyst.scaling.spirit = 100
	var stats := {"intelligence": 50, "spirit": 25}
	var sim := _class_sim(WAND, spirit_catalyst, 100, [FIREBALL], stats)
	_run(sim, 60, {0: [_input("x"), null]})
	var s := sim.fighters[0].stats
	var wand := WAND.scaling_bonus(s, rules)
	var other := spirit_catalyst.scaling_bonus(s, rules)
	var expected := _scaled(_dmg(FIREBALL), (wand * 50 + other * 25) / 75)
	_check(_damage_taken_milli(sim) == expected, "Fireball: %d (got %d)" % [expected, _damage_taken_milli(sim)])


func test_two_handed_weapons_get_more_scaling() -> void:
	var one_handed: WeaponData = STAFF.duplicate()
	one_handed.two_handed = false
	var stats := {"intelligence": 50}
	var two := _class_sim(STAFF, null, 100, [FIREBALL], stats)
	var one := _class_sim(one_handed, null, 100, [FIREBALL], stats)
	for sim in [two, one]:
		_run(sim, 60, {0: [_input("x"), null]})
	_check(_damage_taken_milli(one) == _scaled(_dmg(FIREBALL), 5400), "one-handed: +54%")
	_check(_damage_taken_milli(two) == _scaled(_dmg(FIREBALL), 5400 * _rules().two_handed_scaling_percent / 100),
		"two-handed: +20% on the scaling (+64.8%)")


func test_weapon_attacks_deal_a_percent_of_the_weapon_damage() -> void:
	for w in [FISTS, GREATMAUL, STAFF]:
		for a in [w.light_attack, w.medium_attack, w.heavy_attack]:
			_check(w.attack_damage(a) == (w.damage * a.damage_percent + 50) / 100,
				"%s %s: %d%% of %d" % [w.display_name, a.id, a.damage_percent, w.damage])
	var light := GREATMAUL.light_attack
	var sim := _class_sim(GREATMAUL, null, 20)
	_run(sim, light.startup + 1, {0: [_input("light"), null]})
	_check(_damage_taken_milli(sim) == GREATMAUL.attack_damage(light) * 1000, "the Greatmaul light hits for it")


func test_attack_skills_take_the_weapon_damage() -> void:
	# Lunge (Melee, 100%): the held weapon's damage, so a Greatmaul lunge hits
	# harder than a punch.
	for w in [FISTS, GREATMAUL]:
		var sim := _class_sim(w if w != FISTS else null, null, 70, [LUNGE])
		_run(sim, LUNGE.total_frames(), {0: [_input("x"), null]})
		_check(_damage_taken_milli(sim) == w.attack_damage(LUNGE) * 1000,
			"Lunge with %s: %d" % [w.display_name, w.attack_damage(LUNGE)])
	# Dual wielded: War Hammer and Round Shield both scale with Strength, so
	# the two hands' damages average.
	var stats := {"strength": 40}
	var dual := _class_sim(WAR_HAMMER, SHIELD, 70, [LUNGE], stats)
	_run(dual, LUNGE.total_frames(), {0: [_input("x"), null]})
	var flat := dual.rules.melee_bonus_milli(dual.fighters[0].stats)
	var hands: Array[int] = []
	for w in [WAR_HAMMER, SHIELD]:
		var base: int = w.attack_damage(LUNGE) * 1000 + flat * LUNGE.damage_percent / 100
		hands.append(base * (10000 + w.scaling_bonus(dual.fighters[0].stats, dual.rules)) / 10000)
	_check(_damage_taken_milli(dual) == (hands[0] + hands[1]) / 2,
		"War Hammer + Round Shield: the average of both hands (got %d)" % _damage_taken_milli(dual))


const WASP_CROSSBOW: WeaponData = preload("res://data/weapons/wasp_crossbow/wasp_crossbow.tres")


func test_power_combines_both_hands_whatever_their_types() -> void:
	# War Hammer (Melee, Strength) + Wasp Hand Crossbow (Ranged, Precision):
	# no shared type, but both hands count, weighted by their stats' points.
	var sim := _class_sim(WAR_HAMMER, WASP_CROSSBOW, 70, [], {"strength": 40, "precision": 20})
	var f := sim.fighters[0]
	var rules := sim.rules
	var hammer := WAR_HAMMER.scaling_bonus(f.stats, rules)
	var crossbow := WASP_CROSSBOW.scaling_bonus(f.stats, rules)
	_check(sim.power(f) == (hammer * 40 + crossbow * 20) / 60,
		"Power: (hammer × 40 + crossbow × 20) / 60 (got %d)" % sim.power(f))
	var alone := _class_sim(WAR_HAMMER, null, 70, [], {"strength": 40, "precision": 20})
	_check(alone.power(alone.fighters[0]) == hammer, "one weapon: its own scaling")
	# A weapon with two stats counts both (a Flail: Strength and Spirit).
	var flail: WeaponData = WAR_HAMMER.duplicate()
	flail.scaling = StatScaling.new()
	flail.scaling.strength = 60
	flail.scaling.spirit = 60
	var s := FighterStats.new()
	s.strength = 20
	s.spirit = 10
	_check(rules.power([flail], s) == (rules.eff(20) * 60 + rules.eff(10) * 60) / 1000,
		"Flail at Str 20 / Spirit 10: 20 × 60 + 10 × 60, after diminishing returns")


func test_weapon_attacks_scale_with_power() -> void:
	# The hammer's light, with a crossbow in the other hand: the hammer's base
	# × (1 + Power), and Power counts both hands.
	var light := WAR_HAMMER.light_attack
	var sim := _class_sim(WAR_HAMMER, WASP_CROSSBOW, 20, [], {"strength": 40, "precision": 20})
	_run(sim, light.startup + 1, {0: [_input("light"), null]})
	var f := sim.fighters[0]
	var base: int = WAR_HAMMER.attack_damage(light) * 1000 + sim.rules.melee_bonus_milli(f.stats) * light.damage_percent / 100
	var expected: int = base * (10000 + sim.power(f)) / 10000
	_check(sim.power(f) != WAR_HAMMER.scaling_bonus(f.stats, sim.rules),
		"the crossbow changes Power")
	_check(_damage_taken_milli(sim) == expected, "hammer light: base × (1 + Power) = %d (got %d)" % [expected, _damage_taken_milli(sim)])


func test_typed_skills_scale_with_power() -> void:
	var stats := {"strength": 40, "precision": 20}
	# Lunge (Melee) with the hammer in hand and a crossbow in the other: the
	# hammer's base, scaled by Power.
	var sim := _class_sim(WAR_HAMMER, WASP_CROSSBOW, 70, [LUNGE], stats)
	_run(sim, LUNGE.total_frames(), {0: [_input("x"), null]})
	var f := sim.fighters[0]
	var base: int = WAR_HAMMER.attack_damage(LUNGE) * 1000 + sim.rules.melee_bonus_milli(f.stats) * LUNGE.damage_percent / 100
	var expected: int = base * (10000 + sim.power(f)) / 10000
	_check(_damage_taken_milli(sim) == expected, "Lunge: hammer base × (1 + Power) = %d (got %d)" % [expected, _damage_taken_milli(sim)])
	# Arcane Orb (Magic) with Wand + War Hammer: the spell scales with Power.
	var orb := _class_sim(WAND, WAR_HAMMER, 100, [ARCANE_ORB], {"intelligence": 50, "strength": 30})
	_run(orb, 90, {0: [_input("x"), null]})
	var power := orb.power(orb.fighters[0])
	var hit := _scaled(_dmg(ARCANE_ORB), power)
	_check(_damage_taken_milli(orb) > 0 and _damage_taken_milli(orb) % hit == 0,
		"Arcane Orb: each hit scales with Power (+%d)" % power)


func test_projectile_keeps_the_scaling_it_was_fired_with() -> void:
	var sim := _class_sim(STAFF, null, 200, [FIREBALL], {"intelligence": 50})
	_run(sim, FIREBALL.startup + 1, {0: [_input("x"), null]})
	_check(sim.projectiles.size() == 1, "the Fireball is in flight")
	sim.fighters[0].stats.intelligence = 0
	_run(sim, 60)
	_check(_damage_taken_milli(sim) == _scaled(_dmg(FIREBALL), 6480), "it hits with the Intelligence it was fired with")


func test_staff_full_gatling_ends_in_a_bolt() -> void:
	var light := STAFF.light_attack
	var medium := STAFF.medium_attack
	var heavy := STAFF.heavy_attack
	_check(STAFF.two_handed and STAFF.types() == [ActionData.WeaponClass.MAGIC], "two-handed Magic weapon")
	_check(heavy.projectile != null, "the heavy fires a bolt")
	var sim := _class_sim(STAFF, null, light.reach)
	var dummy := sim.fighters[1]
	var light_hit := light.startup
	var medium_hit := light_hit + light.hitstop + medium.startup
	var schedule := {
		0: [_input("light"), null],
		light_hit + 1: [_input("light"), null],
		medium_hit + 1: [_input("light"), null],
	}
	var most := 0
	for _i in medium_hit + medium.hitstop + heavy.startup + 20:
		_run(sim, 1, schedule)
		most = maxi(most, dummy.combo_hits)
	_check(most == 3, "jab, sweep, bolt: a 3-hit combo (got %d)" % most)
	_check(dummy.health() == dummy.stats.max_health - _dmg(light) - _dmg(medium) - _dmg(heavy),
		"all three hit")


func test_bow_point_blank_gatling_hits_with_the_melee_hitbox() -> void:
	# Every attack that fires a projectile also has a melee hitbox: up close it
	# hits (once, not again with the arrow) and starts or continues a gatling.
	var light := BOW.light_attack
	var medium := BOW.medium_attack
	var heavy := BOW.heavy_attack
	for a in [light, medium, heavy]:
		_check(a.projectile != null and a.has_melee_hitbox(), "%s fires an arrow and has a melee hitbox" % a.display_name)
	var sim := _class_sim(BOW, null, light.reach)
	var player := sim.fighters[0]
	var dummy := sim.fighters[1]
	var light_hit := light.startup
	var medium_hit := light_hit + light.hitstop + medium.startup
	var schedule := {
		0: [_input("light"), null],
		light_hit + 1: [_input("light"), null],
		medium_hit + 1: [_input("light"), null],
	}
	var most := 0
	var longest_chain := 0
	for _i in medium_hit + medium.hitstop + heavy.startup + 40:
		_run(sim, 1, schedule)
		most = maxi(most, dummy.combo_hits)
		longest_chain = maxi(longest_chain, player.chain_length)
	_check(longest_chain == 3, "light, medium, heavy: a full gatling (got %d)" % longest_chain)
	_check(most == 3, "a 3-hit combo (got %d)" % most)
	_check(dummy.health() == dummy.stats.max_health - _dmg(light) - _dmg(medium) - _dmg(heavy),
		"each attack hits once: the arrows pass through")


## Every weapon attack (light, medium, heavy, guard counter) has a melee
## hitbox (a reach or an area), projectile or not. Skills don't need one.
func test_every_weapon_attack_has_a_melee_hitbox() -> void:
	var paths: Array[String] = []
	_find_resources("res://data/weapons", paths)
	var missing: Array[String] = []
	var count := 0
	for path in paths:
		var a := load(path) as ActionData
		if a == null or a.kind != ActionData.Kind.ATTACK or a.is_special or a.is_gauge_move:
			continue
		count += 1
		if a.no_hitbox or not a.has_melee_hitbox() or (a.reach <= 0 and a.area_radius <= 0):
			missing.append(path)
	_check(count > 50 and missing.is_empty(), "%d weapon attacks, all with a melee hitbox (missing: %s)" % [count, missing])


func _find_resources(dir: String, out: Array[String]) -> void:
	var d := DirAccess.open(dir)
	for sub in d.get_directories():
		_find_resources(dir + "/" + sub, out)
	for file in d.get_files():
		if file.ends_with(".tres"):
			out.append(dir + "/" + file)


## Skills keep no melee hitbox: up close a Fireball hits with the fireball
## itself, once, and the caster doesn't freeze.
func test_point_blank_fireball_hits_with_the_fireball() -> void:
	_check(not FIREBALL.has_melee_hitbox(), "a Fireball has no melee hitbox")
	var sim := _special_sim(50)
	var player := sim.fighters[0]
	var dummy := sim.fighters[1]
	var events := _run(sim, FIREBALL.startup + 80, {0: [_input("x"), null]})
	_check(events.filter(func(e): return e.type == "hit").size() == 1 and not player.contact, "one hit, by the fireball")
	_check(dummy.health() == dummy.stats.max_health - _dmg(FIREBALL), "special damage")


func test_bow_shoots_arrows_that_do_not_gatling() -> void:
	_check(BOW.two_handed and BOW.types() == [ActionData.WeaponClass.RANGED], "two-handed Ranged weapon")
	for a in [BOW.light_attack, BOW.medium_attack, BOW.heavy_attack]:
		_check(a.projectile != null, "%s fires an arrow" % a.display_name)
	# The light is a short snap shot (2026-10-21): about 240 px past the body.
	var sim := _class_sim(BOW, null, 220)
	var player := sim.fighters[0]
	var dummy := sim.fighters[1]
	var light := BOW.light_attack
	var hit_at := -1
	var longest_chain := 0
	for _i in 60:
		var schedule := {}
		if hit_at >= 0 and sim.tick <= hit_at + 4:
			schedule[sim.tick] = [_input("light"), null]
		elif sim.tick == 0:
			schedule[0] = [_input("light"), null]
		_run(sim, 1, schedule)
		if hit_at < 0 and dummy.health() < dummy.stats.max_health:
			hit_at = sim.tick
		longest_chain = maxi(longest_chain, player.chain_length)
	_check(hit_at >= 0, "the arrow hits 220 px away")
	_check(dummy.health() == dummy.stats.max_health - _dmg(light), "once")
	_check(longest_chain == 1, "no gatling off an arrow")


func test_sacred_mace_smite_hits_all_around() -> void:
	_check(not MACE.two_handed and MACE.has_type(ActionData.WeaponClass.HOLY), "one-handed Holy weapon")
	var smite := MACE.heavy_attack
	var sim := _class_sim(MACE, null, 20)
	var dummy := sim.fighters[1]
	dummy.pos = Vector2i(-50, 0) * CombatSim.UNITS_PER_PX
	_run(sim, smite.startup + 1, {0: [_input("heavy"), null]})
	_check(dummy.health() == dummy.stats.max_health - _dmg(smite), "the Smite hits behind the user")
	_run(sim, smite.hitstop + smite.push_frames + 2)
	_check(dummy.pos.x <= (-50 - smite.push_distance) * CombatSim.UNITS_PER_PX + 100, "and pushes it away")


func test_lunge_closes_in_and_links_into_a_light() -> void:
	var sim := _class_sim(null, null, 70, [LUNGE])
	var player := sim.fighters[0]
	var dummy := sim.fighters[1]
	var lunge_end := LUNGE.total_frames() + LUNGE.hitstop
	var schedule := {0: [_input("x"), null], lunge_end - 1: [_input("light"), null]}
	var most := 0
	for _i in lunge_end + FISTS.light_attack.startup + 2:
		_run(sim, 1, schedule)
		most = maxi(most, dummy.combo_hits)
		if sim.tick == lunge_end - 1:
			_check(player.pos.x < LUNGE.move_distance * CombatSim.UNITS_PER_PX, "the lunge stopped on contact")
	_check(most == 2, "lunge, light: a 2-hit combo (got %d)" % most)


func test_cyclone_slash_hits_all_around() -> void:
	for offset in [Vector2i(50, 0), Vector2i(-50, 0), Vector2i(0, 60)]:
		var sim := _class_sim(null, null, 20, [CYCLONE_SLASH])
		var dummy := sim.fighters[1]
		dummy.pos = offset * CombatSim.UNITS_PER_PX
		_run(sim, CYCLONE_SLASH.startup + 1, {0: [_input("x"), null]})
		_check(dummy.health() == dummy.stats.max_health - _dmg(CYCLONE_SLASH), "hits at %s" % offset)


func test_arcane_orb_hits_three_times() -> void:
	var sim := _class_sim(STAFF, null, 100, [ARCANE_ORB])
	var dummy := sim.fighters[1]
	var most := 0
	for _i in 150:
		_run(sim, 1, {0: [_input("x"), null]})
		most = maxi(most, dummy.combo_hits)
	_check(dummy.health() == dummy.stats.max_health - 3 * _dmg(ARCANE_ORB), "3 hits")
	_check(most == 3, "as one combo (got %d)" % most)


func test_arcane_nova_is_a_reversal() -> void:
	_check(ARCANE_NOVA.invulnerable_from == 0 and ARCANE_NOVA.invulnerable_frames == ARCANE_NOVA.startup,
		"invulnerable for exactly its SF")
	var sim := _class_sim(STAFF, null, 10, [ARCANE_NOVA])
	var player := sim.fighters[0]
	var dummy := sim.fighters[1]
	var strike := DUMMY.weapon.light_attack
	var x := dummy.pos.x
	var events := _run(sim, strike.startup + 1, {
		0: [null, _input("light", 4)],
		strike.startup: [_input("x"), null],
	})
	_check(_has_event(events, "evade"), "the strike went through the nova's SF")
	_run(sim, 40)
	_check(player.health() == PLAYER.max_health, "no damage taken")
	_check(dummy.health() == dummy.stats.max_health - _dmg(ARCANE_NOVA), "the nova hit")
	_check(dummy.pos.x - x >= ARCANE_NOVA.push_distance * CombatSim.UNITS_PER_PX - 100, "and pushed it away")


func test_holy_pillar_strikes_a_spot_ahead() -> void:
	var at := HOLY_PILLAR.projectile.spawn_distance
	for pair in [[at, true], [40, false]]:
		var sim := _class_sim(MACE, null, 0, [HOLY_PILLAR])
		var dummy := sim.fighters[1]
		dummy.pos = Vector2i(pair[0], 0) * CombatSim.UNITS_PER_PX
		_run(sim, HOLY_PILLAR.startup + HOLY_PILLAR.projectile.lifetime + 1, {0: [_input("x"), null]})
		var hit := dummy.health() < dummy.stats.max_health
		_check(hit == pair[1], "a dummy %d px ahead %s" % [pair[0], "is hit" if pair[1] else "is not hit"])


func test_heal_restores_scaled_health() -> void:
	var top := PLAYER.max_health
	for entry in [[{}, 30, 50], [{"spirit": 50}, 30, 55], [{}, top - 5, top]]:
		var sim := _class_sim(MACE, null, 0, [HEAL], entry[0])
		var player := sim.fighters[0]
		player.health_milli = entry[1] * 1000
		_run(sim, HEAL.startup + 1, {0: [_input("x"), null]})
		_check(player.health() == entry[2], "Heal with %s from %d: %d (got %d)" % [entry[0], entry[1], entry[2],
			player.health()])
		_check(sim.fighters[1].health() == sim.fighters[1].stats.max_health, "it hits nothing")


func test_retreating_shot_backs_off_then_fires() -> void:
	var sim := _class_sim(BOW, null, 40, [RETREATING_SHOT])
	var player := sim.fighters[0]
	var dummy := sim.fighters[1]
	_run(sim, RETREATING_SHOT.startup, {0: [_input("x"), null]})
	_check(player.pos.x == RETREATING_SHOT.move_distance * CombatSim.UNITS_PER_PX,
		"backed off %d px before firing (at %d)" % [-RETREATING_SHOT.move_distance, player.pos.x])
	_run(sim, 30)
	_check(dummy.health() == dummy.stats.max_health - _dmg(RETREATING_SHOT), "then the arrow hit")


func test_pinning_shot_links_into_a_quick_shot() -> void:
	var sim := _class_sim(BOW, null, 150, [PINNING_SHOT])
	var dummy := sim.fighters[1]
	var end := PINNING_SHOT.total_frames()
	var schedule := {0: [_input("x"), null], end - 1: [_input("light"), null]}
	var most := 0
	for _i in end + 40:
		_run(sim, 1, schedule)
		most = maxi(most, dummy.combo_hits)
	_check(most == 2, "pinning shot, quick shot: a 2-hit combo (got %d)" % most)


# --- Presets (Barbarian and Wizard) ---

## The player with preset `p`'s weapons, armor and Skills, its stats at 0 so
## damage stays unscaled; dummy (no AI) `distance` px to the east.
func _preset_sim(p: FighterStats, distance := 50) -> CombatSim:
	var sim := _make_sim(distance)
	var s := sim.fighters[0].stats
	for field in ["weapon", "off_hand", "weapon_2", "off_hand_2", "specials", "supers", "ultimate",
			"specials_2", "supers_2", "ultimate_2"]:
		s.set(field, p.get(field))
	return sim


func test_weapon_set_2_has_its_own_skills() -> void:
	var sim := _preset_sim(BARBARIAN, 400)
	var player := sim.fighters[0]
	player.super_milli = sim.super_max_milli()
	_check(player.specials() == BARBARIAN.specials.slice(0, 2) and player.ultimate() == BARBARIAN.ultimate,
		"set 1 uses the set 1 Skills")
	_run(sim, 1, {0: [_input("x"), null]})
	_check(player.action == BARBARIAN.specials[0], "X starts set 1's Special")
	sim = _preset_sim(BARBARIAN, 400)
	player = sim.fighters[0]
	_run(sim, 40, {0: [_input("swap"), null]})
	_check(player.weapon_set == 1, "switched to set 2")
	_check(player.specials() == BARBARIAN.specials_2.slice(0, 2) and player.supers() == BARBARIAN.supers_2.slice(0, 1)
		and player.ultimate() == BARBARIAN.ultimate_2, "set 2 uses the set 2 Skills")
	_run(sim, 1, {sim.tick: [_input("x"), null]})
	_check(player.action == BARBARIAN.specials_2[0], "X starts set 2's Special")


func test_empty_set_2_skill_slots_use_set_1() -> void:
	var s: FighterStats = PLAYER.duplicate()
	s.specials_2 = [null, GROUND_SLAM]
	s.supers_2 = []
	var set_2 := s.specials_of(1)
	_check(set_2.size() == 2 and set_2[0] == s.specials[0] and set_2[1] == GROUND_SLAM,
		"empty Special slots keep set 1's")
	_check(s.supers_of(1) == s.supers.slice(0, 1) and s.ultimate_of(1) == s.ultimate, "no set 2 Supers or Ultimate: set 1's")
	_check(s.specials_of(0) == s.specials.slice(0, 2), "set 1 is unchanged")


func test_presets_can_use_all_their_skills() -> void:
	for p in CATALOG.presets:
		var sim := _preset_sim(p)
		var f := sim.fighters[0]
		for set in 2:
			f.weapon_set = set
			var skills: Array[ActionData] = []
			skills.append_array(f.specials())
			skills.append_array(f.supers())
			skills.append(f.ultimate())
			_check(skills.size() == 4 and not skills.has(null), "%s set %d has 2 Specials, a Super and an Ultimate"
				% [p.display_name, set + 1])
			for a in skills:
				if a:
					_check(sim.has_class_for(f, a), "%s set %d can use %s" % [p.display_name, set + 1, a.display_name])
		var all := {}
		for a in p.specials + p.specials_2 + p.supers + p.supers_2 + [p.ultimate, p.ultimate_2]:
			all[a] = true
		_check(all.size() == 12, "%s has 12 different Skills" % p.display_name)
		# Pure archetypes start dual wielding with the defensive weapon in the
		# left (off) hand; hybrids start with their two-handed weapon.
		var hybrid := p.display_name in HYBRID_PRESETS
		var dual := 1 if hybrid else 0
		_check(p.main_hand(dual) and p.off_hand_of(dual) and not p.main_hand(dual).two_handed
			and not p.off_hand_of(dual).two_handed, "%s: set %d is two one-handed weapons" % [p.display_name, dual + 1])
		_check(p.main_hand(1 - dual) and p.main_hand(1 - dual).two_handed,
			"%s: set %d is a two-handed weapon" % [p.display_name, 2 - dual])
		if not hybrid:
			var guard := p.off_hand.defense
			var main_guard := p.weapon.defense
			_check(guard.kind == ActionData.Kind.BLOCK or guard.active > main_guard.active,
				"%s: the defensive weapon is in the left hand" % p.display_name)


## The hybrid archetypes' presets (two combat stats); the rest are pure.
const HYBRID_PRESETS := ["Gladiator", "Crusader", "Druid", "Assassin", "Scholar", "Monk"]


func test_barbarian_is_the_first_preset() -> void:
	_check(CATALOG.presets.size() >= 2 and CATALOG.presets[0] == BARBARIAN and CATALOG.presets[1] == WIZARD,
		"the Barbarian, then the Wizard")


func test_preset_weapons_full_gatling_is_a_true_combo() -> void:
	for w in [WAR_HAMMER, GREATMAUL, WAND]:
		var sim := _make_sim(50)
		sim.fighters[0].stats.weapon = w
		sim.fighters[0].stats.off_hand = null
		var dummy := sim.fighters[1]
		var light: ActionData = w.light_attack
		var medium: ActionData = w.medium_attack
		var heavy: ActionData = w.heavy_attack
		var light_hit := light.startup
		var medium_hit := light_hit + light.hitstop + medium.startup
		var schedule := {
			0: [_input("light"), null],
			light_hit + 1: [_input("light"), null],
			medium_hit + 1: [_input("light"), null],
		}
		var total := _dmg(light) + _dmg(medium) + _dmg(heavy)
		var escaped := false
		for _i in 120:
			_run(sim, 1, schedule)
			if dummy.health() == dummy.stats.max_health - total:
				break
			if sim.tick > light_hit and dummy.status != FighterState.Status.HITSTUN:
				escaped = true
		_check(not escaped, "%s: the dummy stays in hitstun until the heavy hits" % w.display_name)
		_check(dummy.health() == dummy.stats.max_health - total, "%s: all three attacks hit" % w.display_name)


func test_catalyst_is_fully_magical_and_slow() -> void:
	# Every attack is a spell: a bolt, a burst around the user, a lance.
	var moves := [CATALYST.light_attack, CATALYST.medium_attack, CATALYST.heavy_attack]
	_check(CATALYST.types() == [ActionData.WeaponClass.MAGIC], "Magic only")
	_check(moves[0].projectile != null and moves[1].area_radius > 0 and moves[2].projectile != null,
		"a bolt, a burst and a lance")
	var wand := [WAND.light_attack, WAND.medium_attack, WAND.heavy_attack]
	for k in 3:
		_check(moves[k].startup > wand[k].startup and moves[k].recovery > wand[k].recovery,
			"%s is slower than the Wand's %s" % [moves[k].display_name, wand[k].display_name])
	var sim := _class_sim(CATALYST, null, 60)
	_run(sim, 40, {0: [_input("light"), null]})
	_check(sim.fighters[1].health() == sim.fighters[1].stats.max_health - _dmg(moves[0]), "the light's bolt hits 60 px away")


func test_blink_passes_through_untouchable() -> void:
	var sim := _preset_sim(WIZARD, 50)
	var player := sim.fighters[0]
	var dummy := sim.fighters[1]
	var strike := DUMMY.weapon.light_attack
	var events := _run(sim, 40, {
		0: [null, _input("light", 4)],
		strike.startup - 1: [_input("b"), null],
	})
	_check(_has_event(events, "evade"), "the strike went through the blink")
	_check(player.health() == player.stats.max_health, "no damage taken")
	_check(player.pos.x > dummy.pos.x, "ended up behind the dummy")
	_check(dummy.health() == dummy.stats.max_health, "Blink deals no damage")


func test_war_cry_shrugs_off_lights() -> void:
	var sim := _preset_sim(BARBARIAN, 50)
	var player := sim.fighters[0]
	player.stats.specials = [WAR_CRY]
	sim.fighters[1].stats.weapon = FISTS
	_run(sim, WAR_CRY.total_frames(), {0: [_input("x"), null]})
	_check(player.buff == WAR_CRY.self_buff, "War Cry buffs the user")
	var strike := FISTS.light_attack
	_run(sim, strike.startup + 1, {sim.tick: [null, _input("light", 4)]})
	_check(player.health() < player.stats.max_health, "the light still deals damage")
	_check(player.status != FighterState.Status.HITSTUN, "but doesn't make the user flinch")


func test_bone_crusher_three_blows_combo() -> void:
	var sim := _preset_sim(BARBARIAN, 60)
	var player := sim.fighters[0]
	var dummy := sim.fighters[1]
	player.weapon_set = 1
	player.super_milli = sim.super_max_milli()
	var second := BONE_CRUSHER.next_action
	var finisher := second.next_action
	var total := _dmg(BONE_CRUSHER, GREATMAUL) + _dmg(second, GREATMAUL) + _dmg(finisher, GREATMAUL)
	var first_hit := -1
	var escaped := false
	var events: Array[Dictionary] = []
	for _i in 120:
		events.append_array(_run(sim, 1, {0: [_input("s1"), null]}))
		if first_hit < 0 and dummy.health() < dummy.stats.max_health:
			first_hit = sim.tick
		if dummy.health() == dummy.stats.max_health - total:
			break
		if first_hit >= 0 and dummy.status != FighterState.Status.HITSTUN:
			escaped = true
	_check(events.filter(func(e): return e.type == "hit").size() == 3, "three blows hit")
	_check(dummy.health() == dummy.stats.max_health - total, "all damage (%d)" % total)
	_check(not escaped, "the dummy stays in hitstun through all three blows")


func test_arcane_barrage_fires_three_bolts() -> void:
	var sim := _preset_sim(WIZARD, 200)
	var dummy := sim.fighters[1]
	sim.fighters[0].stats.supers = [ARCANE_BARRAGE]
	sim.fighters[0].super_milli = sim.super_max_milli()
	var events := _run(sim, 120, {0: [_input("s1"), null]})
	var second := ARCANE_BARRAGE.next_action
	var third := second.next_action
	_check(events.filter(func(e): return e.type == "hit").size() == 3, "three bolts hit")
	_check(dummy.health() + _dot(events) == dummy.stats.max_health - _dmg(ARCANE_BARRAGE) - _dmg(second) - _dmg(third),
		"all damage")


func test_singularity_pulls_in_then_bursts() -> void:
	var sim := _preset_sim(WIZARD, 150)
	var player := sim.fighters[0]
	var dummy := sim.fighters[1]
	player.super_milli = sim.super_max_milli()
	var x := dummy.pos.x
	var events := _run(sim, SINGULARITY.startup + SINGULARITY.active, {0: [_input("ult"), null]})
	_check(dummy.pos.x < x, "pulled in during the AF")
	var closest := dummy.pos.x
	while player.action == SINGULARITY:
		events.append_array(_run(sim, 1))
		closest = mini(closest, dummy.pos.x)
	events.append_array(_run(sim, 60))
	var pulls := (SINGULARITY.active + SINGULARITY.rehit_interval - 1) / SINGULARITY.rehit_interval
	var hits := events.filter(func(e): return e.type == "hit").size()
	_check(hits == pulls + 1, "%d pulls, then the burst (got %d hits)" % [pulls, hits])
	var burst := SINGULARITY.next_action
	_check(dummy.health() == dummy.stats.max_health - _dmg(SINGULARITY) * pulls - _dmg(burst), "all damage")
	_check(dummy.pos.x - closest >= burst.push_distance * CombatSim.UNITS_PER_PX / 2, "the burst throws it out")


func test_titans_wrath_buffs_the_user_hit_or_miss() -> void:
	var sim := _preset_sim(BARBARIAN, 600)
	var player := sim.fighters[0]
	player.stats.ultimate_2 = TITANS_WRATH
	player.weapon_set = 1
	player.super_milli = sim.super_max_milli()
	_run(sim, TITANS_WRATH.startup + 1, {0: [_input("ult"), null]})
	_check(player.action == TITANS_WRATH, "set 2's Ultimate")
	_check(player.buff == TITANS_WRATH.self_buff, "buffed on the first AF frame, even on a whiff")
	_check(sim.flinch_threshold(player) == ActionData.Poise.HEAVY, "lights and mediums no longer flinch")


# --- Levels, stats and armor types ---

const RULES := preload("res://scripts/sim/stat_rules.gd")
const ARCANE_ROBE: ArmorData = preload("res://data/armor/arcane/arcane_robe.tres")
const FUR_MANTLE: ArmorData = preload("res://data/armor/warlord/fur_mantle.tres")
const DUELIST_DOUBLET: ArmorData = preload("res://data/armor/duelist/doublet.tres")
const SHADOWWEAVE_COAT: ArmorData = preload("res://data/armor/shadowweave/chest.tres")
const PILGRIM_WRAPS: ArmorData = preload("res://data/armor/pilgrim/chest.tres")


func _rules() -> StatRules:
	return CONFIG.stat_rules if CONFIG.stat_rules else StatRules.new()


## A sim with a player of the given level and stats (Fists) and a dummy
## `gap` px away, both from _class_sim.
func _stat_sim(stats: Dictionary, gap := 20) -> CombatSim:
	return _class_sim(null, null, gap, [], stats)


func test_diminishing_returns() -> void:
	var r := _rules()
	for pair in [[0, 0], [10, 12000], [20, 24000], [50, 54000], [60, 64000], [80, 79000], [100, 89000]]:
		_check(r.effective_milli(pair[0]) == pair[1], "%d points count as %d (got %d)" % [pair[0], pair[1] / 1000,
			r.effective_milli(pair[0])])


func test_levels_raise_resources() -> void:
	var sim := _stat_sim({"level": 30})
	var f := sim.fighters[0]
	var r := _rules()
	_check(f.max_health() == PLAYER.max_health + r.health_per_level * 29, "Health from levels")
	_check(f.max_mana() == PLAYER.max_mana + r.mana_per_level * 29
		and f.max_stamina() == PLAYER.max_stamina + r.stamina_per_level * 29, "Mana and Stamina from levels")
	_check(f.health() == f.max_health() and f.mana() == f.max_mana(), "starts full")
	_check(_rules().carry_capacity(f.stats) == 20 + 29, "+1 carry capacity a level")


func test_levels_stop_at_max_level() -> void:
	var r := _rules()
	_check(r.max_level == 30, "max level is 30")
	var capped := _stat_sim({"level": 60}).fighters[0]
	var top := _stat_sim({"level": r.max_level}).fighters[0]
	_check(capped.max_health() == top.max_health() and capped.max_mana() == top.max_mana()
		and capped.max_stamina() == top.max_stamina()
		and r.carry_capacity(capped.stats) == r.carry_capacity(top.stats),
		"levels past the max count as the max")


func test_intelligence_and_endurance_raise_resources() -> void:
	var f := _stat_sim({"intelligence": 50, "endurance": 50}).fighters[0]
	# 50 points count as 54 (diminishing returns).
	var r := _rules()
	_check(f.max_mana() == PLAYER.max_mana + 54 * r.mana_per_point
		and f.max_stamina() == PLAYER.max_stamina + 54 * r.stamina_per_point,
		"Mana per Intelligence, Stamina per Endurance (after diminishing returns)")
	_check(r.mana_regen_milli_per_second(f.stats) == PLAYER.mana_regen_per_second * 1000
		+ 54 * r.mana_regen_milli_per_point, "Mana per second per Intelligence")
	_check(r.stamina_regen_milli_per_second(f.stats) == PLAYER.stamina_regen_per_second * 1000
		+ 54 * r.stamina_regen_milli_per_point, "Stamina per second per Endurance")


func test_strength_bonus_is_melee_only() -> void:
	# Strength's flat bonus only adds to the base damage of Melee weapons: the
	# Staff (Magic) gets none, on its melee swing or its bolt.
	var light := STAFF.light_attack
	var sim := _class_sim(STAFF, null, 20, [], {"strength": 50})
	_run(sim, light.startup + 1, {0: [_input("light"), null]})
	_check(_damage_taken_milli(sim) == _dmg(light) * 1000, "the staff swing: no Strength bonus (not a Melee weapon)")
	var bolt := _class_sim(STAFF, null, 100, [FIREBALL], {"strength": 50})
	_run(bolt, 60, {0: [_input("x"), null]})
	_check(_damage_taken_milli(bolt) == _dmg(FIREBALL) * 1000, "the Fireball: no Strength bonus")
	var hammer := WAR_HAMMER.light_attack
	var melee := _class_sim(WAR_HAMMER, null, 20, [], {"strength": 50})
	var f := melee.fighters[0]
	_run(melee, hammer.startup + 1, {0: [_input("light"), null]})
	var base: int = WAR_HAMMER.attack_damage(hammer) * 1000 + 54 * _rules().melee_bonus_milli_per_point * hammer.damage_percent / 100
	_check(_damage_taken_milli(melee) == base * (10000 + melee.power(f)) / 10000,
		"the hammer swing: Strength's flat bonus, at the light's percent")


func test_precision_cuts_stamina_and_extends_dodge_iframes() -> void:
	var sim := _stat_sim({"precision": 50}, 300)
	var f := sim.fighters[0]
	var light := FISTS.light_attack
	# 54 effective points: -0.8% Stamina cost each (-43.2%).
	_check(sim.stamina_cost_milli(f, light) == light.stamina_cost * 1000 * 568 / 1000, "-43.2%% Stamina cost")
	var capped := _stat_sim({"precision": 80}).fighters[0]
	_check(_rules().stamina_cost_cut(capped.stats) == 500, "capped at -50%%")
	var dodge := PLAYER.dodge
	_check(_rules().dodge_extra_iframes(f.stats) == 6 and _rules().dodge_extra_iframes(PLAYER) == 0,
		"+1 i-frame per 6 points, up to 6")
	_check(_rules().dodge_extra_iframes(_stat_sim({"precision": 15}).fighters[0].stats) == 3,
		"15 Precision (worth 18): +3 i-frames")
	_run(sim, 1, {0: [_input("dodge"), null]})
	_run(sim, dodge.active + 4)
	_check(f.action == dodge and f.phase() == FighterState.Phase.RECOVERY and f.is_invulnerable(),
		"still invulnerable in the first RF frames")
	_run(sim, 3)
	_check(not f.is_invulnerable(), "but not after the extra frames")
	_check(f.action == dodge or f.action == null, "the dodge keeps its length")


func test_spirit_raises_the_super_gauge() -> void:
	var sim := _stat_sim({"spirit": 20})
	var f := sim.fighters[0]
	# 20 points count as 24: +96 gauge points.
	_check(sim.super_max_milli(f) == 396 * 1000, "20 Spirit holds about 4 bars")
	_check(sim.super_max_milli(sim.fighters[1]) == 300 * 1000, "no Spirit: 3 bars")
	var light := FISTS.light_attack
	_run(sim, light.startup + 1, {0: [_input("light"), null]})
	var base := _gauge_for(_dmg(light), CONFIG.super_gain_milli_per_damage)
	_check(f.super_milli == base * 172 / 100, "+72%% gauge gain (%d)" % f.super_milli)


func test_dexterity_speeds_up_moves_and_movement() -> void:
	var slow := _stat_sim({}, 300)
	var fast := _stat_sim({"dexterity": 50}, 300)
	_check(fast.move_speed_of(fast.fighters[0]) == PLAYER.move_speed * 1216 / 1000, "+21.6%% movement")
	var heavy := FISTS.heavy_attack
	_run(slow, heavy.total_frames() - 2, {0: [_input("heavy"), null]})
	_run(fast, heavy.total_frames() - 2, {0: [_input("heavy"), null]})
	_check(slow.fighters[0].action == heavy and fast.fighters[0].action == null, "the heavy ends sooner")


## Armor has no stat requirements (2026-10-24): any piece gives its
## defenses at 0 in every stat.
func test_armor_works_without_requirements() -> void:
	var s: FighterStats = PLAYER.duplicate()
	s.chest = FUR_MANTLE
	_check(s.total_defense() == FUR_MANTLE.defense, "the Fur Mantle gives its defense at Str 0")
	s.chest = ARCANE_ROBE
	_check(s.max_barrier() == ARCANE_ROBE.barrier and s.total_defense() == 0, "the Arcane Robe its Barrier at Int 0")


## The dummy wearing the Arcane Robe (with the Intelligence for it), hit by
## the player's Fists.
func _barrier_sim() -> CombatSim:
	var sim := _stat_sim({}, 20)
	var dummy := sim.fighters[1]
	dummy.stats.chest = ARCANE_ROBE
	dummy.stats.intelligence = ARCANE_ROBE.requirement
	dummy.barrier_milli = dummy.max_barrier() * 1000
	return sim


func test_barrier_soaks_pokes_and_breaks() -> void:
	var sim := _barrier_sim()
	var dummy := sim.fighters[1]
	var light := FISTS.light_attack
	_run(sim, light.startup + 1, {0: [_input("light"), null]})
	_check(dummy.health() == dummy.max_health(), "a poke only hits the Barrier")
	var dealt := sim.damage_after_defense_milli(_dmg(light), dummy)
	_check(dummy.barrier_milli == dummy.max_barrier() * 1000 - dealt and dummy.max_barrier() >= ARCANE_ROBE.barrier,
		"the Barrier took it")
	_check(dummy.barrier_delay_ticks > 0, "and its refill is delayed")
	var big := _barrier_sim()
	var d2 := big.fighters[1]
	d2.barrier_milli = 3000
	d2.barrier_delay_ticks = 100
	_run(big, light.startup + 1, {0: [_input("light"), null]})
	var dealt2 := big.damage_after_defense_milli(_dmg(light), d2)
	_check(d2.barrier_milli == 0 and d2.health_milli == d2.max_health() * 1000 - (dealt2 - 3000),
		"a bigger hit breaks it and the rest goes into Health")


func test_barrier_refills_after_a_delay() -> void:
	var sim := _barrier_sim()
	var dummy := sim.fighters[1]
	dummy.barrier_milli = 0
	dummy.barrier_delay_ticks = _rules().barrier_delay_ticks
	_run(sim, _rules().barrier_delay_ticks)
	_check(dummy.barrier_milli == 0, "nothing during the delay")
	_run(sim, _rules().barrier_refill_ticks)
	_check(dummy.barrier() == dummy.max_barrier(), "full again after the refill time")


func test_hybrid_armor_needs_both_stats() -> void:
	var s: FighterStats = PLAYER.duplicate()
	s.chest = SHADOWWEAVE_COAT
	# The requirement is still data, but not checked (2026-10-24).
	_check(SHADOWWEAVE_COAT.requirement_text() == "Int %d / Prec %d" % [SHADOWWEAVE_COAT.requirement,
		SHADOWWEAVE_COAT.requirement], "Shadowweave lists Int and Prec")
	_check(s.max_barrier() == SHADOWWEAVE_COAT.barrier and s.glancing_percent() == SHADOWWEAVE_COAT.glancing_percent,
		"it gives both defenses at 0 in every stat")


## The dummy wearing `chest` (with every stat at its requirement), no Health
## regeneration, hit by the player's Fists.
func _armored_sim(chest: ArmorData) -> CombatSim:
	var sim := _stat_sim({"health_regen_per_second": 0}, 20)
	var dummy := sim.fighters[1]
	dummy.stats.chest = chest
	dummy.stats.health_regen_per_second = 0
	for stat in chest.required_stats():
		dummy.stats.set(stat, chest.requirement)
	dummy.health_milli = dummy.max_health() * 1000
	dummy.barrier_milli = dummy.max_barrier() * 1000
	return sim


func test_glancing_blows_stagger_part_of_a_hit() -> void:
	var sim := _armored_sim(DUELIST_DOUBLET)
	var dummy := sim.fighters[1]
	var light := FISTS.light_attack
	_run(sim, light.startup + 1, {0: [_input("light"), null]})
	var dealt := sim.damage_after_defense_milli(_dmg(light), dummy)
	var staggered := dealt * DUELIST_DOUBLET.glancing_percent / 100
	_check(dummy.stagger_milli == staggered,
		"%d%% of the hit is Staggered damage (%d)" % [DUELIST_DOUBLET.glancing_percent, dummy.stagger_milli])
	_check(dummy.health_milli == dummy.max_health() * 1000 - (dealt - staggered), "Health takes the rest now")
	# Like damage over time, it waits out hit freeze.
	_run(sim, _rules().stagger_interval_ticks + 30)
	_check(dummy.stagger_milli < staggered and dummy.health_milli < dummy.max_health() * 1000 - (dealt - staggered),
		"a second later, some of it is taken")
	_run(sim, 60 * 30)
	_check(dummy.stagger_milli == 0 and dummy.health_milli == dummy.max_health() * 1000 - dealt,
		"until all of the hit has been taken")


## The dummy in a Duelist Doublet with `stagger_milli` Staggered damage, the
## next tick a full interval away.
func _staggered_sim(stagger_milli: int) -> CombatSim:
	var sim := _armored_sim(DUELIST_DOUBLET)
	sim.fighters[1].stagger_milli = stagger_milli
	sim.fighters[1].stagger_ticks = _rules().stagger_interval_ticks
	return sim


func test_staggered_damage_ticks_ten_percent() -> void:
	var sim := _staggered_sim(400000)
	var dummy := sim.fighters[1]
	var full := dummy.max_health() * 1000
	_run(sim, _rules().stagger_interval_ticks - 1)
	_check(dummy.stagger_milli == 400000 and dummy.health_milli == full, "nothing before a second")
	var events := _run(sim, 1)
	_check(dummy.stagger_milli == 360000 and dummy.health_milli == full - 40000,
		"400 Staggered: 40 taken, 360 left")
	var seen := false
	for e in events:
		if e.type == "stagger" and e.target == 1 and e.damage == 40:
			seen = true
	_check(seen, "with a stagger event of 40")
	_run(sim, _rules().stagger_interval_ticks)
	_check(dummy.stagger_milli == 324000 and dummy.health_milli == full - 76000, "then 36 more")


func test_staggered_ticks_deal_at_least_ten() -> void:
	var sim := _staggered_sim(25000)
	var dummy := sim.fighters[1]
	var full := dummy.max_health() * 1000
	_run(sim, _rules().stagger_interval_ticks)
	_check(dummy.stagger_milli == 15000 and dummy.health_milli == full - 10000, "25 Staggered: a tick of 10, not 2.5")
	_run(sim, _rules().stagger_interval_ticks * 2)
	_check(dummy.stagger_milli == 0 and dummy.health_milli == full - 25000, "the last tick takes only what's left")


func test_staggered_ticks_hit_the_barrier_first() -> void:
	var sim := _armored_sim(SHADOWWEAVE_COAT)
	var dummy := sim.fighters[1]
	var full := dummy.max_health() * 1000
	var barrier := dummy.barrier_milli
	_check(barrier > 40000, "the coat gives a Barrier over 40")
	dummy.stagger_milli = 400000
	dummy.stagger_ticks = _rules().stagger_interval_ticks
	_run(sim, _rules().stagger_interval_ticks)
	# The refill isn't delayed, so it already starts on the tick itself.
	var after := dummy.barrier_milli
	_check(after >= barrier - 40000 and after < barrier - 30000 and dummy.health_milli == full,
		"the 40 tick comes off the Barrier, Health untouched")
	_check(dummy.barrier_delay_ticks == 0, "without delaying its refill")
	_run(sim, 5)
	_check(dummy.barrier_milli > after, "which goes on at once")
	dummy.barrier_milli = 15000
	dummy.barrier_delay_ticks = 1000
	_run(sim, _rules().stagger_interval_ticks)
	var rest := (36000 - 15000) * _rules().barrier_overflow_percent / 100
	_check(dummy.barrier_milli == 0 and dummy.health_milli == full - rest,
		"a tick bigger than the Barrier breaks it, the rest goes into Health")


func test_dealing_damage_reduces_staggered_damage() -> void:
	var sim := _stat_sim({"health_regen_per_second": 0}, 20)
	var f := sim.fighters[0]
	f.stagger_milli = 400000
	f.stagger_ticks = 1000
	var light := FISTS.light_attack
	_run(sim, light.startup + 1, {0: [_input("light"), null]})
	var dealt := sim.damage_after_defense_milli(_dmg(light), sim.fighters[1])
	_check(dealt > 0 and f.stagger_milli == 400000 - dealt * _rules().stagger_recovery_percent / 100,
		"the hit takes %d off the Staggered damage" % dealt)
	_check(f.health_milli == f.max_health() * 1000, "Health is untouched")


func test_glancing_blows_skip_what_the_barrier_soaks() -> void:
	var sim := _armored_sim(SHADOWWEAVE_COAT)
	var dummy := sim.fighters[1]
	var light := FISTS.light_attack
	_run(sim, light.startup + 1, {0: [_input("light"), null]})
	_check(dummy.barrier_milli < dummy.max_barrier() * 1000 and dummy.stagger_milli == 0,
		"a hit the Barrier soaks staggers nothing")
	dummy.barrier_milli = 0
	dummy.barrier_delay_ticks = 1000
	var before := dummy.health_milli
	_run(sim, FISTS.light_attack.total_frames() + 5)
	_run(sim, light.startup + 1, {sim.tick: [_input("light"), null]})
	var lost := before - dummy.health_milli
	var total := lost + dummy.stagger_milli
	_check(lost > 0 and dummy.stagger_milli == total * SHADOWWEAVE_COAT.glancing_percent / 100,
		"with the Barrier down, Health damage does (%d of %d)" % [dummy.stagger_milli, total])


func test_armor_health_and_regeneration() -> void:
	var sim := _armored_sim(PILGRIM_WRAPS)
	var dummy := sim.fighters[1]
	var base := _rules().max_health(DUMMY)
	# At its requirement, the piece's values have grown a little (ArmorData.scaling).
	var health := PILGRIM_WRAPS.scaled(PILGRIM_WRAPS.health, dummy.stats)
	var regen := PILGRIM_WRAPS.scaled(PILGRIM_WRAPS.health_regen_milli, dummy.stats)
	_check(dummy.max_health() == base + health and health >= PILGRIM_WRAPS.health, "+%d max Health" % health)
	_check(dummy.stats.health_regen_milli() == regen, "and its regeneration")
	dummy.health_milli = dummy.max_health() * 1000 - 20000
	_run(sim, CombatSim.TICKS_PER_SECOND)
	var healed := regen / CombatSim.TICKS_PER_SECOND * CombatSim.TICKS_PER_SECOND
	_check(dummy.health_milli == dummy.max_health() * 1000 - 20000 + healed, "Health comes back every tick")
	dummy.stats.chest = null
	_check(dummy.stats.health_regen_milli() == 0, "nothing without it")

func test_presets_are_level_30_builds() -> void:
	var r := _rules()
	for p in CATALOG.presets:
		_check(p.level == 30, "%s is level 30" % p.display_name)
		_check(p.stat_points_spent() == r.stat_points_per_level * 30, "%s spent its %d stat points"
			% [p.display_name, r.stat_points_per_level * 30])
		# A Special every 3 levels, a Super every 5, an Ultimate every 10.
		_check(p.learned_specials.size() == 10 and p.learned_supers.size() == 6 and p.learned_ultimates.size() == 3,
			"%s learned 10 Specials, 6 Supers and 3 Ultimates" % p.display_name)
		var learned := p.learned_specials + p.learned_supers + p.learned_ultimates
		for set in 2:
			for a in p.specials_of(set) + p.supers_of(set) + [p.ultimate_of(set)]:
				_check(learned.has(a), "%s equips only learned Skills (%s)" % [p.display_name, a.display_name])
		for a in learned:
			_check(a.requirements_met(p) and not a.requirements().is_empty(),
				"%s meets %s's requirements (%s)" % [p.display_name, a.display_name, a.requirements_text()])
		_check(p.armor().size() == 4, "%s wears a full armor set" % p.display_name)
		for piece in p.armor():
			_check(p.meets_requirement(piece), "%s meets %s's requirement" % [p.display_name, piece.display_name])
		_check(p.equip_weight() <= r.carry_capacity(p), "%s carries its gear (%d / %d)"
			% [p.display_name, p.equip_weight(), r.carry_capacity(p)])
	_check(BARBARIAN.total_defense() > 0 and BARBARIAN.max_barrier() == 0, "the Barbarian wears Plate")
	_check(WIZARD.max_barrier() > 0 and WIZARD.total_defense() == 0, "the Wizard wears Arcane armor")


## Every Skill a preset learned starts with the preset's weapons and, if it
## deals damage, hits a dummy in front.
func test_presets_learned_skills_work() -> void:
	for p in CATALOG.presets:
		for a in p.learned_specials + p.learned_supers + p.learned_ultimates:
			var hit := false
			var started := false
			for gap in [10, 60, 120]:
				for set in 2:
					var sim := _preset_sim(p, 0)
					var f := sim.fighters[0]
					var dummy := sim.fighters[1]
					dummy.pos = Vector2i(f.stats.body_radius + dummy.stats.body_radius + gap, 0) * CombatSim.UNITS_PER_PX
					f.weapon_set = set
					f.super_milli = sim.super_max_milli(f)
					var only: Array[ActionData] = [a]
					var none: Array[ActionData] = []
					f.stats.specials = only if a.is_special else none
					f.stats.specials_2 = none
					var button := "x"
					if a.super_cost == 1:
						f.stats.supers = only
						f.stats.supers_2 = none
						button = "s1"
					elif a.super_cost == 2:
						f.stats.ultimate = a
						f.stats.ultimate_2 = null
						button = "ult"
					if not sim.has_class_for(f, a):
						continue
					_run(sim, 1, {0: [_input(button), null]})
					started = started or f.action == a
					_run(sim, 150)
					hit = hit or dummy.health() < dummy.max_health()
			_check(started, "%s: %s starts" % [p.display_name, a.display_name])
			if _dmg(a) > 0:
				_check(hit, "%s: %s hits" % [p.display_name, a.display_name])


# --- Dash attacks ---

## Player dodges east at tick 0 toward a dummy that ends inside the Fists
## medium's reach once the dodge is over.
func _dash_sim() -> CombatSim:
	return _make_sim(PLAYER.dodge.move_distance + PLAYER.body_radius + DUMMY.body_radius + 40)


## First tick of the dash attack window of a dodge started on tick 0.
func _dash_window_start() -> int:
	return PLAYER.dodge.total_frames() - CONFIG.dash_attack_window_frames


func test_dash_attack_skips_the_medium_startup() -> void:
	var sim := _dash_sim()
	var player := sim.fighters[0]
	var press := _dash_window_start()
	var events := _run(sim, press, {0: [_input("dodge", 0), null]})
	_check(player.action == PLAYER.dodge, "still dodging before the window")
	events = _run(sim, 1, {sim.tick: [_input("medium"), null]})
	_check(_has_event(events, "dash_attack"), "the medium canceled the dodge")
	_check(_has_event(events, "hit"), "it hit on the tick it was pressed: no SF")
	_check(player.action == FISTS.medium_attack, "in the medium")


func test_dash_attack_only_in_the_dodge_end() -> void:
	var sim := _dash_sim()
	var player := sim.fighters[0]
	var early := _dash_window_start() - CONFIG.input_buffer_frames_early - 1
	var events := _run(sim, PLAYER.dodge.total_frames(), {
		0: [_input("dodge", 0), null],
		early: [_input("medium"), null],
	})
	_check(not _has_event(events, "dash_attack"), "a medium pressed too early doesn't come out")
	_check(player.status == FighterState.Status.FREE, "the dodge played out")
	# The Unique in the window is a dash attack too (the Normal is the medium).
	sim = _dash_sim()
	player = sim.fighters[0]
	_run(sim, _dash_window_start() + 1, {
		0: [_input("dodge", 0), null],
		_dash_window_start(): [_input("heavy"), null],
	})
	_check(player.action == sim.weapon_of(player).unique_action(), "the Unique cancels the dash's recovery")


func test_dash_attack_is_buffered_into_the_window() -> void:
	var sim := _dash_sim()
	var events := _run(sim, _dash_window_start() + 1, {
		0: [_input("dodge", 0), null],
		_dash_window_start() - CONFIG.input_buffer_frames_early: [_input("medium"), null],
	})
	_check(_has_event(events, "dash_attack"), "a medium pressed a little early comes out when the window opens")


func test_dash_attack_skips_the_medium_step() -> void:
	var sim := _make_sim(400)
	var player := sim.fighters[0]
	var medium := FISTS.medium_attack
	_check(medium.move_distance > 0 and medium.move_start + medium.move_frames <= medium.startup,
		"the hook steps during its SF")
	_run(sim, PLAYER.dodge.total_frames() + medium.total_frames(), {
		0: [_input("dodge", 0), null],
		_dash_window_start(): [_input("medium"), null],
	})
	_check(player.pos.x == PLAYER.dodge.move_distance * CombatSim.UNITS_PER_PX,
		"only the dodge moved: the hook's step is skipped with its SF")


func test_dash_attack_starts_a_gatling() -> void:
	var sim := _dash_sim()
	var player := sim.fighters[0]
	_run(sim, _dash_window_start() + 1, {
		0: [_input("dodge", 0), null],
		_dash_window_start(): [_input("medium"), null],
	})
	_check(player.chain_start == FISTS.medium_attack and player.chain_length == 1, "the dash attack starts a chain")
	_run(sim, FISTS.medium_attack.hitstop, {sim.tick: [_input("medium"), null]})
	_check(player.action == FISTS.heavy_attack, "medium again gatlings into the heavy")
	_check(player.chain_length == 2, "it's a gatling")


func test_ai_dashes_in_with_a_dash_attack() -> void:
	# Past half a dash-in's reach (dodge + the medium and its step).
	var sim := _make_ai_sim(160, func(p: AiProfile):
		p.dash_in_percent = 100
		p.combo_percent = 0
		p.super_combo_percent = 0
		p.ultimate_percent = 0
		p.super_ranged_percent = 0)
	var events := _run(sim, 120)
	var dashed := events.any(func(e): return e.type == "dash_attack" and e.attacker == 1)
	_check(dashed, "the AI dodged in and dash attacked")


func test_ai_dash_attacks_out_of_a_sidestep() -> void:
	var sim := _make_ai_sim(20, func(p: AiProfile):
		p.dodge_percent = 100
		p.dash_attack_percent = 100
		p.reaction_frames = 2, true)
	var heavy := FISTS.heavy_attack
	var events := _run(sim, heavy.total_frames() + PLAYER.dodge.total_frames(), {0: [_input("heavy"), null]})
	var dashed := events.any(func(e): return e.type == "dash_attack" and e.attacker == 1)
	_check(dashed, "the AI sidestepped the heavy and dash attacked")


# --- Neutral body Skills ---

const WINDED: BuffData = preload("res://data/statuses/winded.tres")
const DAZED: BuffData = preload("res://data/statuses/dazed.tres")
const TIGER_KNUCKLE: ActionData = preload("res://data/specials/tiger_knuckle.tres")
const HEADBUTT: ActionData = preload("res://data/specials/headbutt.tres")
const BATTLE_CRY: ActionData = preload("res://data/specials/battle_cry.tres")
const SECOND_WIND: ActionData = preload("res://data/specials/second_wind.tres")
const SOMERSAULT_KICK: ActionData = preload("res://data/specials/somersault_kick.tres")
const IRON_BODY: ActionData = preload("res://data/supers/iron_body.tres")
const GIANT_SWING: ActionData = preload("res://data/supers/giant_swing.tres")
const INNER_AWAKENING: ActionData = preload("res://data/supers/inner_awakening.tres")


## The catalog's Skills that require nothing (the Neutral body Skills).
func _body_skills(list: Array) -> Array[ActionData]:
	var out: Array[ActionData] = []
	for a in list:
		if a and not a.has_requirements():
			out.append(a)
	return out


func test_body_skills_need_no_weapon_or_stats() -> void:
	var specials := _body_skills(CATALOG.specials)
	var supers := _body_skills(CATALOG.supers)
	var ultimates := _body_skills(CATALOG.ultimates)
	_check(specials.size() == 12 and supers.size() == 9 and ultimates.size() == 6,
		"12 Specials, 9 Supers, 6 Ultimates (got %d, %d, %d)" % [specials.size(), supers.size(), ultimates.size()])
	for w in [null, SPEAR, BOW]:
		var name: String = "Fists" if w == null else w.display_name
		for a in specials:
			_check(a.required_class == ActionData.WeaponClass.NONE and a.own_scaling != null,
				"%s is Neutral with its own scaling" % a.display_name)
			_check(_starts(_class_sim(w, null, 300, [a]), "x", a), "%s with %s" % [a.display_name, name])
		for a in supers:
			var sim := _class_sim(w, null, 300)
			sim.fighters[0].stats.supers = [a]
			sim.fighters[0].super_milli = 3 * BAR
			_check(_starts(sim, "s1", a), "%s with %s" % [a.display_name, name])
		for a in ultimates:
			var sim := _class_sim(w, null, 300)
			sim.fighters[0].stats.ultimate = a
			sim.fighters[0].super_milli = 3 * BAR
			_check(_starts(sim, "ult", a), "%s with %s" % [a.display_name, name])


func test_body_skills_wind_and_daze() -> void:
	for pair in [[TIGER_KNUCKLE, WINDED], [HEADBUTT, DAZED]]:
		var a: ActionData = pair[0]
		var sim := _class_sim(null, null, 10, [a])
		_run(sim, a.startup + a.active + 1, {0: [_input("x"), null]})
		_check(sim.fighters[1].status_effect == pair[1], "%s puts %s on the target" % [a.display_name, pair[1].id])
	# Winded slows walking; Dazed slows walking and actions.
	_check(WINDED.move_speed_percent < 100 and DAZED.move_speed_percent < 100
		and DAZED.action_speed_percent < 100, "Winded and Dazed slow the target")


func test_battle_cry_and_iron_body_buff_the_user() -> void:
	var sim := _class_sim(null, null, 300, [BATTLE_CRY])
	_run(sim, BATTLE_CRY.total_frames(), {0: [_input("x"), null]})
	_check(sim.fighters[0].buff == BATTLE_CRY.self_buff, "Battle Cry buffs the user")
	sim = _class_sim(SPEAR, null, 300)
	sim.fighters[0].stats.supers = [IRON_BODY]
	sim.fighters[0].super_milli = BAR
	_run(sim, IRON_BODY.total_frames(), {0: [_input("s1"), null]})
	_check(sim.fighters[0].buff == IRON_BODY.self_buff, "Iron Body buffs the user")


func test_second_wind_heals() -> void:
	var sim := _class_sim(null, null, 300, [SECOND_WIND])
	var player := sim.fighters[0]
	player.health_milli = 30 * 1000
	_run(sim, SECOND_WIND.total_frames(), {0: [_input("x"), null]})
	_check(player.health() == 30 + SECOND_WIND.heal, "Second Wind heals %d (got %d)" % [SECOND_WIND.heal,
		player.health() - 30])


func test_somersault_kick_is_invulnerable_as_it_starts() -> void:
	var sim := _class_sim(null, null, 300, [SOMERSAULT_KICK])
	var player := sim.fighters[0]
	var last := -1
	var first := -1
	_run(sim, 1, {0: [_input("x"), null]})
	while player.action == SOMERSAULT_KICK and player.status == FighterState.Status.ACTION:
		if player.is_invulnerable():
			last = player.action_tick
			if first < 0:
				first = player.action_tick
		_run(sim, 1)
	_check(first in [0, 1] and last == SOMERSAULT_KICK.invulnerable_frames - 1,
		"invulnerable from frame 0 to %d (got %d to %d)" % [SOMERSAULT_KICK.invulnerable_frames - 1, first, last])


func test_giant_swing_grabs_then_swings() -> void:
	var sim := _class_sim(null, null, 30)
	var player := sim.fighters[0]
	player.stats.supers = [GIANT_SWING]
	player.super_milli = BAR
	var seen := {}
	_run(sim, 1, {0: [_input("s1"), null]})
	for _i in 120:
		_run(sim, 1)
		if player.status == FighterState.Status.ACTION:
			seen[player.action] = true
	_check(GIANT_SWING.next_action in seen, "the grab chains into the swing")
	_check(sim.fighters[1].status_effect == DAZED, "the swing leaves the target dazed")


func test_inner_awakening_buffs_only_on_contact() -> void:
	for gap in [10, 300]:
		var sim := _class_sim(null, null, gap)
		var player := sim.fighters[0]
		player.stats.ultimate = INNER_AWAKENING
		player.super_milli = 3 * BAR
		_run(sim, INNER_AWAKENING.total_frames(), {0: [_input("ult"), null]})
		_check((player.buff == INNER_AWAKENING.contact_buff) == (gap == 10),
			"gap %d: awakened %s" % [gap, gap == 10])


## The kit has 2 Specials and a Super: the fixture's third Special ("y") and
## second Super ("s2") go into the first slot for the test, and the button
## that casts them is returned. Other buttons come back as they are.
func _promote(sim: CombatSim, button: String) -> String:
	if button != "y" and button != "s2":
		return button
	var f := sim.fighters[0]
	var stats := f.stats
	if not stats.has_meta("promoted"):
		var specials: Array[ActionData] = stats.specials if f.weapon_set == 0 else FighterStats._with_fallback(stats.specials_2, stats.specials)
		var supers: Array[ActionData] = stats.supers if f.weapon_set == 0 else FighterStats._with_fallback(stats.supers_2, stats.supers)
		var picked: Array[ActionData] = []
		picked.append(specials[2] if button == "y" else supers[1])
		if button == "y":
			if f.weapon_set == 0:
				stats.specials = picked
			else:
				stats.specials_2 = picked
		elif f.weapon_set == 0:
			stats.supers = picked
		else:
			stats.supers_2 = picked
		stats.set_meta("promoted", button)
	return "x" if button == "y" else "s1"


## The Barrage as the fighter's only Super (the kit has one), with a bar.
func _give_barrage(f: FighterState) -> void:
	var supers: Array[ActionData] = [BARRAGE]
	f.stats.supers = supers
	f.super_milli = BAR
