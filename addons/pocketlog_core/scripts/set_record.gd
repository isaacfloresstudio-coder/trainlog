class_name PocketSetRecord
extends RefCounted

## One logged set, in the shape every suite app writes (PocketLog's workout journal and
## PocketLog Fit). Keeping the builder here means a set logged in either app is identical,
## so it scores the same XP and syncs without translation.

const PROGRESSION := preload("res://addons/pocketlog_core/scripts/progression_service.gd")
const TRAINING_LOAD := preload("res://addons/pocketlog_core/scripts/training_load_service.gd")

## `values` keys (all optional): reps, hold_seconds, pause_seconds, external_load_kg,
## load_display_unit, rpe, tempo_seconds_per_rep, eccentric_seconds, concentric_seconds, notes,
## tags, attempt_clean, grip, block_group, plan_uid. Zero/empty amounts are stored as null, like
## PocketLog always did.
## Tempo: eccentric (lowering) + concentric (lifting) seconds give tempo_seconds_per_rep and the
## "down-pause-up" text in `tempo` (e.g. "3-1-1"); pause_seconds is the hold at the end range of
## each rep. With no tempo given, the exercise's default seconds per rep is used (else 4 s).
static func build(exercise: Dictionary, set_number: int, values: Dictionary, body_metrics: Dictionary = {}) -> Dictionary:
	var mode := str(exercise.get("measurement_mode", "reps"))
	var reps := int(values.get("reps", 0))
	var hold := int(values.get("hold_seconds", 0))
	var pause := int(values.get("pause_seconds", 0))
	var load_kg := float(values.get("external_load_kg", 0.0))
	var rpe := float(values.get("rpe", 7.0))
	var down := int(values.get("eccentric_seconds", 0))
	var up := int(values.get("concentric_seconds", 0))
	var tempo := float(values.get("tempo_seconds_per_rep", exercise.get("default_seconds_per_rep", 4.0)))
	if down > 0 or up > 0:
		tempo = float(down + up)
	var scoring_amount := float(hold if mode == "hold_seconds" else reps)
	var block := str(values.get("block_group", ""))
	var grip := str(values.get("grip", ""))
	var record := {
		"exercise_id":exercise.get("id", "unknown"),
		"plan_uid":str(values.get("plan_uid", exercise.get("plan_uid", ""))),
		"exercise_name_snapshot":exercise.get("name", "Exercise"),
		"progression_family":exercise.get("progression_family", null),
		"progression_rank":exercise.get("progression_rank", null),
		"difficulty_snapshot":exercise.get("difficulty", null),
		"set_number":set_number,
		"measurement_mode":mode,
		"reps":reps if reps > 0 else null,
		"hold_seconds":hold if hold > 0 else null,
		"pause_seconds":pause if pause > 0 else null,
		"external_load_kg":load_kg,
		"load_display_unit":str(values.get("load_display_unit", "kg")),
		"rpe":rpe,
		"rir":null,
		"tempo":("%d-%d-%d" % [down, pause, up]) if down > 0 or up > 0 else "%ss/rep" % tempo,
		"tempo_seconds_per_rep":tempo,
		"eccentric_seconds":down if down > 0 else null,
		"concentric_seconds":up if up > 0 else null,
		"rom":null,
		"notes":str(values.get("notes", "")),
		"tags":normalized_tags(values.get("tags", [])),
		"xp_snapshot":PROGRESSION.calculate_set_xp(exercise, maxf(scoring_amount, 1.0), rpe, load_kg),
		"attempt_clean":values.get("attempt_clean", null),
		"block_group":block if not block.is_empty() else null,
		"grip":grip if not grip.is_empty() else null
	}
	record["training_load_estimate"] = TRAINING_LOAD.analyze_set(exercise, record, body_metrics)
	return record


## Tags: lower-case, "#" and spaces removed, unique, at most 8 of 24 characters.
## Accepts "a, b" text or an array.
static func normalized_tags(raw: Variant) -> Array[String]:
	var pieces: Array = raw if raw is Array else str(raw).split(",")
	var tags: Array[String] = []
	for piece in pieces:
		var tag := str(piece).strip_edges().trim_prefix("#").to_lower().replace(" ", "-")
		if tag.is_empty() or tags.has(tag):
			continue
		tags.append(tag.left(24))
		if tags.size() >= 8:
			break
	return tags
