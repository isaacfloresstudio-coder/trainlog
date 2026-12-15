extends SceneTree

## PocketLog activity pack v1 (sync contract for the hobby-suite apps):
## unique ids, export -> import round trip, idempotent re-import, newest change wins,
## tombstones, never trusting incoming XP, rejecting foreign/newer packs.

const PACK := preload("res://addons/pocketlog_core/scripts/activity_pack.gd")
const JOURNAL := preload("res://addons/pocketlog_core/scripts/workout_journal.gd")
const PROGRESSION := preload("res://addons/pocketlog_core/scripts/progression_service.gd")
const CATALOG := preload("res://addons/pocketlog_core/scripts/exercise_catalog_service.gd")
const EXPANSION := preload("res://addons/pocketlog_core/scripts/exercise_catalog_expansion.gd")

var catalog: Array = []


func _initialize() -> void:
	call_deferred("run")


func fails(message: String) -> bool:
	push_error(message)
	quit(1)
	return false


func exercise(id: String) -> Dictionary:
	for e in catalog:
		if str(e.get("id", "")) == id:
			return e
	return {}


func set_record(id: String, hold: int, reps: int, rpe := 8.0) -> Dictionary:
	var e := exercise(id)
	var mode := str(e.get("measurement_mode", "reps"))
	var amount := float(hold if mode == "hold_seconds" else reps)
	return {"exercise_id":id, "measurement_mode":mode, "hold_seconds":hold if hold > 0 else null, "reps":reps if reps > 0 else null,
		"rpe":rpe, "external_load_kg":0.0, "attempt_clean":true, "xp_snapshot":PROGRESSION.calculate_set_xp(e, maxf(amount, 1.0), rpe, 0.0)}


func log_session(progress: Dictionary, date: String, records: Array) -> Dictionary:
	var journal := JOURNAL.new()
	journal.sets = records
	var result: Dictionary = journal.finish(progress, date, "rings")
	return result.session


func run():
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://addons/pocketlog_core/data/exercise_catalog.json"))
	catalog = CATALOG.normalize_catalog(CATALOG.combine_catalog(raw.exercises, EXPANSION.build_records()))
	if exercise("basic_ring_support").is_empty():
		return fails("catalog did not load")

	# 1. ids
	var a_id := PocketRecordId.new_id()
	if not PocketRecordId.is_uuid(a_id) or a_id == PocketRecordId.new_id():
		return fails("record ids must be unique UUID v4: " + a_id)

	# 2. phone logs two sessions (one with a legacy timestamp id)
	var phone := {"workout_sessions":[], "archived_workout_sessions":[]}
	var s1 := log_session(phone, "2026-12-01", [set_record("basic_ring_support", 30, 0), set_record("basic_ring_support", 25, 0)])
	var s2 := log_session(phone, "2026-12-02", [set_record("basic_ring_support", 40, 0)])
	if not PocketRecordId.is_uuid(str(s1.id)) or float(s1.get("updated_at_unix", 0)) <= 0.0:
		return fails("new sessions need a UUID and updated_at_unix")
	s2["id"] = "rings_session_1764000000" # legacy id still syncs
	var pack := PACK.export_pack(phone, "pocketlog-fit", "0.1.0", PocketRecordId.new_id())
	pack = JSON.parse_string(JSON.stringify(pack)) # through a real file format
	if pack.records.size() != 2 or pack.format != "pocketlog.activity":
		return fails("export should hold 2 records")

	# 3. PC imports: same XP as the phone computed
	var pc := {}
	var r: Dictionary = PACK.import_pack(pc, pack, catalog)
	JOURNAL.new().rebuild_derived_progress(pc)
	JOURNAL.new().rebuild_derived_progress(phone)
	if not r.ok or r.added != 2:
		return fails("first import should add 2: %s" % r)
	if pc.character_xp != phone.character_xp:
		return fails("XP must match across devices: %s vs %s" % [pc.character_xp, phone.character_xp])
	var xp_before: Dictionary = pc.character_xp.duplicate()

	# 4. idempotent
	r = PACK.import_pack(pc, pack, catalog)
	JOURNAL.new().rebuild_derived_progress(pc)
	if r.unchanged != 2 or r.added + r.updated + r.deleted != 0 or pc.workout_sessions.size() != 2 or pc.character_xp != xp_before:
		return fails("re-import must change nothing: %s" % r)

	# 5. incoming XP is not trusted
	var tampered: Dictionary = pack.duplicate(true)
	for rec in tampered.records:
		rec.updated_at = float(rec.updated_at) + 5.0
		for s in rec.payload.sets:
			s.xp_snapshot = {"strength":99999}
	PACK.import_pack(pc, tampered, catalog)
	JOURNAL.new().rebuild_derived_progress(pc)
	if pc.character_xp != xp_before:
		return fails("imported XP must be recomputed, got %s" % pc.character_xp)

	# 6. newer edit wins, older copy does not overwrite
	var edited: Dictionary = pack.duplicate(true)
	edited.records[0].updated_at = float(edited.records[0].updated_at) + 60.0
	edited.records[0].payload.notes = "felt strong"
	r = PACK.import_pack(pc, edited, catalog)
	if r.updated != 1 or str(pc.workout_sessions[0].get("notes", "")) != "felt strong":
		return fails("newer edit should update: %s" % r)
	r = PACK.import_pack(pc, pack, catalog)
	if r.updated != 0 or str(pc.workout_sessions[0].get("notes", "")) != "felt strong":
		return fails("older copy must not overwrite a newer one: %s" % r)

	# 7. delete on the phone syncs as a tombstone
	var archived: Dictionary = JOURNAL.new().archive_last_session(phone)
	archived.session["updated_at_unix"] = float(archived.session.updated_at_unix) + 120.0
	r = PACK.import_pack(pc, PACK.export_pack(phone, "pocketlog-fit", "0.1.0", "dev"), catalog)
	if r.deleted != 1 or pc.workout_sessions.size() != 1 or pc.archived_workout_sessions.size() != 1:
		return fails("tombstone should archive the session: %s" % r)

	# 8. unknown exercise scores zero and is reported
	var odd: Dictionary = pack.duplicate(true)
	odd.records = [odd.records[0].duplicate(true)]
	odd.records[0].id = PocketRecordId.new_id()
	odd.records[0].payload.id = odd.records[0].id
	odd.records[0].payload.sets[0].exercise_id = "made_up_move"
	r = PACK.import_pack(pc, odd, catalog)
	if not r.unknown_exercises.has("made_up_move"):
		return fails("unknown exercises must be reported")

	# 9. foreign and future packs are refused untouched
	var count: int = pc.workout_sessions.size()
	if PACK.import_pack(pc, {"format":"other"}, catalog).ok or PACK.import_pack(pc, {"format":"pocketlog.activity", "version":99, "records":pack.records}, catalog).ok or pc.workout_sessions.size() != count:
		return fails("foreign/newer packs must be refused")

	print("ACTIVITY_PACK_PASS")
	quit()
