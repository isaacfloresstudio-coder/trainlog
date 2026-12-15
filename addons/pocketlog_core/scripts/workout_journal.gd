class_name PocketWorkoutJournal
extends RefCounted

const PROGRESSION := preload("res://addons/pocketlog_core/scripts/progression_service.gd")
const TRAINING_LOAD := preload("res://addons/pocketlog_core/scripts/training_load_service.gd")
const BLOCKS := preload("res://addons/pocketlog_core/scripts/workout_block_service.gd")

var sets: Array = []
var planned: Array[Dictionary] = []
var active_exercise: Dictionary = {}
var session_notes := ""
## Block settings by group letter (workout_block_service.gd). Rows join a
## block through their "block_group"; sets copy it when recorded.
var blocks: Dictionary = {}


func reset() -> void:
	sets.clear()
	planned.clear()
	active_exercise = {}
	session_notes = ""
	blocks = {}


func add_planned(exercise: Dictionary) -> bool:
	active_exercise = exercise.duplicate(true)
	if str(active_exercise.get("plan_uid", "")).is_empty():
		active_exercise["plan_uid"] = "plan_%d_%d" % [Time.get_ticks_usec(), planned.size()]
	planned.append(active_exercise)
	return true


func save_routine(progress: Dictionary, routine_name: String) -> Dictionary:
	if routine_name.is_empty():
		return {"ok":false, "message":"NAME THE ROUTINE FIRST"}
	if planned.is_empty():
		return {"ok":false, "message":"ADD AT LEAST ONE EXERCISE FIRST"}
	var exercise_snapshots: Array[Dictionary] = []
	for exercise in planned:
		exercise_snapshots.append({
			"id":str(exercise.get("id", "")),
			"plan_uid":str(exercise.get("plan_uid", "")),
			"name":str(exercise.get("name", "Exercise")),
			"sets":int(exercise.get("template_sets", 3)),
			"reps":int(exercise.get("template_reps", 0)),
			"pause_seconds":int(exercise.get("template_pause_seconds", 0)),
			"hold_seconds":int(exercise.get("template_hold_seconds", 0)),
			"external_load_kg":float(exercise.get("template_external_load_kg", 0.0)),
			"rpe":float(exercise.get("template_rpe", 7.0)),
			"tempo_seconds_per_rep":float(exercise.get("template_tempo_seconds_per_rep", 4.0)),
			"notes":str(exercise.get("template_notes", "")),
			"tags":str(exercise.get("template_tags", "")),
			"block_group":str(exercise.get("block_group", ""))
		})
	var routines: Array = progress.get("workout_routines", [])
	var replacement_index := -1
	for index in range(routines.size()):
		if str(routines[index].get("name", "")).to_lower() == routine_name.to_lower():
			replacement_index = index
			break
	var timestamp := Time.get_unix_time_from_system()
	var routine := {
		"schema_version":2,
		"id":str(routines[replacement_index].get("id", "")) if replacement_index >= 0 else "routine_%d" % timestamp,
		"name":routine_name,
		"exercises":exercise_snapshots,
		"blocks":BLOCKS.blocks_for_rows(blocks, planned),
		"updated_at_unix":timestamp
	}
	if replacement_index >= 0:
		routines[replacement_index] = routine
	else:
		routines.append(routine)
	progress["workout_routines"] = routines
	return {"ok":true, "message":"ROUTINE SAVED • %s" % routine_name.to_upper()}


