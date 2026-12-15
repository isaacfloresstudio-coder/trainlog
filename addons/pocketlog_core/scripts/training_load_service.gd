class_name PocketTrainingLoadService
extends RefCounted

const MODEL_VERSION := "0.2.0"
const DISCLAIMER := "Planning estimate only - not a measurement of tissue strain or injury risk."


static func analyze_set(exercise: Dictionary, set_record: Dictionary, body_metrics: Dictionary = {}) -> Dictionary:
	var reps := maxf(float(set_record.get("reps", 0) if set_record.get("reps", null) != null else 0), 0.0)
	var hold_seconds := maxf(float(set_record.get("hold_seconds", 0) if set_record.get("hold_seconds", null) != null else 0), 0.0)
	var pause_seconds := maxf(float(set_record.get("pause_seconds", 0) if set_record.get("pause_seconds", null) != null else 0), 0.0)
	var seconds_per_rep := maxf(float(set_record.get("tempo_seconds_per_rep", exercise.get("default_seconds_per_rep", 4.0))), 0.5)
	# Reps: tempo is time moving per rep and pause is the extra time held at the
	# end range of each rep (e.g. the bottom of a dip). Holds count only for
	# static exercises. Older rep entries recorded that bottom pause as a hold.
	if reps > 0.0 and pause_seconds <= 0.0:
		pause_seconds = hold_seconds
	var time_under_tension := reps * (seconds_per_rep + pause_seconds) if reps > 0.0 else hold_seconds
	var external_load_kg := maxf(float(set_record.get("external_load_kg", 0.0)), 0.0)
	var body_weight_kg := maxf(float(body_metrics.get("body_weight_kg", 0.0)), 0.0)
	var bodyweight_fraction := clampf(float(exercise.get("bodyweight_fraction", 0.0)), 0.0, 1.5)
	var effective_load_kg := external_load_kg + body_weight_kg * bodyweight_fraction
	var relative_external_load := external_load_kg / body_weight_kg if body_weight_kg > 0.0 else 0.0
	var relative_effective_load := effective_load_kg / body_weight_kg if body_weight_kg > 0.0 else minf(effective_load_kg / 70.0, 3.0)
	var rpe := clampf(float(set_record.get("rpe", 7.0) if set_record.get("rpe", null) != null else 7.0), 1.0, 10.0)
	var effort_factor := 0.55 + rpe * 0.065
	# Square-root scaling keeps heavy barbell work meaningful without allowing load alone
	# to overwhelm time, volume, exercise leverage, and effort.
	var load_factor := 0.65 + sqrt(maxf(relative_effective_load, 0.0))
	var exposure := maxf(time_under_tension, 1.0) * effort_factor * load_factor
	var muscle_points := _weighted_points(Dictionary(exercise.get("muscle_load", {})), exposure)
	var tendon_exposure := exposure * (1.0 + minf(relative_external_load, 1.5) * 0.25)
	var tendon_points := _weighted_points(Dictionary(exercise.get("tendon_load", {})), tendon_exposure)
	return {
		"model_version":MODEL_VERSION,
		"time_under_tension_seconds":snappedf(time_under_tension, 0.1),
		"external_load_kg":snappedf(external_load_kg, 0.01),
		"effective_load_kg":snappedf(effective_load_kg, 0.01),
		"relative_external_load_percent":snappedf(relative_external_load * 100.0, 0.1),
		"rpe":rpe,
		"muscle_load_points":muscle_points,
		"tendon_exposure_points":tendon_points,
		"disclaimer":DISCLAIMER
	}


static func aggregate_sets(set_records: Array) -> Dictionary:
	var muscle_totals := {}
	var tendon_totals := {}
	var total_tut := 0.0
	for value in set_records:
		if not value is Dictionary:
			continue
		var estimate: Dictionary = value.get("training_load_estimate", {})
		total_tut += float(estimate.get("time_under_tension_seconds", 0.0))
		_merge_points(muscle_totals, Dictionary(estimate.get("muscle_load_points", {})))
		_merge_points(tendon_totals, Dictionary(estimate.get("tendon_exposure_points", {})))
	return {
		"model_version":MODEL_VERSION,
		"time_under_tension_seconds":snappedf(total_tut, 0.1),
		"muscle_load_points":muscle_totals,
		"tendon_exposure_points":tendon_totals,
		"top_muscles":top_entries(muscle_totals, 5),
		"top_tendons":top_entries(tendon_totals, 5),
		"disclaimer":DISCLAIMER
	}


## Estimated one-rep max via the Epley formula (weight * (1 + reps/30)).
## Research shows these formulas are only reliable in the ~1-10 rep range and
## should be withheld (0.0) outside it rather than silently shown as a number
## nobody can trust; bodyweight-only sets (no external load) have no e1RM.
static func estimated_one_rep_max_kg(external_load_kg: float, reps: int) -> float:
	if external_load_kg <= 0.0 or reps < 1 or reps > 10:
		return 0.0
	if reps == 1:
		return snappedf(external_load_kg, 0.1)
	return snappedf(external_load_kg * (1.0 + float(reps) / 30.0), 0.1)


static func top_entries(points: Dictionary, limit: int = 5) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for key in points:
		entries.append({"id":str(key), "label":display_label(str(key)), "points":float(points[key])})
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.points) > float(b.points))
	return entries.slice(0, mini(limit, entries.size()))


static func display_label(identifier: String) -> String:
	return identifier.replace("_", " ").capitalize()


static func _weighted_points(weights: Dictionary, exposure: float) -> Dictionary:
	var result := {}
	for key in weights:
		var weight := clampf(float(weights[key]), 0.0, 1.5)
		if weight > 0.0:
			result[str(key)] = snappedf(exposure * weight, 0.1)
	return result


static func _merge_points(target: Dictionary, source: Dictionary) -> void:
	for key in source:
		target[str(key)] = snappedf(float(target.get(str(key), 0.0)) + float(source[key]), 0.1)
