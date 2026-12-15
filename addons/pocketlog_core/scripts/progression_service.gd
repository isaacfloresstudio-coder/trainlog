class_name PocketProgressionService
extends RefCounted

const CHARACTER_STATS := ["strength", "power", "endurance", "tendon", "mobility", "balance", "control", "skill"]
const STUDY_STATS := ["reading", "problem_solving", "proof", "review", "research"]
const PROGRESSION_SCHEMA_VERSION := 1
const WORKOUT_HOBBIES := ["rings", "powerlifting", "running"]
const MUSIC_HOBBIES := ["guitar", "piano", "bass", "music_production"]


static func level_from_xp(total_xp: int) -> Dictionary:
	var level := 1
	var remaining := maxi(0, total_xp)
	var required := 100
	while remaining >= required:
		remaining -= required
		level += 1
		required = level * 100
	return {"level":level, "current":remaining, "required":required}


static func calculate_generic_hobby_xp(duration_minutes: float, quantity: float) -> int:
	return maxi(1, roundi(duration_minutes / 5.0 + quantity * 2.0))


static func calculate_study_xp(duration_minutes: float, quantity: float, activity_index: int) -> Dictionary:
	var weights := [1.0, 1.25, 1.4, 0.9, 0.9, 1.0, 1.2, 1.25, 0.8]
	var safe_index := clampi(activity_index, 0, weights.size() - 1)
	var time_points := 12.0 * sqrt(maxf(duration_minutes, 5.0) / 30.0)
	var quantity_bonus := minf(sqrt(maxf(quantity, 0.0)) * 2.0, 15.0)
	var total := maxi(1, roundi((time_points + quantity_bonus) * weights[safe_index]))
	var result := {"mathematics":total, "reading":0, "problem_solving":0, "proof":0, "review":0, "research":0}
	match safe_index:
		0, 3, 4:
			result.reading = roundi(total * 0.6)
		1:
			result.problem_solving = roundi(total * 0.8)
		2:
			result.proof = roundi(total * 0.9)
		5:
			result.review = roundi(total * 0.8)
		6, 7:
			result.research = roundi(total * 0.8)
	return result


static func calculate_set_xp(exercise: Dictionary, quantity: float, rpe: float, external_load: float) -> Dictionary:
	var stats: Dictionary = exercise.get("rpg_stats", {})
	var stat_total := 0.0
	for stat in stats.values():
		stat_total += float(stat)
	var average_demand := stat_total / maxf(float(stats.size()), 1.0)
	var benchmark := 10.0 if exercise.get("measurement_mode", "reps") == "hold_seconds" else 5.0
	var quantity_factor := clampf(sqrt(quantity / benchmark), 0.45, 2.5)
	var effort_factor := clampf(0.6 + (rpe - 5.0) * 0.1, 0.6, 1.1)
	var load_factor := 1.0 + clampf(external_load / 100.0, 0.0, 0.5)
	var set_points := 8.0 * (0.5 + average_demand / 10.0) * quantity_factor * effort_factor * load_factor
	var result := {}
	for stat_name in CHARACTER_STATS:
		result[stat_name] = maxi(1, roundi(set_points * float(stats.get(stat_name, 0)) / 10.0))
	return result


static func aggregate_snapshots(records: Array, snapshot_key: String, stat_names: Array) -> Dictionary:
	var totals := {}
	for stat_name in stat_names:
		totals[stat_name] = 0
	for record_variant in records:
		var record: Dictionary = record_variant
		var snapshot: Dictionary = record.get(snapshot_key, {})
		for stat_name in stat_names:
			totals[stat_name] = int(totals[stat_name]) + int(snapshot.get(stat_name, 0))
	return totals


## New sessions get a globally unique id (they sync between devices). `prefix` is kept for
## callers; it no longer goes into the id. Old "<prefix>_<unix>" ids remain valid.
static func stamped_session(_prefix: String, fields: Dictionary) -> Dictionary:
	var timestamp := Time.get_unix_time_from_system()
	var session := fields.duplicate(true)
	session["id"] = PocketRecordId.new_id()
	session["completed_at_unix"] = timestamp
	session["updated_at_unix"] = timestamp
	return session


static func append_session(progress: Dictionary, collection_key: String, session: Dictionary) -> void:
	var sessions: Array = progress.get(collection_key, [])
	sessions.append(session)
	progress[collection_key] = sessions


static func award_scalar(progress: Dictionary, key: String, amount: int) -> void:
	progress[key] = int(progress.get(key, 0)) + amount


static func award_character(progress: Dictionary, totals: Dictionary) -> void:
	var character_xp: Dictionary = progress.get("character_xp", {})
	for stat_name in CHARACTER_STATS:
		character_xp[stat_name] = int(character_xp.get(stat_name, 0)) + int(totals.get(stat_name, 0))
	progress["character_xp"] = character_xp
	progress["strength_xp"] = int(character_xp.get("strength", 0))


