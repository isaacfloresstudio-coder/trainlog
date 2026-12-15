class_name PocketCardioSessionService
extends RefCounted

## Phase A item 9 (HOBBY_LOGGING_OVERHAUL_PLAN.md): structure inside a run or
## ride that a single distance + time can't capture -- per-km/per-lap splits
## and an interval block. Pure functions over the generic hobby-journal
## `fields` dictionary, so the session shape stays the same as every other
## hobby; nothing here touches progress_data.

## Field ids written by the schema (hobby_schema.gd) and the journal.
const SPLITS_FIELD := "splits"
const SPLIT_SECONDS_FIELD := "split_seconds"
const INTERVAL_FIELDS := ["interval_reps", "interval_distance", "interval_work_time", "interval_rest"]
const INTERVAL_WORK_SECONDS_FIELD := "interval_work_seconds"


## "5:02" -> 302, "1:05:30" -> 3930, "95" -> 95. Returns -1 when the text is
## not a time (empty, letters, seconds/minutes field >= 60, or zero).
static func parse_time_text(text: String) -> int:
	var cleaned := text.strip_edges()
	if cleaned.is_empty():
		return -1
	var parts := cleaned.split(":")
	if parts.size() > 3:
		return -1
	var total := 0
	for index in range(parts.size()):
		var part := parts[index].strip_edges()
		if part.is_empty() or not part.is_valid_int():
			return -1
		var value := int(part)
		# Every component after the first is a 0-59 sub-unit.
		if value < 0 or (index > 0 and value >= 60):
			return -1
		total = total * 60 + value
	return total if total > 0 else -1


## Splits typed as "5:02 4:58, 5:10; 4:49". Returns {ok, seconds, error}.
## Empty text is ok with no splits (the field is optional).
static func parse_splits(text: String) -> Dictionary:
	var normalized := text.replace(",", " ").replace(";", " ").replace("\n", " ").replace("\t", " ")
	var seconds: Array[int] = []
	for token in normalized.split(" ", false):
		var value := parse_time_text(token)
		if value < 0:
			return {"ok":false, "seconds":[], "error":"SPLIT '%s' IS NOT A TIME  •  USE M:SS, E.G. 5:02" % token}
		seconds.append(value)
	return {"ok":true, "seconds":seconds, "error":""}


static func format_seconds(total_seconds: float) -> String:
	var rounded := roundi(total_seconds)
	if rounded >= 3600:
		return "%d:%02d:%02d" % [rounded / 3600, (rounded / 60) % 60, rounded % 60]
	return "%d:%02d" % [rounded / 60, rounded % 60]


## Fastest/slowest/average and whether the back half beat the front half
## (a negative split -- with an odd count the middle split is excluded).
static func split_summary(seconds: Array) -> Dictionary:
	if seconds.is_empty():
		return {}
	var fastest := int(seconds[0])
	var slowest := int(seconds[0])
	var total := 0
	for value in seconds:
		fastest = mini(fastest, int(value))
		slowest = maxi(slowest, int(value))
		total += int(value)
	var negative := false
	var half := seconds.size() / 2
	if half >= 1:
		var first_half := 0.0
		var second_half := 0.0
		for index in range(half):
			first_half += float(seconds[index])
			second_half += float(seconds[seconds.size() - half + index])
		negative = second_half < first_half
	return {
		"count":seconds.size(),
		"fastest_seconds":fastest,
		"slowest_seconds":slowest,
		"average_seconds":float(total) / float(seconds.size()),
		"total_seconds":total,
		"spread_seconds":slowest - fastest,
		"negative_split":negative
	}


static func split_summary_text(seconds: Array) -> String:
	var summary := split_summary(seconds)
	if summary.is_empty():
		return ""
	var text := "%d SPLITS  •  FASTEST %s  •  SLOWEST %s  •  AVG %s" % [int(summary.count), format_seconds(summary.fastest_seconds), format_seconds(summary.slowest_seconds), format_seconds(summary.average_seconds)]
	if bool(summary.negative_split):
		text += "  •  NEGATIVE SPLIT"
	return text


## True when the session's type choice selects the interval block.
static func is_interval_session(fields: Dictionary) -> bool:
	return str(fields.get("run_type", fields.get("ride_type", ""))) == "Intervals"


## Compact one-liner, e.g. "6 x 400 m @ 1:35, 90 s rest (3:58 /km)".
## Distance is optional (cycling intervals are usually time-based).
static func interval_summary_text(fields: Dictionary) -> String:
	if not is_interval_session(fields):
		return ""
	var reps := int(fields.get("interval_reps", 0))
	var work_seconds := int(fields.get(INTERVAL_WORK_SECONDS_FIELD, parse_time_text(str(fields.get("interval_work_time", "")))))
	if reps <= 0 or work_seconds <= 0:
		return ""
	var distance_m := float(fields.get("interval_distance", 0.0))
	var rest_seconds := int(fields.get("interval_rest", 0))
	var text := "%d x " % reps
	if distance_m > 0.0:
		text += "%d m @ %s" % [roundi(distance_m), format_seconds(work_seconds)]
	else:
		text += format_seconds(work_seconds)
	if rest_seconds > 0:
		text += ", %d s rest" % rest_seconds
	if distance_m > 0.0:
		var pace_seconds_per_km := float(work_seconds) / (distance_m / 1000.0)
		text += " (%s /km)" % format_seconds(pace_seconds_per_km)
	return text


## Validates and enriches a run/ride's fields in place before saving:
## parsed split seconds and interval work seconds are stored alongside the
## raw text, and interval fields are dropped when the session isn't an
## interval session. Returns {ok, error}.
static func prepare_fields(fields: Dictionary) -> Dictionary:
	if fields.has(SPLITS_FIELD):
		var parsed := parse_splits(str(fields[SPLITS_FIELD]))
		if not bool(parsed.ok):
			return {"ok":false, "error":str(parsed.error)}
		fields.erase(SPLIT_SECONDS_FIELD)
		if not (parsed.seconds as Array).is_empty():
			fields[SPLIT_SECONDS_FIELD] = parsed.seconds
	if not is_interval_session(fields):
		for field_id in INTERVAL_FIELDS:
			fields.erase(field_id)
		fields.erase(INTERVAL_WORK_SECONDS_FIELD)
		return {"ok":true, "error":""}
	if fields.has("interval_work_time"):
		var work_seconds := parse_time_text(str(fields.interval_work_time))
		if work_seconds < 0:
			return {"ok":false, "error":"INTERVAL WORK TIME NEEDS M:SS, E.G. 1:35"}
		fields[INTERVAL_WORK_SECONDS_FIELD] = work_seconds
	return {"ok":true, "error":""}
