class_name PocketTrainingAnalysisService
extends RefCounted

## Turns recorded workout sets into muscle and tendon workload reports over a
## chosen window (7, 14, 28, or 90 days), compared with the window before it.
## Estimates are recomputed from each set's raw numbers using the body weight
## that applied on the session's date, so adding or updating height and weight
## later keeps the whole history consistent. Planning estimates only.

const TRAINING_LOAD := preload("res://addons/pocketlog_core/scripts/training_load_service.gd")
const CATALOG := preload("res://addons/pocketlog_core/scripts/exercise_catalog_service.gd")

const WINDOWS := [7, 14, 28, 90]
const TENDON_RAMP_WARNING := 0.5
const DISCLAIMER := "Planning estimates from your logged sets, not a measurement of tissue strain or injury risk."


## Saves height/weight as the current body metrics and keeps a dated history
## (one entry per day) so earlier sessions use the weight that applied then.
static func record_body_metrics(progress: Dictionary, metrics: Dictionary, date: String) -> void:
	var current: Dictionary = progress.get("body_metrics", {}).duplicate(true)
	for key in metrics:
		current[key] = metrics[key]
	current["updated_at_unix"] = Time.get_unix_time_from_system()
	progress["body_metrics"] = current
	var history: Array = progress.get("body_metrics_history", []).duplicate(true)
	history = history.filter(func(entry: Dictionary) -> bool: return str(entry.get("date", "")) != date)
	history.append({
		"date":date,
		"height_cm":float(current.get("height_cm", 0.0)),
		"body_weight_kg":float(current.get("body_weight_kg", 0.0)),
		"body_fat_percent":current.get("body_fat_percent", null)
	})
	history.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a.date) < str(b.date))
	progress["body_metrics_history"] = history


## Body metrics in effect on a date: the latest dated entry on or before it,
## otherwise the earliest known entry, otherwise the current metrics.
static func body_metrics_on(progress: Dictionary, date: String) -> Dictionary:
	var history: Array = progress.get("body_metrics_history", [])
	var chosen: Dictionary = {}
	for entry_variant in history:
		var entry: Dictionary = entry_variant
		if str(entry.get("date", "")) <= date:
			chosen = entry
	if chosen.is_empty() and not history.is_empty():
		chosen = history[0]
	return chosen if not chosen.is_empty() else progress.get("body_metrics", {})


static func window_report(progress: Dictionary, catalog: Array, end_date: String, days: int) -> Dictionary:
	var start_date := shift_date(end_date, -(days - 1))
	var report := {
		"start_date":start_date,
		"end_date":end_date,
		"days":days,
		"sessions":0,
		"training_days":0,
		"sets":0,
		"deload_sessions":0,
		"time_under_tension_seconds":0.0,
		"muscles":{},
		"tendons":{},
		"muscle_days":{},
		"tendon_days":{}
	}
	var dates_seen := {}
	var muscle_dates := {}
	var tendon_dates := {}
	for session_variant in progress.get("workout_sessions", []):
		var session: Dictionary = session_variant
		var date := str(session.get("date", ""))
		if date < start_date or date > end_date:
			continue
		report.sessions += 1
		if bool(session.get("deload", false)):
			report.deload_sessions += 1
		dates_seen[date] = true
		var metrics := body_metrics_on(progress, date)
		for set_variant in session.get("sets", []):
			var set_record: Dictionary = set_variant
			var estimate := estimate_for_set(set_record, catalog, metrics)
			report.sets += 1
			report.time_under_tension_seconds += float(estimate.get("time_under_tension_seconds", 0.0))
			_add_points(report.muscles, estimate.get("muscle_load_points", {}), muscle_dates, date)
			_add_points(report.tendons, estimate.get("tendon_exposure_points", {}), tendon_dates, date)
	report.training_days = dates_seen.size()
	for key in muscle_dates:
		report.muscle_days[key] = muscle_dates[key].size()
	for key in tendon_dates:
		report.tendon_days[key] = tendon_dates[key].size()
	return report


## Recomputes a set's estimate from its raw numbers when the exercise is still
## in the catalog; otherwise falls back to the estimate stored with the set.
static func estimate_for_set(set_record: Dictionary, catalog: Array, metrics: Dictionary) -> Dictionary:
	var exercise := CATALOG.by_id(catalog, str(set_record.get("exercise_id", "")))
	if exercise.is_empty():
		return set_record.get("training_load_estimate", {})
	return TRAINING_LOAD.analyze_set(exercise, set_record, metrics)


