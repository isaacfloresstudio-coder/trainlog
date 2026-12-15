class_name PocketWorkoutCalculators
extends RefCounted

## Standard kg plate inventory assumed available in unlimited quantity per
## side (most apps' default: 20/15/10/5/2.5/1.25kg).
const AVAILABLE_PLATES_KG_DEFAULT: Array[float] = [20.0, 15.0, 10.0, 5.0, 2.5, 1.25]
## Standard lb plate inventory (45/35/25/10/5/2.5lb). All plate-math is done
## in kg internally for consistency with the rest of this project's load
## storage; this lb set is converted to kg by available_plates_kg_for_unit()
## and only the DISPLAY formatting (via exercise_catalog_service.display_load)
## should use the player's chosen unit.
const AVAILABLE_PLATES_LB: Array[float] = [45.0, 35.0, 25.0, 10.0, 5.0, 2.5]
const LB_PER_KG := 2.2046226218


## Returns an ordered warm-up ramp toward target_weight_kg: Bar, 50%, 70%,
## 85%, Work Set. Each intermediate step is rounded to the nearest 2.5kg
## loadable increment; the bar and the final work-set weight are exact.
## If the target is at or below the bar, there is no ramp to suggest.
static func warmup_ramp_kg(target_weight_kg: float, bar_weight_kg: float = 20.0) -> Array[Dictionary]:
	var ramp: Array[Dictionary] = []
	ramp.append({"label":"Bar", "weight_kg":bar_weight_kg})
	if target_weight_kg <= bar_weight_kg:
		ramp.append({"label":"Work Set", "weight_kg":target_weight_kg})
		return ramp
	var steps := [["50%", 0.5], ["70%", 0.7], ["85%", 0.85]]
	for step in steps:
		var label: String = step[0]
		var fraction: float = step[1]
		ramp.append({"label":label, "weight_kg":snappedf(target_weight_kg * fraction, 2.5)})
	ramp.append({"label":"Work Set", "weight_kg":target_weight_kg})
	return ramp


## Greedy plate-by-plate breakdown for ONE side of a symmetrically-loaded
## barbell. Picks the heaviest available plate that still fits the
## remaining per-side weight, repeating (plates assumed unlimited quantity).
## Reports the actually achieved total weight and whether it matches the
## target exactly, rather than silently rounding to a wrong number.
static func plate_breakdown_kg(target_weight_kg: float, bar_weight_kg: float = 20.0, available_plates_kg: Array[float] = AVAILABLE_PLATES_KG_DEFAULT) -> Dictionary:
	if target_weight_kg <= bar_weight_kg:
		return {
			"per_side_plates":[],
			"achieved_weight_kg":bar_weight_kg,
			"exact":absf(target_weight_kg - bar_weight_kg) < 0.01
		}
	var per_side_target := (target_weight_kg - bar_weight_kg) / 2.0
	var sorted_plates := available_plates_kg.duplicate()
	sorted_plates.sort()
	sorted_plates.reverse()
	var per_side_plates: Array[float] = []
	var remaining := per_side_target
	for plate in sorted_plates:
		while remaining + 0.0001 >= plate and plate > 0.0:
			per_side_plates.append(plate)
			remaining -= plate
	var achieved_weight_kg := bar_weight_kg + (per_side_target - remaining) * 2.0
	return {
		"per_side_plates":per_side_plates,
		"achieved_weight_kg":snappedf(achieved_weight_kg, 0.01),
		"exact":absf(achieved_weight_kg - target_weight_kg) < 0.01
	}


## Returns the plate inventory to use for plate_breakdown_kg(), already
## converted to kg so the math stays in one unit regardless of display unit.
static func available_plates_kg_for_unit(unit: String) -> Array[float]:
	if unit.to_lower() == "lb":
		var result: Array[float] = []
		for pounds in AVAILABLE_PLATES_LB:
			result.append(pounds / LB_PER_KG)
		return result
	return AVAILABLE_PLATES_KG_DEFAULT.duplicate()
