class_name PocketWorkoutBlockService
extends RefCounted

## Phase A item 7 (HOBBY_LOGGING_OVERHAUL_PLAN.md): workout block formats.
## Planned rows that share a group letter form one block; the block carries a
## format and, for timed formats, a duration and (AMRAP) a result. Straight
## sets are simply rows with no group, so old sessions need no migration.
## Pure functions -- the journal owns state, main.gd owns the UI.

const GROUPS := ["A", "B", "C", "D"]
const FORMAT_ORDER := ["superset", "circuit", "emom", "amrap"]
const FORMATS := {
	"superset": {"label":"SUPERSET", "timed":false, "hint":"Alternate the grouped exercises back to back, rest after each pair"},
	"circuit": {"label":"CIRCUIT", "timed":false, "hint":"Cycle through every grouped exercise, rest after each round"},
	"emom": {"label":"EMOM", "timed":true, "hint":"Every minute on the minute: start the work at each minute, rest for what's left"},
	"amrap": {"label":"AMRAP", "timed":true, "hint":"As many rounds as possible before the clock runs out. Log rounds + extra reps"}
}
const DEFAULT_MINUTES := 10


## none -> A -> B -> C -> D -> none.
static func next_group(current: String) -> String:
	var index := GROUPS.find(current)
	if index < 0:
		return GROUPS[0]
	return "" if index == GROUPS.size() - 1 else str(GROUPS[index + 1])


static func normalized_block(block: Variant) -> Dictionary:
	var source: Dictionary = block if block is Dictionary else {}
	var format := str(source.get("format", "superset"))
	if not FORMATS.has(format):
		format = "superset"
	return {
		"format":format,
		"minutes":clampi(int(source.get("minutes", DEFAULT_MINUTES)), 1, 120),
		"rounds":maxi(int(source.get("rounds", 0)), 0),
		"extra_reps":maxi(int(source.get("extra_reps", 0)), 0)
	}


static func is_timed(format: String) -> bool:
	return bool(FORMATS.get(format, {}).get("timed", false))


static func format_label(format: String) -> String:
	return str(FORMATS.get(format, FORMATS.superset).label)


## Letters actually used by rows (or sets), in first-appearance order.
static func groups_in_use(rows: Array, key: String = "block_group") -> Array[String]:
	var result: Array[String] = []
	for row_variant in rows:
		var group := str(row_variant.get(key, "")) if row_variant is Dictionary else ""
		if not group.is_empty() and not result.has(group):
			result.append(group)
	return result


## Only blocks whose letter is in use, normalized, for saving with a session
## or routine. Unused letters are dropped so stale settings never persist.
static func blocks_for_rows(blocks: Dictionary, rows: Array) -> Dictionary:
	var result := {}
	for group in groups_in_use(rows):
		result[group] = normalized_block(blocks.get(group, {}))
	return result


## "A SUPERSET  •  B AMRAP 10 MIN: 7 ROUNDS + 3 REPS". Empty when no blocks.
static func summary_text(blocks: Dictionary) -> String:
	var parts: Array[String] = []
	var letters: Array = blocks.keys()
	letters.sort()
	for group in letters:
		var block := normalized_block(blocks[group])
		var text := "%s %s" % [group, format_label(str(block.format))]
		if is_timed(str(block.format)):
			text += " %d MIN" % int(block.minutes)
		if str(block.format) == "amrap" and (int(block.rounds) > 0 or int(block.extra_reps) > 0):
			text += ": %d ROUNDS" % int(block.rounds)
			if int(block.extra_reps) > 0:
				text += " + %d REPS" % int(block.extra_reps)
		parts.append(text)
	return "  •  ".join(parts)


## What a running block clock shows after elapsed_seconds.
## EMOM: current minute and seconds left in it; AMRAP: time left overall.
static func timer_state(format: String, minutes: int, elapsed_seconds: int) -> Dictionary:
	var total := maxi(minutes, 1) * 60
	if elapsed_seconds >= total:
		return {"done":true, "minute":maxi(minutes, 1), "text":"TIME!", "new_minute":false}
	if format == "emom":
		var minute := elapsed_seconds / 60 + 1
		var left := 60 - elapsed_seconds % 60
		var clock := "GO" if left == 60 else "0:%02d" % left
		return {"done":false, "minute":minute, "text":"MIN %d/%d  •  %s" % [minute, maxi(minutes, 1), clock], "new_minute":elapsed_seconds % 60 == 0}
	var remaining := total - elapsed_seconds
	return {"done":false, "minute":elapsed_seconds / 60 + 1, "text":"%d:%02d LEFT" % [remaining / 60, remaining % 60], "new_minute":false}
