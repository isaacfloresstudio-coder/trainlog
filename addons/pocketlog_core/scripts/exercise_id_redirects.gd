class_name PocketExerciseIdRedirects
extends RefCounted

## Exercise IDs that were duplicates of another catalog record
## (docs/EXERCISE_CATALOG_AUDIT.md). The duplicate is dropped from the live
## catalog; anything that still names it -- saved sets, routines, recents,
## tree links, old exports -- resolves to the surviving ID instead.
##
## Rules: IDs are never renamed (display names are). Only add an entry when
## two records are the SAME movement; a merely similar one gets an alias.
const REDIRECTS := {
	"barbell.other_squat.overhead": "barbell.snatch.overhead_squat",
	"barbell.standing_press.push_jerk": "barbell.jerk.power_jerk",
	"barbell.standing_press.split_jerk": "barbell.jerk.split_jerk",
	"rings.back_lever.advanced_tuck": "advanced_tuck_back_lever",
	"rings.back_lever.full": "full_back_lever",
	"rings.back_lever.straddle": "straddle_back_lever",
	"rings.back_lever.tuck": "tuck_back_lever",
	"rings.compression_support.l_sit": "ring_l_sit",
	"rings.compression_support.tuck_sit": "tucked_support_l_sit",
	"rings.foundational_hang.active_hang": "active_ring_hang",
	"rings.foundational_hang.german_hang": "german_hang",
	"rings.foundational_hang.inverted_hang": "inverted_hang",
	"rings.foundational_support.assisted_support": "assisted_ring_support",
	"rings.foundational_support.basic_ring_support": "basic_ring_support",
	"rings.foundational_support.rto_support": "rto_support",
	"rings.front_lever.advanced_tuck": "advanced_tuck_front_lever",
	"rings.front_lever.full": "full_front_lever",
	"rings.front_lever.open_tuck": "open_tuck_front_lever",
	"rings.front_lever.straddle": "straddle_front_lever",
	"rings.front_lever.tuck": "tuck_front_lever",
	"rings.front_lever_raise.advanced_tuck": "advanced_tuck_front_lever_raise",
	"rings.front_lever_raise.full": "full_front_lever_raise",
	"rings.front_lever_raise.straddle": "straddle_front_lever_raise",
	"rings.front_lever_raise.tuck": "tuck_front_lever_raise",
	"rings.handstand.ring_handstand": "independent_ring_handstand",
	"rings.inverted_deadlift.advanced_tuck": "rings.front_lever_pull_to_inverted_hang.advanced_tuck",
	"rings.inverted_deadlift.eccentric": "rings.front_lever_negative.full",
	"rings.inverted_deadlift.full": "rings.front_lever_pull_to_inverted_hang.full",
	"rings.inverted_deadlift.straddle": "rings.front_lever_pull_to_inverted_hang.straddle",
	"rings.inverted_deadlift.tuck": "rings.front_lever_pull_to_inverted_hang.tuck",
	"rings.iron_cross.full_90_degrees": "iron_cross",
	"rings.iron_cross.partial_45_degrees": "cross_arms_45",
	"rings.iron_cross.partial_60_degrees": "cross_arms_60",
	"rings.iron_cross.partial_75_degrees": "cross_arms_75",
	"rings.maltese_swallow.band_assisted": "maltese_band_assisted",
	"rings.maltese_swallow.feet_assisted": "maltese_feet_assisted",
	"rings.maltese_swallow.full": "full_maltese",
	"rings.maltese_swallow.reduced_lever": "maltese_reduced_lever",
	"rings.maltese_swallow.straddle": "straddle_maltese",
	"rings.planche.advanced_tuck": "advanced_tuck_planche",
	"rings.planche.full": "full_planche",
	"rings.planche.planche_lean": "planche_lean",
	"rings.planche.straddle": "straddle_planche",
	"rings.planche.tuck": "tuck_planche",
	"rings.ring_dip.bulgarian": "bulgarian_ring_dip",
	"rings.ring_dip.rto": "turned_out_ring_dip",
	"rings.ring_dip.standard": "ring_dip",
	"rings.ring_muscle_up.strict": "strict_ring_muscle_up",
	"rings.ring_muscle_up.transition_drill": "muscle_up_transition_drill",
	"rings.ring_pull_up.standard": "ring_pull_up",
	"rings.ring_push_up.standard": "ring_push_up",
	"rings.ring_row.standard": "ring_row",
	"rings.skin_the_cat.standard": "skin_the_cat",
	"rings.victorian.assisted": "victorian_assisted",
	"rings.victorian.full": "full_victorian",
	"rings.victorian.reduced_lever": "victorian_reduced_lever",
	"rings.victorian.straddle": "straddle_victorian",
}


static func canonical(exercise_id: String) -> String:
	var current := exercise_id
	# Follow chains defensively (A -> B -> C), never loop forever.
	for _step in range(4):
		if not REDIRECTS.has(current):
			return current
		current = str(REDIRECTS[current])
	return current


## Rewrites redirected IDs in a profile in place. Returns how many references
## changed; callers rebuild derived totals (exercise_mastery) afterwards.
static func migrate_progress(progress: Dictionary) -> int:
	var changed := 0
	for session_variant in progress.get("workout_sessions", []):
		if not session_variant is Dictionary:
			continue
		for set_variant in session_variant.get("sets", []):
			if set_variant is Dictionary:
				var old_id := str(set_variant.get("exercise_id", ""))
				var new_id := canonical(old_id)
				if new_id != old_id:
					set_variant["exercise_id"] = new_id
					changed += 1
	for routine_variant in progress.get("workout_routines", []):
		if not routine_variant is Dictionary:
			continue
		for snapshot_variant in routine_variant.get("exercises", []):
			if snapshot_variant is Dictionary:
				var old_routine_id := str(snapshot_variant.get("id", ""))
				var new_routine_id := canonical(old_routine_id)
				if new_routine_id != old_routine_id:
					snapshot_variant["id"] = new_routine_id
					changed += 1
	var recent: Array = progress.get("recent_exercise_ids", [])
	var migrated_recent: Array = []
	for recent_id in recent:
		var resolved := canonical(str(recent_id))
		if resolved != str(recent_id):
			changed += 1
		if not migrated_recent.has(resolved):
			migrated_recent.append(resolved)
	if not recent.is_empty():
		progress["recent_exercise_ids"] = migrated_recent
	return changed
