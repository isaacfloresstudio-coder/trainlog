class_name PocketStrengthTierService
extends RefCounted

## Bodyweight-ratio tier thresholds (MALE), midpoint-of-band values used as
## the ratio crossed INTO that tier. Research-sourced tuning data, not a
## measured population study -- see the Phase A research note for sources.
const SQUAT_THRESHOLDS := {"Elite":2.5, "Advanced":1.75, "Intermediate":1.25, "Beginner":1.0}
const BENCH_THRESHOLDS := {"Elite":2.0, "Advanced":1.5, "Intermediate":1.0, "Beginner":0.75}
const DEADLIFT_THRESHOLDS := {"Elite":3.0, "Advanced":2.25, "Intermediate":1.5, "Beginner":1.25}
const TIER_ORDER := ["Elite", "Advanced", "Intermediate", "Beginner"]
## This project has no logged player sex/gender field anywhere in scripts/
## (confirmed via search: only character_appearance.gd's cosmetic sprite
## PRESETS carry a "sex" tag, which is not read from progress_data and has
## no UI control for the player's own body). badge_for_exercise() therefore
## takes is_female as an explicit caller-supplied flag (default false /
## male thresholds) rather than inventing a new progress_data field.
const FEMALE_THRESHOLD_MULTIPLIER := 0.6


## Classifies a bodyweight ratio into a strength tier for one of the three
## population-norm exercise kinds. Returns "" for an unrecognized kind or a
## ratio below the Beginner threshold (no tier earned yet).
static func tier_for_ratio(bodyweight_ratio: float, exercise_kind: String) -> String:
	var thresholds := _thresholds_for_kind(exercise_kind)
	if thresholds.is_empty():
		return ""
	for tier in TIER_ORDER:
		if bodyweight_ratio >= float(thresholds[tier]):
			return tier
	return ""


## Matches a real catalog exercise id/name against the squat/bench/deadlift
## families defined in exercise_catalog_expansion.gd's BARBELL_FAMILIES
## (e.g. id "barbell.back_squat.high_bar_back_squat", name "Back Squat
## (High-Bar)"; id "barbell.bench_press...", name "Bench Press (...)"; id
## "barbell.conventional_deadlift..."/"barbell.sumo_deadlift...", name
## "Conventional Deadlift"/"Sumo Deadlift"). Returns "" for anything else
## (bodyweight/rings/calisthenics work has no population-norm data here).
static func exercise_kind_for_id(exercise_id: String, exercise_name: String) -> String:
	var text := "%s %s" % [exercise_id, exercise_name]
	text = text.to_lower()
	if text.contains("deadlift"):
		return "deadlift"
	if text.contains("squat"):
		return "squat"
	if text.contains("bench"):
		return "bench"
	return ""


## Composes exercise matching + ratio + tier lookup into one badge payload.
## Returns {} when the exercise has no population-norm data, when there is
## no bodyweight to form a ratio, or when the ratio hasn't reached even the
## Beginner tier yet -- callers should treat an empty dict as "don't show
## a badge" rather than rendering a blank tier.
static func badge_for_exercise(exercise_id: String, exercise_name: String, best_weight_kg: float, bodyweight_kg: float, is_female: bool = false) -> Dictionary:
	var kind := exercise_kind_for_id(exercise_id, exercise_name)
	if kind.is_empty() or bodyweight_kg <= 0.0:
		return {}
	var ratio := best_weight_kg / bodyweight_kg
	# Women's ratios run ~55-70% of men's at each tier; dividing the raw
	# ratio by that multiplier before the (male) threshold lookup is
	# equivalent to lowering every threshold by the same multiplier.
	var lookup_ratio := ratio / FEMALE_THRESHOLD_MULTIPLIER if is_female else ratio
	var tier := tier_for_ratio(lookup_ratio, kind)
	if tier.is_empty():
		return {}
	return {"tier":tier, "ratio":snappedf(ratio, 0.01)}


static func _thresholds_for_kind(exercise_kind: String) -> Dictionary:
	match exercise_kind:
		"squat":
			return SQUAT_THRESHOLDS
		"bench":
			return BENCH_THRESHOLDS
		"deadlift":
			return DEADLIFT_THRESHOLDS
		_:
			return {}