static func award_hobby(progress: Dictionary, hobby_id: String, amount: int) -> void:
	var hobby_xp: Dictionary = progress.get("hobby_xp", {})
	hobby_xp[hobby_id] = int(hobby_xp.get(hobby_id, 0)) + amount
	progress["hobby_xp"] = hobby_xp


static func account_xp(progress: Dictionary) -> int:
	var workout_total := 0
	var workout_sessions: Array = progress.get("workout_sessions", [])
	for session_variant in workout_sessions:
		var session: Dictionary = session_variant
		for amount in session.get("xp_awarded", {}).values():
			workout_total += int(amount)
	if workout_sessions.is_empty():
		for amount in progress.get("character_xp", {}).values():
			workout_total += int(amount)
	var study_total := 0
	var study_sessions: Array = progress.get("study_sessions", [])
	for session_variant in study_sessions:
		study_total += int(session_variant.get("mathematics_xp_awarded", 0))
	if study_sessions.is_empty():
		study_total = int(progress.get("math_xp", 0))
	var hobby_total := 0
	for amount in progress.get("hobby_xp", {}).values():
		hobby_total += int(amount)
	return workout_total + study_total + hobby_total


static func hobby_xp_for(progress: Dictionary, hobby: Dictionary) -> int:
	var hobby_id := str(hobby.get("id", ""))
	if hobby_id == "mathematics":
		return int(progress.get("math_xp", 0))
	if hobby_id in MUSIC_HOBBIES:
		# Music keeps per-activity counters for history and safe legacy migration,
		# but every instrument/activity reads the same combined skill total.
		var music_total := 0
		for music_hobby_id in MUSIC_HOBBIES:
			music_total += int(progress.get("hobby_xp", {}).get(music_hobby_id, 0))
		return music_total
	# Generic-journal XP (for example Powerlifting logged at the power rack).
	var total := int(progress.get("hobby_xp", {}).get(hobby_id, 0))
	if hobby_id in WORKOUT_HOBBIES:
		var workout_sessions: Array = progress.get("workout_sessions", [])
		if workout_sessions.is_empty() and hobby_id == "rings":
			# Saves from before session records only kept character totals.
			for amount in progress.get("character_xp", {}).values():
				total += int(amount)
			return total
		# Each workout session is tagged with the hobby whose journal saved it,
		# so Rings and Powerlifting levels no longer share one XP pool.
		for session_variant in workout_sessions:
			var session: Dictionary = session_variant
			if workout_session_hobby(session) != hobby_id:
				continue
			for amount in session.get("xp_awarded", {}).values():
				total += int(amount)
	return total


static func workout_session_hobby(session: Dictionary) -> String:
	var category := str(session.get("category", "rings"))
	return category if category in WORKOUT_HOBBIES else "rings"


static func mastery_summary(progress: Dictionary) -> Dictionary:
	var practiced_exercises := 0
	var mastered_exercises := 0
	for record_variant in progress.get("exercise_mastery", {}).values():
		var record: Dictionary = record_variant
		practiced_exercises += 1
		if int(record.get("total_sets", 0)) >= 20 or int(record.get("total_reps", 0)) >= 100 or int(record.get("best_hold_seconds", 0)) >= 30:
			mastered_exercises += 1
	return {
		"exercise_practiced":practiced_exercises,
		"exercise_mastered":mastered_exercises,
		"knowledge_known":progress.get("math_knowledge_completed", []).size(),
		"concepts_completed":progress.get("math_concept_completed", []).size()
	}


static func synchronize(progress: Dictionary, hobby_catalog: Array) -> Dictionary:
	var total := account_xp(progress)
	var hobby_levels := {}
	for hobby_variant in hobby_catalog:
		var hobby: Dictionary = hobby_variant
		var hobby_id := str(hobby.get("id", ""))
		if hobby_id.is_empty():
			continue
		var xp := hobby_xp_for(progress, hobby)
		hobby_levels[hobby_id] = {"xp":xp, "level":int(level_from_xp(xp).level)}
	var attribute_levels := {}
	for stat_name in CHARACTER_STATS:
		var xp := int(progress.get("character_xp", {}).get(stat_name, 0))
		attribute_levels[stat_name] = {"xp":xp, "level":int(level_from_xp(xp).level)}
	var snapshot := {
		"schema_version":PROGRESSION_SCHEMA_VERSION,
		"account_xp":total,
		"account_level":int(level_from_xp(total).level),
		"attributes":attribute_levels,
		"hobbies":hobby_levels,
		"mastery":mastery_summary(progress)
	}
	progress["rpg_progression"] = snapshot
	return snapshot