func load_routine(progress: Dictionary, routine_index: int, catalog: Array) -> Dictionary:
	var routines: Array = progress.get("workout_routines", [])
	if routine_index < 0 or routine_index >= routines.size():
		return {"ok":false, "message":"CHOOSE A SAVED ROUTINE FIRST"}
	var routine: Dictionary = routines[routine_index]
	planned.clear()
	blocks = {}
	for group in routine.get("blocks", {}):
		blocks[str(group)] = BLOCKS.normalized_block(routine.blocks[group])
	for snapshot_variant in routine.get("exercises", []):
		var snapshot: Dictionary = snapshot_variant
		var wanted_id := str(snapshot_variant.get("id", ""))
		var found := false
		for catalog_variant in catalog:
			var catalog_exercise: Dictionary = catalog_variant
			if str(catalog_exercise.get("id", "")) == wanted_id:
				var planned_exercise := catalog_exercise.duplicate(true)
				planned_exercise["template_sets"] = int(snapshot.get("sets", 3))
				planned_exercise["template_reps"] = int(snapshot.get("reps", 0))
				planned_exercise["template_pause_seconds"] = int(snapshot.get("pause_seconds", 0))
				planned_exercise["template_hold_seconds"] = int(snapshot.get("hold_seconds", 0))
				planned_exercise["template_external_load_kg"] = float(snapshot.get("external_load_kg", 0.0))
				planned_exercise["template_rpe"] = float(snapshot.get("rpe", 7.0))
				planned_exercise["template_tempo_seconds_per_rep"] = float(snapshot.get("tempo_seconds_per_rep", 4.0))
				planned_exercise["template_notes"] = str(snapshot.get("notes", ""))
				planned_exercise["template_tags"] = str(snapshot.get("tags", ""))
				planned_exercise["plan_uid"] = str(snapshot.get("plan_uid", "plan_%d_%d" % [Time.get_ticks_usec(), planned.size()]))
				planned_exercise["block_group"] = str(snapshot.get("block_group", ""))
				planned.append(planned_exercise)
				found = true
				break
		if not found:
			# Saved snapshots remain usable when an old catalog entry is renamed,
			# retired, or when a custom exercise is not installed on this device.
			planned.append({
				"id":wanted_id if not wanted_id.is_empty() else "legacy.%d" % planned.size(),
				"name":str(snapshot.get("name", "Saved Exercise")),
				"display_name":str(snapshot.get("name", "Saved Exercise")),
				"discipline":str(snapshot.get("discipline", "rings")),
				"category":str(snapshot.get("category", "saved_exercise")),
				"measurement_mode":"hold_seconds" if int(snapshot.get("hold_seconds", 0)) > 0 and int(snapshot.get("reps", 0)) == 0 else "reps",
				"rpg_stats":{"strength":1,"power":1,"endurance":1,"tendon":1,"mobility":1,"balance":1,"control":1,"skill":1},
				"template_sets":int(snapshot.get("sets", 3)),
				"template_reps":int(snapshot.get("reps", 0)),
				"template_pause_seconds":int(snapshot.get("pause_seconds", 0)),
				"template_hold_seconds":int(snapshot.get("hold_seconds", 0)),
				"template_external_load_kg":float(snapshot.get("external_load_kg", 0.0)),
				"template_rpe":float(snapshot.get("rpe", 7.0)),
				"template_tempo_seconds_per_rep":float(snapshot.get("tempo_seconds_per_rep", 4.0)),
				"template_notes":str(snapshot.get("notes", "")),
				"template_tags":str(snapshot.get("tags", "")),
				"plan_uid":str(snapshot.get("plan_uid", "plan_%d_%d" % [Time.get_ticks_usec(), planned.size()])),
				"block_group":str(snapshot.get("block_group", "")),
				"is_legacy_snapshot":true
			})
	active_exercise = planned[0] if not planned.is_empty() else {}
	return {"ok":true, "name":str(routine.get("name", "")), "message":"ROUTINE LOADED • %s" % str(routine.get("name", "ROUTINE")).to_upper()}


func delete_routine(progress: Dictionary, routine_index: int) -> Dictionary:
	var routines: Array = progress.get("workout_routines", [])
	if routine_index < 0 or routine_index >= routines.size():
		return {"ok":false, "message":"CHOOSE A SAVED ROUTINE FIRST"}
	var removed_name := str(routines[routine_index].get("name", "ROUTINE"))
	routines.remove_at(routine_index)
	progress["workout_routines"] = routines
	return {"ok":true, "message":"ROUTINE DELETED • %s" % removed_name.to_upper()}


