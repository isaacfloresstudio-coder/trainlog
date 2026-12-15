class_name PocketCardioInsightsService
extends RefCounted

## Pace-zone classification + distance-PR detection for running/cycling,
## reading the same flat progress["hobby_sessions"] array every hobby uses
## (see hobby_journal.gd) and the "pace_minutes_per_km" field main.gd's
## save_generic_hobby_session() already computes for running.
##
## Zone thresholds (ratio of CURRENT pace to the PERSONAL-BEST pace at a
## similar distance -- a LOWER minutes/km number is FASTER, so "faster than
## best" means current < best, i.e. ratio < 1.0):
##   ratio <= 1.00            -> "Race Pace"   (at or faster than best)
##   1.00 <  ratio <= 1.05    -> "Threshold"
##   1.05 <  ratio <= 1.15    -> "Tempo"
##   1.15 <  ratio <= 1.30    -> "Moderate"
##   ratio >  1.30            -> "Easy"
## Re-tune by editing the constants below; the comparisons stay the same.
const THRESHOLD_RATIO := 1.05
const TEMPO_RATIO := 1.15
const MODERATE_RATIO := 1.30


## Returns "" when there is no baseline yet (best_pace_minutes_per_km <= 0)
## -- callers should treat that as "don't show a zone" rather than guessing.
static func pace_zone_for(pace_minutes_per_km: float, best_pace_minutes_per_km: float) -> String:
	if best_pace_minutes_per_km <= 0.0:
		return ""
	var ratio := pace_minutes_per_km / best_pace_minutes_per_km
	if ratio <= 1.0:
		return "Race Pace"
	if ratio <= THRESHOLD_RATIO:
		return "Threshold"
	if ratio <= TEMPO_RATIO:
		return "Tempo"
	if ratio <= MODERATE_RATIO:
		return "Moderate"
	return "Easy"


## Fastest (lowest) pace_minutes_per_km found among this hobby_id's sessions
## whose distance (the schema's "quantity") is within tolerance_ratio of
## distance_km -- so a 5k is never compared against a marathon. Returns 0.0
## (meaning "no baseline yet") when nothing similar-distance is found.
static func best_pace_minutes_per_km(progress: Dictionary, hobby_id: String, distance_km: float, tolerance_ratio: float = 0.15) -> float:
	if distance_km <= 0.0:
		return 0.0
	var best := 0.0
	for entry_variant in progress.get("hobby_sessions", []):
		var entry: Dictionary = entry_variant
		if str(entry.get("hobby_id", "")) != hobby_id:
			continue
		var fields: Dictionary = entry.get("fields", {})
		if not fields.has("pace_minutes_per_km"):
			continue
		var entry_distance := float(entry.get("quantity", 0.0))
		if entry_distance <= 0.0:
			continue
		if absf(entry_distance - distance_km) / distance_km > tolerance_ratio:
			continue
		var pace := float(fields.pace_minutes_per_km)
		if best <= 0.0 or pace < best:
			best = pace
	return best


## True when pace_minutes_per_km is faster than the prior similar-distance
## best, OR when there is no prior similar-distance session at all (a first
## time at this distance is itself notable -- matches the generous PR
## detection achievement_service.gd already uses on the fitness side).
## IMPORTANT: progress must be the state as it existed BEFORE the
## just-logged session was saved (the caller in main.gd computes this
## using the pre-save progress_data), so a session never compares against
## itself.
static func is_new_distance_pr(progress: Dictionary, hobby_id: String, distance_km: float, pace_minutes_per_km: float, tolerance_ratio: float = 0.15) -> bool:
	var best := best_pace_minutes_per_km(progress, hobby_id, distance_km, tolerance_ratio)
	if best <= 0.0:
		return true
	return pace_minutes_per_km < best


## Cycling's mirror of the pace functions above: speed_kmh is the OPPOSITE
## direction of pace (HIGHER is faster), so these are separate functions
## rather than reusing the pace ones with a sign flip -- keeps the ratio
## math in pace_zone_for/speed_zone_for each readable on its own terms.
## Zone thresholds are the same ratios, just measured as current/best
## instead of best/current:
##   ratio >= 1.00            -> "Race Pace"   (at or faster than best)
##   0.95 <= ratio <  1.00    -> "Threshold"
##   0.87 <= ratio <  0.95    -> "Tempo"   (~1/1.15)
##   0.77 <= ratio <  0.87    -> "Moderate" (~1/1.30)
##   ratio <  0.77            -> "Easy"
static func speed_zone_for(speed_kmh: float, best_speed_kmh: float) -> String:
	if best_speed_kmh <= 0.0:
		return ""
	var ratio := speed_kmh / best_speed_kmh
	if ratio >= 1.0:
		return "Race Pace"
	if ratio >= 1.0 / THRESHOLD_RATIO:
		return "Threshold"
	if ratio >= 1.0 / TEMPO_RATIO:
		return "Tempo"
	if ratio >= 1.0 / MODERATE_RATIO:
		return "Moderate"
	return "Easy"


## Fastest (highest) speed_kmh found among this hobby_id's similar-distance
## sessions -- the speed-based mirror of best_pace_minutes_per_km().
static func best_speed_kmh(progress: Dictionary, hobby_id: String, distance_km: float, tolerance_ratio: float = 0.15) -> float:
	if distance_km <= 0.0:
		return 0.0
	var best := 0.0
	for entry_variant in progress.get("hobby_sessions", []):
		var entry: Dictionary = entry_variant
		if str(entry.get("hobby_id", "")) != hobby_id:
			continue
		var fields: Dictionary = entry.get("fields", {})
		if not fields.has("speed_kmh"):
			continue
		var entry_distance := float(entry.get("quantity", 0.0))
		if entry_distance <= 0.0:
			continue
		if absf(entry_distance - distance_km) / distance_km > tolerance_ratio:
			continue
		var speed := float(fields.speed_kmh)
		if speed > best:
			best = speed
	return best


## The speed-based mirror of is_new_distance_pr() -- same "no prior
## similar-distance session is itself notable" generosity, same pre-save
## progress-snapshot requirement on the caller.
static func is_new_distance_pr_speed(progress: Dictionary, hobby_id: String, distance_km: float, speed_kmh: float, tolerance_ratio: float = 0.15) -> bool:
	var best := best_speed_kmh(progress, hobby_id, distance_km, tolerance_ratio)
	if best <= 0.0:
		return true
	return speed_kmh > best
