class_name PocketActivityPack
extends RefCounted

## "PocketLog activity pack" v1 - the sync contract shared by every hobby-suite app
## (PocketLog Fit, TapeDeck, ...). Apps send what the user DID; PocketLog works out the XP.
##
## Pack:   {format, version, app, app_version, device_id, profile_id, exported_at, records[]}
## Record: {id, kind, discipline, date, updated_at, deleted, payload}
##   - id: globally unique (PocketRecordId); old timestamp ids are accepted as-is.
##   - updated_at: unix seconds; on import the newest version of a record wins.
##   - deleted: tombstone; the record moves to the archive (PocketLog's undo store).
##   - payload for kind "workout_session": a PocketLog workout_sessions[] entry.
## Import is idempotent: importing the same pack twice changes nothing.
## Incoming XP numbers are never trusted: every set is rescored with PocketLog's formula.

const PROGRESSION := preload("res://addons/pocketlog_core/scripts/progression_service.gd")
const REDIRECTS := preload("res://addons/pocketlog_core/scripts/exercise_id_redirects.gd")
const TRAINING_LOAD := preload("res://addons/pocketlog_core/scripts/training_load_service.gd")

const FORMAT := "pocketlog.activity"
const VERSION := 1
const KIND_WORKOUT := "workout_session"
const ACTIVE_KEY := "workout_sessions"
const ARCHIVE_KEY := "archived_workout_sessions"


## Seconds since epoch a session was last changed (falls back to when it was completed).
static func updated_at(session: Dictionary) -> float:
	for key in ["updated_at_unix", "edited_at_unix", "completed_at_unix"]:
		if session.has(key) and session[key] != null:
			return float(session[key])
	return 0.0


static func export_pack(progress: Dictionary, app: String, app_version: String, device_id: String, profile_id: String = "") -> Dictionary:
	var records: Array = []
	for pair in [[ACTIVE_KEY, false], [ARCHIVE_KEY, true]]:
		for session_variant in progress.get(pair[0], []):
			if not session_variant is Dictionary:
				continue
			var session: Dictionary = session_variant
			records.append({
				"id":str(session.get("id", "")),
				"kind":KIND_WORKOUT,
				"discipline":str(session.get("category", "")),
				"date":str(session.get("date", "")),
				"updated_at":updated_at(session),
				"deleted":pair[1],
				"payload":session.duplicate(true)
			})
	return {
		"format":FORMAT, "version":VERSION, "app":app, "app_version":app_version,
		"device_id":device_id, "profile_id":profile_id,
		"exported_at":Time.get_datetime_string_from_system(true) + "Z",
		"records":records
	}


## Merge a pack into progress. `catalog` is the exercise list used to rescore sets.
## Returns {ok, added, updated, deleted, unchanged, skipped, unknown_exercises, message}.
static func import_pack(progress: Dictionary, pack: Dictionary, catalog: Array) -> Dictionary:
	var result := {"ok":false, "added":0, "updated":0, "deleted":0, "unchanged":0, "skipped":0, "unknown_exercises":[], "message":""}
	if str(pack.get("format", "")) != FORMAT:
		result.message = "NOT A POCKETLOG ACTIVITY PACK"
		return result
	if int(pack.get("version", 0)) > VERSION:
		result.message = "PACK IS FROM A NEWER VERSION - UPDATE POCKETLOG"
		return result
	var by_id := {}
	for exercise_variant in catalog:
		if exercise_variant is Dictionary:
			by_id[str(exercise_variant.get("id", ""))] = exercise_variant
	var active: Array = progress.get(ACTIVE_KEY, [])
	var archive: Array = progress.get(ARCHIVE_KEY, [])
	for record_variant in pack.get("records", []):
		if not record_variant is Dictionary or str(record_variant.get("kind", "")) != KIND_WORKOUT:
			result.skipped += 1
			continue
		var record: Dictionary = record_variant
		var id := str(record.get("id", ""))
		var payload: Variant = record.get("payload", {})
		if id.is_empty() or not payload is Dictionary or str(payload.get("id", id)) != id:
			result.skipped += 1
			continue
		var incoming_time := float(record.get("updated_at", 0.0))
		var active_index := _index_of(active, id)
		var archive_index := _index_of(archive, id)
		var existing: Dictionary = active[active_index] if active_index >= 0 else (archive[archive_index] if archive_index >= 0 else {})
		var deleted := bool(record.get("deleted", false))
		# Newest change wins; a tie keeps the local copy, so re-importing is a no-op.
		if not existing.is_empty() and incoming_time <= updated_at(existing):
			result.unchanged += 1
			continue
		var session: Dictionary = (payload as Dictionary).duplicate(true)
		session["id"] = id
		session["updated_at_unix"] = incoming_time
		_rescore(session, by_id, result.unknown_exercises)
		if active_index >= 0:
			active.remove_at(active_index)
		if archive_index >= 0:
			archive.remove_at(archive_index)
		if deleted:
			archive.append(session)
			result.deleted += 1
		else:
			active.append(session)
			if existing.is_empty():
				result.added += 1
			else:
				result.updated += 1
	active.sort_custom(func(a, b): return str(a.get("date", "")) < str(b.get("date", "")) or (str(a.get("date", "")) == str(b.get("date", "")) and float(a.get("completed_at_unix", 0)) < float(b.get("completed_at_unix", 0))))
	progress[ACTIVE_KEY] = active
	progress[ARCHIVE_KEY] = archive
	result.ok = true
	return result


static func _index_of(sessions: Array, id: String) -> int:
	for index in sessions.size():
		if sessions[index] is Dictionary and str(sessions[index].get("id", "")) == id:
			return index
	return -1


## Recompute xp_snapshot / xp_awarded / load with PocketLog's own formula.
static func _rescore(session: Dictionary, by_id: Dictionary, unknown: Array) -> void:
	var sets: Array = session.get("sets", [])
	for set_variant in sets:
		if not set_variant is Dictionary:
			continue
		var set_record: Dictionary = set_variant
		var exercise_id := REDIRECTS.canonical(str(set_record.get("exercise_id", "")))
		set_record["exercise_id"] = exercise_id
		if not by_id.has(exercise_id):
			if not unknown.has(exercise_id):
				unknown.append(exercise_id)
			var zero := {}
			for stat in PROGRESSION.CHARACTER_STATS:
				zero[stat] = 0
			set_record["xp_snapshot"] = zero
			continue
		var exercise: Dictionary = by_id[exercise_id]
		var mode := str(set_record.get("measurement_mode", exercise.get("measurement_mode", "reps")))
		var amount: Variant = set_record.get("hold_seconds") if mode == "hold_seconds" else set_record.get("reps")
		var quantity := float(amount) if amount != null else 0.0
		var rpe: Variant = set_record.get("rpe")
		var load: Variant = set_record.get("external_load_kg")
		set_record["xp_snapshot"] = PROGRESSION.calculate_set_xp(exercise, maxf(quantity, 1.0), float(rpe) if rpe != null else 7.0, float(load) if load != null else 0.0)
	session["sets"] = sets
	session["xp_awarded"] = PROGRESSION.aggregate_snapshots(sets, "xp_snapshot", PROGRESSION.CHARACTER_STATS)
	session["training_load_summary"] = TRAINING_LOAD.aggregate_sets(sets)