func next_calendar_date(date_text: String) -> String:
	var parts := date_text.split("-")
	if parts.size() != 3:
		return Time.get_date_string_from_system()
	var unix_time := Time.get_unix_time_from_datetime_dict({"year":int(parts[0]), "month":int(parts[1]), "day":int(parts[2]), "hour":12, "minute":0, "second":0})
	var following := Time.get_datetime_dict_from_unix_time(int(unix_time) + 86400)
	return "%04d-%02d-%02d" % [following.year, following.month, following.day]


func _accumulate_mastery(mastery: Dictionary, set_record: Dictionary, session_date: String) -> void:
	# Single source of truth for mastery accumulation, shared by update_mastery()
	# (called per-set while logging a live session) and rebuild_derived_progress()
	# (called when editing/archiving/restoring a session). Previously these were
	# two separate copies of this logic: update_mastery() used dot-property
	# access (set_record.exercise_id, .reps, .xp_snapshot) which raises a runtime
	# error on any set missing those keys (legacy saves, imports), while the
	# rebuild copy used safe .get() everywhere. Found during the 2026-11-19
	# production-readiness audit (BACKEND_AUDIT.md #7) -- fixed by extracting
	# one .get()-based helper used everywhere.
	var exercise_id := str(set_record.get("exercise_id", "unknown"))
	var record: Dictionary = mastery.get(exercise_id, {"mastery_xp":0,"total_sets":0,"total_reps":0,"total_hold_seconds":0,"total_time_under_tension_seconds":0.0,"best_reps":0,"best_hold_seconds":0,"best_external_load_kg":0.0,"best_estimated_one_rep_max_kg":0.0,"best_relative_external_load_percent":0.0,"last_performed":""})
	# Skill-attempt tracking (Rings/Calisthenics): a set logged as a failed
	# attempt still counts as training volume but never sets a best.
	var attempt_clean: Variant = set_record.get("attempt_clean", null)
	if attempt_clean != null:
		record["total_attempts"] = int(record.get("total_attempts", 0)) + 1
		if bool(attempt_clean):
			record["clean_attempts"] = int(record.get("clean_attempts", 0)) + 1
	var reps := int(set_record.get("reps", 0)) if set_record.get("reps", null) != null else 0
	var hold_seconds := int(set_record.get("hold_seconds", 0)) if set_record.get("hold_seconds", null) != null else 0
	var external_load_kg := float(set_record.get("external_load_kg", 0.0))
	var set_mastery := 0
	for value in set_record.get("xp_snapshot", {}).values():
		set_mastery += int(value)
	record.mastery_xp = int(record.mastery_xp) + set_mastery
	record.total_sets = int(record.total_sets) + 1
	record.total_reps = int(record.total_reps) + reps
	record.total_hold_seconds = int(record.total_hold_seconds) + hold_seconds
	var estimate: Dictionary = set_record.get("training_load_estimate", {})
	record.total_time_under_tension_seconds = float(record.get("total_time_under_tension_seconds", 0.0)) + float(estimate.get("time_under_tension_seconds", 0.0))
	record.last_performed = session_date
	if attempt_clean != null and not bool(attempt_clean):
		mastery[exercise_id] = record
		return
	record.best_reps = maxi(int(record.get("best_reps", 0)), reps)
	record.best_hold_seconds = maxi(int(record.get("best_hold_seconds", 0)), hold_seconds)
	record.best_external_load_kg = maxf(float(record.get("best_external_load_kg", 0.0)), external_load_kg)
	record.best_estimated_one_rep_max_kg = maxf(float(record.get("best_estimated_one_rep_max_kg", 0.0)), TRAINING_LOAD.estimated_one_rep_max_kg(external_load_kg, reps))
	record.best_relative_external_load_percent = maxf(float(record.get("best_relative_external_load_percent", 0.0)), float(estimate.get("relative_external_load_percent", 0.0)))
	mastery[exercise_id] = record


func update_mastery(progress: Dictionary, set_record: Dictionary, session_date: String) -> void:
	var mastery: Dictionary = progress.get("exercise_mastery", {})
	_accumulate_mastery(mastery, set_record, session_date)
	progress["exercise_mastery"] = mastery