## Rows for one tissue group ("muscles" or "tendons"), largest load first.
static func compare_rows(current: Dictionary, previous: Dictionary, group: String) -> Array[Dictionary]:
	var current_points: Dictionary = current.get(group, {})
	var previous_points: Dictionary = previous.get(group, {})
	var days_key := "muscle_days" if group == "muscles" else "tendon_days"
	var weeks := maxf(float(current.get("days", 7)) / 7.0, 1.0)
	var rows: Array[Dictionary] = []
	for key in current_points:
		var now := float(current_points[key])
		var before := float(previous_points.get(key, 0.0))
		rows.append({
			"id":str(key),
			"label":TRAINING_LOAD.display_label(str(key)),
			"points":snappedf(now, 0.1),
			"previous_points":snappedf(before, 0.1),
			"change":change_ratio(now, before),
			"days_trained":int(current.get(days_key, {}).get(key, 0)),
			"days_per_week":snappedf(float(current.get(days_key, {}).get(key, 0)) / weeks, 0.1)
		})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.points) > float(b.points))
	return rows


## Muscles that carried load in the previous window but none in this one.
static func not_trained_recently(current: Dictionary, previous: Dictionary) -> Array[String]:
	var labels: Array[String] = []
	var current_points: Dictionary = current.get("muscles", {})
	for key in previous.get("muscles", {}):
		if float(current_points.get(key, 0.0)) <= 0.0:
			labels.append(TRAINING_LOAD.display_label(str(key)))
	labels.sort()
	return labels


static func total_points(report: Dictionary, group: String) -> float:
	var total := 0.0
	for value in report.get(group, {}).values():
		total += float(value)
	return total


## Null when there is no earlier load to compare against.
static func change_ratio(now: float, before: float) -> Variant:
	if before <= 0.0:
		return null
	return snappedf((now - before) / before, 0.01)


## Total muscle and tendon load for each of the last `weeks` 7-day blocks,
## oldest first, for a trend chart.
static func weekly_trend(progress: Dictionary, catalog: Array, end_date: String, weeks: int) -> Array[Dictionary]:
	var trend: Array[Dictionary] = []
	for offset in range(weeks - 1, -1, -1):
		var week_end := shift_date(end_date, -7 * offset)
		var report := window_report(progress, catalog, week_end, 7)
		trend.append({
			"start_date":report.start_date,
			"end_date":week_end,
			"sessions":int(report.sessions),
			"muscle_points":snappedf(total_points(report, "muscles"), 0.1),
			"tendon_points":snappedf(total_points(report, "tendons"), 0.1)
		})
	return trend


static func analysis(progress: Dictionary, catalog: Array, end_date: String, days: int) -> Dictionary:
	var current := window_report(progress, catalog, end_date, days)
	var previous := window_report(progress, catalog, shift_date(end_date, -days), days)
	var weeks := maxf(float(days) / 7.0, 1.0)
	var tendon_now := total_points(current, "tendons")
	var tendon_before := total_points(previous, "tendons")
	var tendon_change: Variant = change_ratio(tendon_now, tendon_before)
	var notes: Array[String] = []
	if tendon_change != null and float(tendon_change) >= TENDON_RAMP_WARNING:
		notes.append("Tendon load is up %d%% on the previous %d days. Tendons adapt more slowly than muscle, so consider building up gradually." % [roundi(float(tendon_change) * 100.0), days])
	var missed := not_trained_recently(current, previous)
	# A planned deload reads as a dip in every chart; say so instead of
	# letting the drop look like lost strength.
	var deload_note := ""
	if int(current.get("deload_sessions", 0)) > 0:
		deload_note = "%d deload session%s in this period. Lower load here is planned recovery, not regression." % [int(current.deload_sessions), "" if int(current.deload_sessions) == 1 else "s"]
	return {
		"current":current,
		"previous":previous,
		"sessions_per_week":snappedf(float(current.sessions) / weeks, 0.1),
		"muscle_rows":compare_rows(current, previous, "muscles"),
		"tendon_rows":compare_rows(current, previous, "tendons"),
		"muscle_total_change":change_ratio(total_points(current, "muscles"), total_points(previous, "muscles")),
		"tendon_total_change":tendon_change,
		"not_trained_recently":missed,
		"notes":notes,
		"deload_note":deload_note,
		"trend":weekly_trend(progress, catalog, end_date, 8),
		"disclaimer":DISCLAIMER
	}


static func shift_date(date_text: String, day_delta: int) -> String:
	var parts := date_text.split("-")
	if parts.size() != 3:
		return date_text
	var unix_time := Time.get_unix_time_from_datetime_dict({"year":int(parts[0]), "month":int(parts[1]), "day":int(parts[2]), "hour":12, "minute":0, "second":0})
	var shifted := Time.get_datetime_dict_from_unix_time(int(unix_time) + day_delta * 86400)
	return "%04d-%02d-%02d" % [shifted.year, shifted.month, shifted.day]


static func _add_points(totals: Dictionary, points: Dictionary, dates_by_key: Dictionary, date: String) -> void:
	for key in points:
		var amount := float(points[key])
		if amount <= 0.0:
			continue
		totals[str(key)] = float(totals.get(str(key), 0.0)) + amount
		var dates: Dictionary = dates_by_key.get(str(key), {})
		dates[date] = true
		dates_by_key[str(key)] = dates