## The most recently logged ACTUAL set for an exercise (not its best-ever --
## exercise_mastery only tracks bests), across every past session, sorted by
## session date descending then by that session's own set order. Used to
## pre-fill a form row with "what you did last time" as a ghost default --
## research shows this is the fitness-UX category's #2 highest-impact,
## lowest-effort feature after the live PR banner. Returns {} if the
## exercise has never been logged.
func most_recent_set_for_exercise(progress: Dictionary, exercise_id: String) -> Dictionary:
	var sessions: Array = progress.get("workout_sessions", [])
	var matching_sessions := sessions.filter(func(session_variant) -> bool:
		var session: Dictionary = session_variant
		return (session.get("sets", []) as Array).any(func(set_variant) -> bool:
			var set_record: Dictionary = set_variant
			return str(set_record.get("exercise_id", "")) == exercise_id)
	)
	if matching_sessions.is_empty():
		return {}
	matching_sessions.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a.get("date", "")) > str(b.get("date", "")))
	var latest_session: Dictionary = matching_sessions[0]
	var latest_matching_set: Dictionary = {}
	for set_variant in latest_session.get("sets", []):
		var set_record: Dictionary = set_variant
		if str(set_record.get("exercise_id", "")) == exercise_id:
			latest_matching_set = set_record
	return latest_matching_set


## Clean vs. total skill attempts for one exercise across saved sessions,
## optionally limited to sessions on/after since_date ("" = all time). Only
## sets logged with attempt tracking count (legacy sets have no outcome).
func attempt_success_stats(progress: Dictionary, exercise_id: String, since_date: String = "") -> Dictionary:
	var clean := 0
	var total := 0
	for session_variant in progress.get("workout_sessions", []):
		var session: Dictionary = session_variant
		if not since_date.is_empty() and str(session.get("date", "")) < since_date:
			continue
		for set_variant in session.get("sets", []):
			var set_record: Dictionary = set_variant
			if str(set_record.get("exercise_id", "")) != exercise_id or set_record.get("attempt_clean", null) == null:
				continue
			total += 1
			if bool(set_record.attempt_clean):
				clean += 1
	return {"clean":clean, "total":total}


## True when any saved session of this discipline in the same Monday-start
## week as date_text was tagged as a deload, so later sessions that week
## default to the tag instead of the player re-ticking it each day.
func week_is_deload(progress: Dictionary, date_text: String, discipline: String) -> bool:
	var week := monday_of(date_text)
	if week.is_empty():
		return false
	for session_variant in progress.get("workout_sessions", []):
		var session: Dictionary = session_variant
		if bool(session.get("deload", false)) and str(session.get("category", "")) == discipline and monday_of(str(session.get("date", ""))) == week:
			return true
	return false


static func monday_of(date_text: String) -> String:
	if date_text.length() != 10:
		return ""
	var unix_time := Time.get_unix_time_from_datetime_string(date_text + "T00:00:00")
	if unix_time <= 0:
		return ""
	var weekday := int(Time.get_datetime_dict_from_unix_time(int(unix_time)).weekday)
	var days_back := (weekday + 6) % 7
	return Time.get_date_string_from_unix_time(int(unix_time) - days_back * 86400)


func finish(progress: Dictionary, session_date: String, discipline: String = "rings", catalog_version: String = "1.0.0", deload: bool = false) -> Dictionary:
	if sets.is_empty() or session_date.is_empty():
		return {"ok":false}
	var totals: Dictionary = PROGRESSION.aggregate_snapshots(sets, "xp_snapshot", PROGRESSION.CHARACTER_STATS)
	for set_record in sets:
		update_mastery(progress, set_record, session_date)
	var session := PROGRESSION.stamped_session("%s_session" % discipline, {
		"date":session_date,
		"category":discipline,
		"notes":session_notes,
		"catalog_version":catalog_version,
		"scoring_model_version":"0.1.0",
		"sets":sets.duplicate(true),
		"training_load_summary":TRAINING_LOAD.aggregate_sets(sets),
		"xp_awarded":totals,
		"deload":deload,
		"blocks":BLOCKS.blocks_for_rows(blocks, sets)
	})
	PROGRESSION.append_session(progress, "workout_sessions", session)
	PROGRESSION.award_character(progress, totals)
	progress["training_load_summary"] = TRAINING_LOAD.aggregate_sets(_all_active_sets(progress))
	return {"ok":true, "totals":totals, "set_count":sets.size(), "session":session}


func update_session(progress: Dictionary, session_id: String, session_date: String, updated_sets: Array, notes: String = "", deload: Variant = null) -> Dictionary:
	if session_id.is_empty() or session_date.is_empty() or updated_sets.is_empty():
		return {"ok":false, "message":"SESSION DATA IS INCOMPLETE"}
	var sessions: Array = progress.get("workout_sessions", [])
	var session_index := -1
	for index in range(sessions.size()):
		if str(sessions[index].get("id", "")) == session_id:
			session_index = index
			break
	if session_index < 0:
		return {"ok":false, "message":"WORKOUT SESSION WAS NOT FOUND"}
	var replacement: Dictionary = sessions[session_index].duplicate(true)
	var totals := PROGRESSION.aggregate_snapshots(updated_sets, "xp_snapshot", PROGRESSION.CHARACTER_STATS)
	replacement["date"] = session_date
	replacement["sets"] = updated_sets.duplicate(true)
	replacement["notes"] = notes
	if deload != null:
		replacement["deload"] = bool(deload)
	replacement["blocks"] = BLOCKS.blocks_for_rows(blocks, updated_sets)
	replacement["xp_awarded"] = totals
	replacement["training_load_summary"] = TRAINING_LOAD.aggregate_sets(updated_sets)
	replacement["edited_at_unix"] = Time.get_unix_time_from_system()
	replacement["updated_at_unix"] = replacement["edited_at_unix"]
	sessions[session_index] = replacement
	progress["workout_sessions"] = sessions
	rebuild_derived_progress(progress)
	return {"ok":true, "totals":totals, "set_count":updated_sets.size(), "session":replacement}


func archive_last_session(progress: Dictionary) -> Dictionary:
	var sessions: Array = progress.get("workout_sessions", [])
	if sessions.is_empty():
		return {"ok":false}
	var archived: Array = progress.get("archived_workout_sessions", [])
	var session: Dictionary = sessions.pop_back()
	session["updated_at_unix"] = Time.get_unix_time_from_system() # deletion syncs as a tombstone
	archived.append(session)
	progress["workout_sessions"] = sessions
	progress["archived_workout_sessions"] = archived
	rebuild_derived_progress(progress)
	return {"ok":true, "session":session}


func restore_last_archived(progress: Dictionary) -> Dictionary:
	var archived: Array = progress.get("archived_workout_sessions", [])
	if archived.is_empty():
		return {"ok":false}
	var sessions: Array = progress.get("workout_sessions", [])
	var session: Dictionary = archived.pop_back()
	session["updated_at_unix"] = Time.get_unix_time_from_system()
	sessions.append(session)
	progress["workout_sessions"] = sessions
	progress["archived_workout_sessions"] = archived
	rebuild_derived_progress(progress)
	return {"ok":true, "session":session}


func rebuild_derived_progress(progress: Dictionary) -> void:
	var character_xp: Dictionary = {}
	for stat in PROGRESSION.CHARACTER_STATS:
		character_xp[stat] = 0
	var mastery: Dictionary = {}
	for session_variant in progress.get("workout_sessions", []):
		var session: Dictionary = session_variant
		var session_date := str(session.get("date", ""))
		for set_variant in session.get("sets", []):
			var set_record: Dictionary = set_variant
			for stat in PROGRESSION.CHARACTER_STATS:
				character_xp[stat] = int(character_xp[stat]) + int(set_record.get("xp_snapshot", {}).get(stat, 0))
			_accumulate_mastery(mastery, set_record, session_date)
	progress["character_xp"] = character_xp
	progress["exercise_mastery"] = mastery
	progress["training_load_summary"] = TRAINING_LOAD.aggregate_sets(_all_active_sets(progress))


func _all_active_sets(progress: Dictionary) -> Array:
	var result: Array = []
	for session_variant in progress.get("workout_sessions", []):
		if session_variant is Dictionary:
			result.append_array(session_variant.get("sets", []))
	return result
